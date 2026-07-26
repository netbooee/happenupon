import Foundation
import SwiftData

enum ItemType: String, Codable, CaseIterable, Identifiable {
    var id: String { rawValue }
    case flight      = "flight"
    case hotel       = "hotel"
    case car         = "car"
    case restaurant  = "restaurant"
    case activity    = "activity"
    case transport   = "transport"
    case cruise      = "cruise"
    case note        = "note"
    case place       = "place"
    case journal     = "journal"

    var label: String {
        switch self {
        case .flight:     return "Flight"
        case .hotel:      return "Hotel"
        case .car:        return "Car Rental"
        case .restaurant: return "Restaurant"
        case .activity:   return "Activity"
        case .transport:  return "Transport"
        case .cruise:     return "Cruise"
        case .note:       return "Note"
        case .place:      return "Place"
        case .journal:    return "Photo"
        }
    }

    var emoji: String {
        switch self {
        case .flight:     return "✈️"
        case .hotel:      return "🏨"
        case .car:        return "🚗"
        case .restaurant: return "🍽️"
        case .activity:   return "🎭"
        case .transport:  return "🚌"
        case .cruise:     return "🚢"
        case .note:       return "📋"
        case .place:      return "📍"
        case .journal:    return "📷"
        }
    }
}

@Model
final class ItineraryItem {
    var id: UUID = UUID()
    var typeRaw: String = ItemType.note.rawValue
    var title: String = ""
    var time: Date? = nil
    var confirmationNumber: String? = nil
    var notes: String? = nil
    var createdAt: Date = Date()

    // Flexible key-value storage for type-specific fields
    // e.g. flight: ["airline":"United","flightNumber":"UA837","seat":"24A","terminal":"3","origin":"SFO","destination":"NRT"]
    var details: [String: String] = [:]

    var day: TripDay?

    var type: ItemType {
        get { ItemType(rawValue: typeRaw) ?? .note }
        set { typeRaw = newValue.rawValue }
    }

    init(type: ItemType, title: String, time: Date? = nil) {
        self.id = UUID()
        self.typeRaw = type.rawValue
        self.title = title
        self.time = time
        self.createdAt = Date()
    }
}
