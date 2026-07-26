import Foundation
import SwiftData

@Model
final class TripDay {
    var id: UUID = UUID()
    var date: Date = Date()

    var trip: Trip?

    // CloudKit sync requires to-many relationships be declared as optional arrays.
    @Relationship(deleteRule: .cascade, inverse: \ItineraryItem.day)
    var items: [ItineraryItem]?

    init(date: Date) {
        self.id = UUID()
        self.date = date
    }

    var sortedItems: [ItineraryItem] {
        (items ?? []).sorted { ($0.time ?? $0.createdAt) < ($1.time ?? $1.createdAt) }
    }
}
