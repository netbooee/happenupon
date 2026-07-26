import CloudKit
import Combine
import Foundation
import SwiftData
import UIKit

// MARK: - Sharing service

@MainActor
final class CloudKitSharingService: ObservableObject {

    static let shared = CloudKitSharingService()

    /// The app's CloudKit container
    let container = CKContainer(identifier: "iCloud.com.martinez.HappenUpon")

    @Published var isLoading = false
    @Published var errorMessage: String?

    private var privateDB: CKDatabase { container.privateCloudDatabase }
    private var sharedDB:  CKDatabase { container.sharedCloudDatabase }

    /// Custom zone required for CloudKit sharing
    private let zoneName = "HappenUponTrips"

    // MARK: - Zone

    /// Saves the zone (idempotent — safe to call every time).
    func ensureZoneExists() async throws {
        let zone = CKRecordZone(zoneName: zoneName)
        _ = try await privateDB.save(zone)
    }

    /// ZoneID for the current user's private database.
    private var privateZoneID: CKRecordZone.ID {
        CKRecordZone.ID(zoneName: zoneName, ownerName: CKCurrentUserDefaultName)
    }

    // MARK: - Share a trip

    /// Creates (or refreshes) a CKRecord + CKShare for `trip`.
    /// Returns the saved CKShare, ready to pass to UICloudSharingController.
    func shareTrip(_ trip: Trip) async throws -> CKShare {
        try await ensureZoneExists()

        // --- Update existing record if already shared ---
        if let existingName = trip.cloudKitRecordName {
            let existingID = CKRecord.ID(recordName: existingName, zoneID: privateZoneID)
            // Use `try` (not `try?`) — if this throws, the error propagates to the caller
            // instead of silently falling through and creating a NEW orphan record that
            // replaces cloudKitRecordName, severing the recipient's connection forever.
            let existingRecord = try await privateDB.record(for: existingID)
            try populate(existingRecord, from: trip)
            let savedRecord = try await privateDB.save(existingRecord)

            // Return existing share if present
            if let shareRef = savedRecord.share,
               let shareRecord = try? await privateDB.record(for: shareRef.recordID),
               let share = shareRecord as? CKShare {
                return share
            }

            // No share yet — must save share AND rootRecord together in one operation
            let share = CKShare(rootRecord: savedRecord)
            configureShare(share, for: trip)
            let (newShareResults, _) = try await privateDB.modifyRecords(saving: [savedRecord, share], deleting: [])
            guard let newResult = newShareResults[share.recordID],
                  let newSaved  = try? newResult.get(),
                  let newShare  = newSaved as? CKShare
            else { throw SharingError.shareCreationFailed }
            return newShare
        }

        // --- Create new record + share ---
        let recordID = CKRecord.ID(recordName: UUID().uuidString, zoneID: privateZoneID)
        let record   = CKRecord(recordType: "SharedTrip", recordID: recordID)
        try populate(record, from: trip)

        let share = CKShare(rootRecord: record)
        configureShare(share, for: trip)

        let (saveResults, _) = try await privateDB.modifyRecords(saving: [record, share], deleting: [])

        guard let result    = saveResults[share.recordID],
              let saved     = try? result.get(),
              let savedShare = saved as? CKShare
        else { throw SharingError.shareCreationFailed }

        // Store the ROOT record's name (not the share's record ID) so future
        // syncToCloud calls can find and update this exact record.
        trip.cloudKitRecordName = recordID.recordName

        return savedShare
    }

    // MARK: - Fetch existing share record

    func fetchShare(recordID: CKRecord.ID) async throws -> CKShare? {
        let record = try await privateDB.record(for: recordID)
        return record as? CKShare
    }

    // MARK: - Accept & import an incoming share

    /// Called by AppDelegate when the user taps a share link.
    func acceptAndImport(metadata: CKShare.Metadata, into modelContext: ModelContext) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            try await container.accept(metadata)

            // Give CloudKit a moment to propagate the acceptance
            try await Task.sleep(for: .seconds(2))

            guard let rootID = metadata.hierarchicalRootRecordID else {
                errorMessage = "Couldn't import shared trip: missing root record ID."
                return
            }
            let record = try await sharedDB.record(for: rootID)
            let trip = importRecord(record, into: modelContext, sharedWithMe: true)

            guard let trip else {
                errorMessage = "Trip data was missing or unreadable in the shared record. Ask the sender to reshare the trip."
                return
            }

