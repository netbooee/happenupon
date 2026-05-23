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

    @Relationship(deleteRule: .cascade, inverse: \TripDay.trip)
    var days: [TripDay] = []

    // CloudKit sharing
    var cloudKitRecordName: String? = nil   // non-nil when connected to a CKRecord
    var isSharedByMe: Bool = false          // true = I own and shared this trip

    // Sample / showcase trip — never counts against the free-tier trip limit
    var isSample: Bool = false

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
        days.sorted { $0.date < $1.date }
    }

    var isPast: Bool { endDate < Date() }
    var isUpcoming: Bool { startDate > Date() }
    var isActive: Bool { startDate <= Date() && endDate >= Date() }
}
