import Foundation
import SwiftData

@Model
final class Trip {
    var id: UUID = UUID()
    var name: String = ""
    var destination: String = ""
    var emoji: String = "🌍"
    var startDate: Date = Date()
    var endDate: Date = Date()
    var createdAt: Date = Date()

    // CloudKit sync requires to-many relationships be declared as optional arrays.
    @Relationship(deleteRule: .cascade, inverse: \TripDay.trip)
    var days: [TripDay]?

    // Per-trip packing list (lazily created when the user opens the suitcase button).
    @Relationship(deleteRule: .cascade, inverse: \PackingList.trip)
    var packingList: PackingList?

    // CloudKit sharing
    var cloudKitRecordName: String? = nil   // non-nil when connected to a CKRecord
    var isSharedByMe: Bool = false          // true = I own and shared this trip

    // Sample / showcase trip — never counts against the free-tier trip limit
    var isSample: Bool = false

    // Hero photo — filename stored locally; Data synced across devices via CloudKit.
    // heroPhotoURL: filename only (e.g. "UUID.jpg") — used to load from local disk.
    // heroImageData: the JPEG bytes, stored externally so SwiftData syncs it as a
    //   CKAsset across all the user's own devices automatically.
    var heroPhotoURL: String = ""
    @Attribute(.externalStorage) var heroImageData: Data?

    init(name: String, destination: String, emoji: String = "🌍", startDate: Date, endDate: Date) {
        self.id = UUID()
        self.name = name
        self.destination = destination
        self.emoji = emoji
        self.startDate = startDate
        self.endDate = endDate
        self.createdAt = Date()
    }

    var sortedDays: [TripDay] {
        (days ?? []).sorted { $0.date < $1.date }
    }

    /// Number of calendar days the trip spans, inclusive of start and end.
    var dayCount: Int {
        let d = Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 0
        return max(1, d + 1)
    }

    var isPast: Bool { endDate < Date() }
    var isUpcoming: Bool { startDate > Date() }
    var isActive: Bool { startDate <= Date() && endDate >= Date() }
}
