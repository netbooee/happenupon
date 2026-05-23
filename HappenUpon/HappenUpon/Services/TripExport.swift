import Foundation

// MARK: - Codable export structs for serialising trips into CloudKit JSON

struct TripExport: Codable {
    let id: String
    let name: String
    let destination: String
    let emoji: String
    let startDate: Date
    let endDate: Date
    let days: [DayExport]
}

struct DayExport: Codable {
    let date: Date
    let items: [ItemExport]
}

struct ItemExport: Codable {
    let type: String
    let title: String
    let time: Date?
    let confirmationNumber: String?
    let notes: String?
    let details: [String: String]
}

// MARK: - Convenience initialisers from SwiftData models

extension TripExport {
    init(trip: Trip) {
        id          = trip.id.uuidString
        name        = trip.name
        destination = trip.destination
        emoji       = trip.emoji
        startDate   = trip.startDate
        endDate     = trip.endDate
        days        = trip.sortedDays.map { DayExport(day: $0) }
    }
}

extension DayExport {
    init(day: TripDay) {
        date  = day.date
        items = day.sortedItems.map { ItemExport(item: $0) }
    }
}

extension ItemExport {
    init(item: ItineraryItem) {
        type               = item.typeRaw
        title              = item.title
        time               = item.time
        confirmationNumber = item.confirmationNumber
        notes              = item.notes
        details            = item.details
    }
}
