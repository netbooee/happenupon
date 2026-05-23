import CloudKit
import Combine
import Foundation
import SwiftData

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
            if let existingRecord = try? await privateDB.record(for: existingID) {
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

            // Subscribe to future changes on this shared record
            if let trip {
                await subscribeToTrip(trip, recordID: rootID)
            }
        } catch {
            errorMessage = "Couldn't import shared trip: \(error.localizedDescription)"
        }
    }

    // MARK: - Subscribe to CloudKit changes for a shared trip

    func subscribeToTrip(_ trip: Trip, recordID: CKRecord.ID) async {
        let subscriptionID = "trip-update-\(recordID.recordName)"

        // Don't duplicate subscriptions
        if (try? await sharedDB.subscription(for: subscriptionID)) != nil { return }

        let subscription = CKQuerySubscription(
            recordType: "SharedTrip",
            predicate: NSPredicate(format: "recordName == %@", recordID.recordName),
            subscriptionID: subscriptionID,
            options: [.firesOnRecordUpdate]
        )

        let info = CKSubscription.NotificationInfo()
        info.title = trip.name
        info.alertBody = "\(trip.emoji) \(trip.name) has been updated by the organizer."
        info.shouldSendContentAvailable = true // silent push to wake app in background
        info.soundName = "default"
        subscription.notificationInfo = info

        do {
            try await sharedDB.save(subscription)
            print("🔔 Subscribed to updates for trip: \(trip.name)")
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

        do { _ = try await shareTrip(trip) }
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

        for dayExport in export.days {
            let day = TripDay(date: dayExport.date)
            day.trip = trip
            trip.days.append(day)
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
                day.items.append(item)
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
            trip.days.append(day)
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
                day.items.append(item)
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
