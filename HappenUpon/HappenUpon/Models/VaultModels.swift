import Foundation

struct TravelerVault: Codable {
    // Legacy single KTN — kept for backward-compat decode, migrated on load
    var ktn: String = ""
    var redressNumber: String = ""
    var knownTravelerEntries: [KnownTravelerEntry] = []
    var passports: [Passport] = []
    var loyaltyPrograms: [LoyaltyProgram] = []
    var emergencyContacts: [EmergencyContact] = []

    /// Migrate old single `ktn` string into `knownTravelerEntries` if needed.
    mutating func migrateIfNeeded() {
        guard !ktn.isEmpty && knownTravelerEntries.isEmpty else { return }
        knownTravelerEntries.append(KnownTravelerEntry(type: .tsaPreCheck, number: ktn))
        ktn = ""
    }
}

// MARK: - Known Traveler Entry

enum KTNType: String, Codable, CaseIterable {
    case tsaPreCheck  = "tsaPreCheck"
    case globalEntry  = "globalEntry"
    case nexus        = "nexus"
    case sentri       = "sentri"

    var label: String {
        switch self {
        case .tsaPreCheck: return "TSA PreCheck"
        case .globalEntry: return "Global Entry"
        case .nexus:       return "NEXUS"
        case .sentri:      return "SENTRI"
        }
    }

    var emoji: String {
        switch self {
        case .tsaPreCheck: return "✅"
        case .globalEntry: return "🌐"
        case .nexus:       return "🍁"
        case .sentri:      return "🔵"
        }
    }
}

struct KnownTravelerEntry: Codable, Identifiable {
    var id: UUID = UUID()
    var type: KTNType = .tsaPreCheck
    var number: String = ""
    var expiryDate: Date? = nil
}

// MARK: - Passport

struct Passport: Codable, Identifiable {
    var id: UUID = UUID()
    var country: String = ""
    var number: String = ""
    var expiryDate: Date = Date()
    var issuedDate: Date = Date()
}

// MARK: - Loyalty

enum LoyaltyCategory: String, Codable, CaseIterable {
    case airline   = "airline"
    case hotel     = "hotel"
    case carRental = "carRental"
    case other     = "other"

    var label: String {
        switch self {
        case .airline:   return "Airline"
        case .hotel:     return "Hotel"
        case .carRental: return "Car Rental"
        case .other:     return "Other"
        }
    }

    var emoji: String {
        switch self {
        case .airline:   return "✈️"
        case .hotel:     return "🏨"
        case .carRental: return "🚗"
        case .other:     return "⭐️"
        }
    }
}

struct LoyaltyProgram: Codable, Identifiable {
    var id: UUID = UUID()
    var category: LoyaltyCategory = .airline
    var programName: String = ""
    var memberNumber: String = ""
    var tier: String = ""
}

// MARK: - Emergency Contact

struct EmergencyContact: Codable, Identifiable {
    var id: UUID = UUID()
    var name: String = ""
    var relationship: String = ""
    var phone: String = ""
    var email: String = ""
}
