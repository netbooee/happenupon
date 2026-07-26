import Foundation

// MARK: - Packing data types

struct PackingCategory: Identifiable {
    let id: String        // matches `key` — "docs", "clothing", etc.
    var key: String { id }
    let label: String
    let symbol: String    // SF Symbol
    let items: [PackingItem]
}

struct PackingItem: Hashable {
    let name: String
    let qty: Int
    var isCustom: Bool = false
}

// MARK: - Category tints (mirror PACK_CAT_TINT from the prototype)

struct PackingTint {
    let bgHex: String
    let fgHex: String

    // Adaptive colors are provided to keep dark mode looking right.
    static let docs     = PackingTint(bgHex: "#E7E2F2", fgHex: "#5B4B9E")
    static let clothing = PackingTint(bgHex: "#E3EEFB", fgHex: "#2A6FBF")
    static let footwear = PackingTint(bgHex: "#F2E9D8", fgHex: "#7A6238")
    static let toiletry = PackingTint(bgHex: "#DDEEEE", fgHex: "#1F7878")
    static let tech     = PackingTint(bgHex: "#EFECE6", fgHex: "#5C544A")
    static let weather  = PackingTint(bgHex: "#FBEAD2", fgHex: "#A86619")

    static func forKey(_ key: String) -> PackingTint {
        switch key {
        case "docs":     return .docs
        case "clothing": return .clothing
        case "footwear": return .footwear
        case "toiletry": return .toiletry
        case "tech":     return .tech
        case "weather":  return .weather
        default:         return .docs
        }
    }
}

// MARK: - Static option metadata

enum PackingClimate: String, CaseIterable, Identifiable {
    case hot, mild, cold, tropical

    var id: String { rawValue }
    var label: String {
        switch self {
        case .hot:      return "Hot & sunny"
        case .mild:     return "Mild & temperate"
        case .cold:     return "Cold"
        case .tropical: return "Tropical & rainy"
        }
    }
    var sub: String {
        switch self {
        case .hot:      return "Beach, desert, 25°C +"
        case .mild:     return "Spring / autumn, layers"
        case .cold:     return "Winter, snow, below 5°C"
        case .tropical: return "Humid, monsoon, showers"
        }
    }
    var symbol: String {
        switch self {
        case .hot:      return "sun.max.fill"
        case .mild:     return "cloud.sun.fill"
        case .cold:     return "snowflake"
        case .tropical: return "umbrella.fill"
        }
    }
}

enum PackingStyle: String, CaseIterable, Identifiable {
    case business, formal, beach, hiking, gym, nightlife

    var id: String { rawValue }
    var label: String {
        switch self {
        case .business:  return "Business"
        case .formal:    return "Formal events"
        case .beach:     return "Beach & pool"
        case .hiking:    return "Outdoors & hiking"
        case .gym:       return "Gym & fitness"
        case .nightlife: return "Nightlife"
        }
    }
    var symbol: String {
        switch self {
        case .business:  return "briefcase.fill"
        case .formal:    return "theatermasks.fill"
        case .beach:     return "beach.umbrella.fill"
        case .hiking:    return "mountain.2.fill"
        case .gym:       return "figure.run"
        case .nightlife: return "sparkles"
        }
    }
}

// MARK: - Generator (port of genPackingList in happen-packing.jsx)

enum PackingGenerator {

