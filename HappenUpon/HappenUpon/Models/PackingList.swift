import Foundation
import SwiftData

/// Per-trip packing list. One PackingList belongs to one Trip.
/// State is keyed by `gender:catKey:itemName` so switching the gender
/// view on the results screen preserves what's been packed per persona.
@Model
final class PackingList {
    var id: UUID = UUID()
    var createdAt: Date = Date()

    // Inverse — set automatically by SwiftData via Trip.packingList.
    var trip: Trip?

    // Wizard answers
    var gender: String = "women"   // "men" | "women" | "child"
    var days: Int = 7
    var climate: String = "hot"    // "hot" | "mild" | "cold" | "tropical"
    // multi-select: business / formal / beach / hiking / gym / nightlife
    // plus utility tags: laundry / carryon
    var tags: [String] = []

    /// True once the wizard has been completed at least once.
    /// Decides whether the entry button opens the wizard or jumps to results.
    var hasBeenGenerated: Bool = false

    // Per-item state — stored as "gender:catKey:itemName" IDs.
    // CloudKit requires simple types for sync; [String] arrays sync fine.
    var packedIDs: [String] = []
    var skippedIDs: [String] = []

    /// Custom items keyed by "gender:catKey" → [CustomItem], JSON-encoded.
    @Attribute(.externalStorage) var customItemsData: Data?

    init(trip: Trip? = nil) {
        self.id = UUID()
        self.trip = trip
        self.createdAt = Date()
    }

    // MARK: - Set membership helpers (work around CloudKit's no-Set constraint)

    func isPacked(_ id: String) -> Bool { packedIDs.contains(id) }
    func isSkipped(_ id: String) -> Bool { skippedIDs.contains(id) }

    func togglePacked(_ id: String) {
        if let idx = packedIDs.firstIndex(of: id) { packedIDs.remove(at: idx) }
        else { packedIDs.append(id) }
    }

    func toggleSkipped(_ id: String) {
        if let idx = skippedIDs.firstIndex(of: id) { skippedIDs.remove(at: idx) }
        else { skippedIDs.append(id) }
    }

    // MARK: - Custom items

    struct CustomItem: Codable, Hashable {
        var name: String
        var qty: Int
    }

    func customItems(gender g: String, catKey: String) -> [CustomItem] {
        guard let data = customItemsData,
              let dict = try? JSONDecoder().decode([String: [CustomItem]].self, from: data)
        else { return [] }
        return dict["\(g):\(catKey)"] ?? []
    }

    func addCustomItem(_ name: String, gender g: String, catKey: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }

        var dict: [String: [CustomItem]] = [:]
        if let data = customItemsData,
           let existing = try? JSONDecoder().decode([String: [CustomItem]].self, from: data) {
            dict = existing
        }
        let key = "\(g):\(catKey)"
        var items = dict[key] ?? []
        // Avoid duplicate names (the generator uses name as the id within a category)
        guard !items.contains(where: { $0.name.caseInsensitiveCompare(trimmed) == .orderedSame }) else { return }
        items.append(CustomItem(name: trimmed, qty: 1))
        dict[key] = items
        customItemsData = try? JSONEncoder().encode(dict)
    }
}