            // Subscribe to future changes on this shared record
            await subscribeToTrip(trip, recordID: rootID)
        } catch {
            errorMessage = "Couldn't import shared trip: \(error.localizedDescription)"
        }
    }

    // MARK: - Subscribe to CloudKit changes for a shared trip

    func subscribeToTrip(_ trip: Trip, recordID: CKRecord.ID) async {
        // CKRecordZoneSubscription watches ALL record changes in a zone — reliable
        // and doesn't require field-based predicates like CKQuerySubscription does.
        // We key the subscription ID on the zone owner so one subscription covers
        // every shared trip from the same owner.
        let subscriptionID = "happonupon-zone-\(recordID.zoneID.ownerName)"

        // Don't duplicate subscriptions
        if (try? await sharedDB.subscription(for: subscriptionID)) != nil { return }

        let subscription = CKRecordZoneSubscription(
            zoneID: recordID.zoneID,
            subscriptionID: subscriptionID
        )

        let info = CKSubscription.NotificationInfo()
        info.shouldSendContentAvailable = true  // silent push — app refreshes in background
        subscription.notificationInfo = info

        do {
            try await sharedDB.save(subscription)
            print("🔔 Subscribed to zone updates for trip: \(trip.name)")
        } catch {
            print("🔔 Failed to subscribe: \(error)")
        }
    }

    // MARK: - Refresh a shared trip (participant pulling latest from owner)

    func refreshSharedTrip(_ trip: Trip, into modelContext: ModelContext) async {
        guard let recordName = trip.cloudKitRecordName, !trip.isSharedByMe else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let zones = try await sharedDB.allRecordZones()
            for zone in zones {
                let id = CKRecord.ID(recordName: recordName, zoneID: zone.zoneID)
                if let record = try? await sharedDB.record(for: id) {
                    updateTrip(trip, from: record, in: modelContext)
                    return
                }
            }
            errorMessage = "Shared trip not found — the owner may have removed the share."
        } catch {
            errorMessage = "Refresh failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Sync owned trip to CloudKit (owner pushing latest to participants)

    func syncToCloud(_ trip: Trip) async {
        guard trip.isSharedByMe else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            _ = try await shareTrip(trip)
            // Upload hero image separately — keeping it out of shareTrip avoids
            // blocking the registerCKShare closure with a large asset upload.
            await uploadHeroAsset(for: trip)
        }
        catch { errorMessage = "Sync failed: \(error.localizedDescription)" }
    }

    // MARK: - Private helpers

    private func configureShare(_ share: CKShare, for trip: Trip) {
        share[CKShare.SystemFieldKey.title] = "\(trip.emoji) \(trip.name)" as CKRecordValue
        // .readOnly allows a shareable link to be generated.
        // Individual participants can be granted .readWrite via UICloudSharingController.
        share.publicPermission = .readOnly
    }

    private func populate(_ record: CKRecord, from trip: Trip) throws {
        record["name"]        = trip.name        as CKRecordValue
        record["destination"] = trip.destination as CKRecordValue
        record["emoji"]       = trip.emoji       as CKRecordValue
        record["startDate"]   = trip.startDate   as CKRecordValue
        record["endDate"]     = trip.endDate     as CKRecordValue

        let data = try JSONEncoder().encode(TripExport(trip: trip))
        record["tripData"] = data as CKRecordValue
        // Hero image is NOT populated here — it's uploaded separately in
        // uploadHeroAsset(for:) so it doesn't block the registerCKShare closure.
    }

    // MARK: - Hero image upload (separate from share creation)

    /// Uploads (or clears) the hero image on the shared CloudKit record.
    /// Called from syncToCloud — never inside the registerCKShare closure so
    /// the async image upload can't time out the share-creation flow.
    func uploadHeroAsset(for trip: Trip) async {
        guard trip.isSharedByMe,
              let recordName = trip.cloudKitRecordName else { return }

        let recordID = CKRecord.ID(recordName: recordName, zoneID: privateZoneID)
        guard let record = try? await privateDB.record(for: recordID) else {
            print("⚠️ uploadHeroAsset: could not fetch record \(recordName)")
            return
        }

        if !trip.heroPhotoURL.isEmpty {
            // Point CKAsset directly at the file in Documents/TripHeroes/ —
            // avoids the temp-file race condition where iOS cleans the tmp
            // directory before CloudKit finishes reading the asset bytes.
            let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let heroURL = docs
                .appendingPathComponent("TripHeroes", isDirectory: true)
                .appendingPathComponent((trip.heroPhotoURL as NSString).lastPathComponent)

            if FileManager.default.fileExists(atPath: heroURL.path) {
                record["heroAsset"] = CKAsset(fileURL: heroURL)
            } else {
                print("⚠️ uploadHeroAsset: hero file not found at \(heroURL.lastPathComponent)")
                return
            }
        } else {
            record["heroAsset"] = nil
        }

        do {
            _ = try await privateDB.save(record)
            print("✅ uploadHeroAsset: uploaded for '\(trip.name)'")
        } catch {
            print("❌ uploadHeroAsset: save failed — \(error)")
        }
    }

    @discardableResult
    private func importRecord(_ record: CKRecord, into modelContext: ModelContext, sharedWithMe: Bool) -> Trip? {
        guard let data   = record["tripData"] as? Data,
              let export = try? JSONDecoder().decode(TripExport.self, from: data)
        else { return nil }

        let trip = Trip(
            name:        export.name,
            destination: export.destination,
            emoji:       export.emoji,
            startDate:   export.startDate,
            endDate:     export.endDate
        )
        trip.cloudKitRecordName = record.recordID.recordName
        trip.isSharedByMe       = !sharedWithMe
        modelContext.insert(trip)

        // Hero image — download from CKAsset and save locally
        if let asset = record["heroAsset"] as? CKAsset,
           let assetURL = asset.fileURL,
           let imageData = try? Data(contentsOf: assetURL),
           let image = UIImage(data: imageData),
           let filename = HeroPhotoService.save(image, for: trip.id) {
            trip.heroPhotoURL = filename
        }

        for dayExport in export.days {
            let day = TripDay(date: dayExport.date)
            day.trip = trip
            trip.days = (trip.days ?? []) + [day]
            modelContext.insert(day)

            for itemExport in dayExport.items {
                let item = ItineraryItem(
                    type:  ItemType(rawValue: itemExport.type) ?? .note,
                    title: itemExport.title,
                    time:  itemExport.time
                )
                item.confirmationNumber = itemExport.confirmationNumber
                item.notes              = itemExport.notes
                item.details            = itemExport.details
                item.day                = day
                day.items = (day.items ?? []) + [item]
                modelContext.insert(item)
            }
        }

        try? modelContext.save()
        return trip
    }

    private func updateTrip(_ trip: Trip, from record: CKRecord, in modelContext: ModelContext) {
        guard let data   = record["tripData"] as? Data,
              let export = try? JSONDecoder().decode(TripExport.self, from: data)
        else { return }

        trip.name        = export.name
        trip.destination = export.destination
        trip.emoji       = export.emoji
        trip.startDate   = export.startDate
        trip.endDate     = export.endDate

        // Hero image — update from CKAsset if owner has uploaded one.
        // We only clear the local hero when the record explicitly contains the
        // heroAsset key (meaning the owner actively removed it). If the key is
        // absent entirely, the upload just hasn't happened yet — leave whatever
        // the recipient already has in place.
        if let asset = record["heroAsset"] as? CKAsset,
           let assetURL = asset.fileURL,
           let imageData = try? Data(contentsOf: assetURL),
           let image = UIImage(data: imageData),
           let filename = HeroPhotoService.save(image, for: trip.id) {
            trip.heroPhotoURL = filename
        } else if record.allKeys().contains("heroAsset") {
            // Key is present but nil — owner explicitly cleared the hero image
            HeroPhotoService.delete(for: trip.id)
            trip.heroPhotoURL = ""
        }
        // Key absent → hero upload pending; keep existing local image

        // Clear and re-import all days / items
        for day in trip.sortedDays {
            for item in day.sortedItems {
                if let fn = item.details["photoFilename"] { PhotoStore.delete(fn) }
                modelContext.delete(item)
            }
            modelContext.delete(day)
        }

        for dayExport in export.days {
            let day = TripDay(date: dayExport.date)
            day.trip = trip
            trip.days = (trip.days ?? []) + [day]
            modelContext.insert(day)

            for itemExport in dayExport.items {
                let item = ItineraryItem(
                    type:  ItemType(rawValue: itemExport.type) ?? .note,
                    title: itemExport.title,
                    time:  itemExport.time
                )
                item.confirmationNumber = itemExport.confirmationNumber
                item.notes              = itemExport.notes
                item.details            = itemExport.details
                item.day                = day
                day.items = (day.items ?? []) + [item]
                modelContext.insert(item)
            }
        }

        try? modelContext.save()
    }
}

// MARK: - Errors

enum SharingError: LocalizedError {
    case shareCreationFailed
    case recordNotFound
    case notSignedIn

    var errorDescription: String? {
        switch self {
        case .shareCreationFailed: return "Could not create the share. Please try again."
        case .recordNotFound:      return "Shared trip not found — the share may have been removed."
        case .notSignedIn:         return "Please sign into iCloud in Settings to share trips."
        }
    }
}