    /// Generates the categorized packing list. Deterministic given the same inputs.
    /// - gender: "men" | "women" | "child"
    /// - climate: "hot" | "mild" | "cold" | "tropical"
    /// - tags: any of style ids + "laundry" + "carryon"
    static func generate(gender: String, days: Int, climate: String, tags: [String]) -> [PackingCategory] {
        let W = gender == "women"
        let C = gender == "child"
        let has = { (t: String) in tags.contains(t) }
        let cap = { (n: Double) in max(1, min(Int(n.rounded()), 14)) }
        let laundry = has("laundry")
        let mul: Double = (laundry && days > 5) ? 0.6 : 1.0
        let cd = { (perDay: Double, extra: Double) in cap(Double(days) * perDay * mul + extra) }

        var cats: [PackingCategory] = []

        // — Essentials & Documents —
        var docs: [PackingItem] = [
            PackingItem(name: "Passport / ID", qty: 1)
        ]
        if C { docs.append(PackingItem(name: "Travel consent letter", qty: 1)) }
        else { docs.append(PackingItem(name: "Wallet & bank cards", qty: 1)) }
        docs.append(PackingItem(name: "Phone", qty: 1))
        docs.append(PackingItem(name: "Boarding passes", qty: 1))
        if !C { docs.append(PackingItem(name: "Cash (local currency)", qty: 1)) }
        if has("business") && !C { docs.append(PackingItem(name: "Business cards", qty: 1)) }
        docs.append(PackingItem(name: "Keys", qty: 1))
        cats.append(PackingCategory(id: "docs", label: "Essentials & Documents",
                                    symbol: "doc.text.fill", items: docs))

        // — Clothing —
        var clothing: [PackingItem] = []
        if C {
            clothing.append(PackingItem(name: "Underwear", qty: cap(Double(days) + 2)))
            clothing.append(PackingItem(name: "Socks", qty: cap(Double(days) + 2)))
            clothing.append(PackingItem(name: "T-shirts / tops", qty: cd(1, 1)))
            clothing.append(PackingItem(name: "Trousers / leggings", qty: cap(Double(days) / 2 + 1)))
            if climate == "hot" || climate == "tropical" {
                clothing.append(PackingItem(name: "Shorts", qty: cap(Double(days) / 2)))
            }
            if climate == "mild" || climate == "cold" {
                clothing.append(PackingItem(name: "Jumper / hoodie", qty: climate == "cold" ? 3 : 2))
            }
            clothing.append(PackingItem(name: "Pyjamas", qty: 2))
            clothing.append(PackingItem(name: "Spare full outfit", qty: 2))
        } else {
            clothing.append(PackingItem(name: W ? "Underwear" : "Boxers / briefs", qty: cap(Double(days) + 1)))
            clothing.append(PackingItem(name: "Socks", qty: cap(Double(days) + 1)))
            if W { clothing.append(PackingItem(name: "Bras", qty: cap(Double(days) / 3 + 1))) }
            clothing.append(PackingItem(name: W ? "Tops / blouses" : "T-shirts", qty: cd(0.8, 1)))
            if climate != "cold" {
                clothing.append(PackingItem(name: W ? "Dresses" : "Casual shirts", qty: cd(0.34, 0)))
            }
            clothing.append(PackingItem(name: W ? "Jeans / trousers" : "Trousers / chinos",
                                        qty: cap(Double(days) / 4 + 1)))
            if climate == "hot" || climate == "tropical" {
                clothing.append(PackingItem(name: W ? "Shorts / skirts" : "Shorts", qty: cap(Double(days) / 3)))
            }
            if climate == "mild" || climate == "cold" {
                clothing.append(PackingItem(name: W ? "Sweater / cardigan" : "Sweater / hoodie",
                                            qty: climate == "cold" ? 3 : 2))
            }
            clothing.append(PackingItem(name: "Sleepwear", qty: 2))
            if has("business") {
                clothing.append(PackingItem(name: W ? "Blazer" : "Blazer / suit", qty: cap(Double(days) / 4)))
            }
            if has("formal") {
                clothing.append(PackingItem(name: W ? "Evening dress" : "Dress shirt + tie", qty: 1))
            }
            if has("gym") {
                clothing.append(PackingItem(name: "Activewear set", qty: cap(Double(days) / 2)))
            }
        }
        cats.append(PackingCategory(id: "clothing", label: "Clothing",
                                    symbol: "tshirt.fill", items: clothing))

        // — Footwear —
        var shoes: [PackingItem] = [PackingItem(name: C ? "Trainers" : "Everyday sneakers", qty: 1)]
        if !C && (has("business") || has("formal")) {
            shoes.append(PackingItem(name: W ? "Heels / dress flats" : "Dress shoes", qty: 1))
        }
        if climate == "hot" || has("beach") {
            shoes.append(PackingItem(name: (W || C) ? "Sandals" : "Flip-flops", qty: 1))
        }
        if has("hiking") {
            shoes.append(PackingItem(name: C ? "Sturdy walking shoes" : "Hiking boots", qty: 1))
        }
        if !C && has("gym") {
            shoes.append(PackingItem(name: "Trainers", qty: 1))
        }
        if C && climate == "tropical" {
            shoes.append(PackingItem(name: "Wellies / rain boots", qty: 1))
        }
        cats.append(PackingCategory(id: "footwear", label: "Footwear",
                                    symbol: "shoe.fill", items: shoes))

        // — Toiletries —
        var toils: [PackingItem] = []
        if C {
            toils = [
                PackingItem(name: "Kids toothbrush & toothpaste", qty: 1),
                PackingItem(name: "Kids shampoo & body wash", qty: 1),
                PackingItem(name: "Hairbrush / comb", qty: 1),
                PackingItem(name: "Wet wipes", qty: 1),
                PackingItem(name: "Plasters & child medicine", qty: 1),
            ]
            if climate == "hot" || climate == "tropical" {
                toils.append(PackingItem(name: "Kids SPF 50 sunscreen", qty: 1))
            }
        } else {
            toils = [
                PackingItem(name: "Toothbrush & toothpaste", qty: 1),
                PackingItem(name: "Deodorant", qty: 1),
                PackingItem(name: "Shampoo & conditioner", qty: 1),
                PackingItem(name: "Body wash", qty: 1),
                PackingItem(name: "Skincare / moisturizer", qty: 1),
                PackingItem(name: W ? "Razor & shaving cream" : "Razor & shaving kit", qty: 1),
                PackingItem(name: "Hairbrush / comb", qty: 1),
            ]
            if W {
                toils.append(PackingItem(name: "Makeup kit", qty: 1))
                toils.append(PackingItem(name: "Hair ties & clips", qty: 1))
                toils.append(PackingItem(name: "Period supplies", qty: 1))
            }
            if climate == "hot" || climate == "tropical" {
                toils.append(PackingItem(name: "SPF 50 sunscreen", qty: 1))
            }
            if climate == "cold" {
                toils.append(PackingItem(name: "Lip balm & hand cream", qty: 1))
            }
            toils.append(PackingItem(name: "Medications & vitamins", qty: 1))
        }
        cats.append(PackingCategory(id: "toiletry", label: "Toiletries",
                                    symbol: "drop.fill", items: toils))

        // — Tech —
        var tech: [PackingItem] = [
            PackingItem(name: "Phone charger", qty: 1),
            PackingItem(name: C ? "Tablet & charger" : "Power bank", qty: 1),
            PackingItem(name: "Travel plug adapter", qty: 1),
            PackingItem(name: C ? "Kids headphones" : "Earbuds / headphones", qty: 1),
        ]
        if !C && has("business") {
            tech.append(PackingItem(name: "Laptop & charger", qty: 1))
        }
        if !C && !has("business") && days >= 4 {
            tech.append(PackingItem(name: "Camera", qty: 1))
        }
        cats.append(PackingCategory(id: "tech", label: "Tech & Gadgets",
                                    symbol: "powerplug.fill", items: tech))

        // — Weather & Activity extras —
        var extras: [PackingItem] = []
        switch climate {
        case "hot":
            extras.append(contentsOf: [
                PackingItem(name: "Sunglasses", qty: 1),
                PackingItem(name: "Sun hat / cap", qty: 1),
                PackingItem(name: "Swimwear", qty: W ? 2 : 1),
                PackingItem(name: "Reusable water bottle", qty: 1),
            ])
            if C { extras.append(PackingItem(name: "Swim armbands / float", qty: 1)) }
        case "cold":
            extras.append(contentsOf: [
                PackingItem(name: "Winter coat", qty: 1),
                PackingItem(name: "Thermal base layers", qty: 2),
                PackingItem(name: "Gloves, beanie & scarf", qty: 1),
                PackingItem(name: "Warm wool socks", qty: cap(Double(days) / 2)),
            ])
        case "tropical":
            extras.append(contentsOf: [
                PackingItem(name: "Packable rain jacket", qty: 1),
                PackingItem(name: "Compact umbrella", qty: 1),
                PackingItem(name: "Insect repellent", qty: 1),
                PackingItem(name: "Quick-dry towel", qty: 1),
            ])
        default: // mild
            extras.append(contentsOf: [
                PackingItem(name: "Light jacket", qty: 1),
                PackingItem(name: "Compact umbrella", qty: 1),
                PackingItem(name: "Sunglasses", qty: 1),
            ])
        }
        if has("beach") {
            extras.append(PackingItem(name: "Beach towel", qty: 1))
            extras.append(PackingItem(name: "Dry bag", qty: 1))
        }
        if has("hiking") {
            extras.append(PackingItem(name: "Daypack", qty: 1))
            extras.append(PackingItem(name: "Refillable water bottle", qty: 1))
        }
        if C {
            extras.append(PackingItem(name: "Comforter / soft toy", qty: 1))
            extras.append(PackingItem(name: "Travel snacks", qty: 1))
            extras.append(PackingItem(name: "Activity / colouring books", qty: 1))
        }
        let weatherSymbol = climate == "cold" ? "snowflake" : "umbrella.fill"
        cats.append(PackingCategory(id: "weather", label: "Weather & Extras",
                                    symbol: weatherSymbol, items: extras))

        return cats
    }

    /// Builds the "gender:catKey:itemName" ID used for packed/skipped state.
    static func id(gender: String, catKey: String, name: String) -> String {
        "\(gender):\(catKey):\(name)"
    }
}
