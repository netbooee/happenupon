import SwiftUI
import UIKit

// MARK: - Theme

enum AppTheme: String, CaseIterable {
    case dusk    = "dusk"
    case tide    = "tide"
    case classic = "classic"

    var label: String {
        switch self {
        case .dusk:    return "Dusk"
        case .tide:    return "Tide"
        case .classic: return "Classic"
        }
    }

    var bg:         Color { palette.bg }
    var surface:    Color { palette.surface }
    var surfaceAlt: Color { palette.surfaceAlt }
    var ink:        Color { palette.ink }
    var ink2:       Color { palette.ink2 }
    var ink3:       Color { palette.ink3 }
    var divider:    Color { palette.divider }
    var accent:     Color { palette.accent }
    var accentSoft: Color { palette.accentSoft }

    private var palette: ThemePalette {
        switch self {
        case .dusk:    return .dusk
        case .tide:    return .tide
        case .classic: return .classic
        }
    }
}

private struct ThemePalette {
    let bg, surface, surfaceAlt, ink, ink2, ink3, divider, accent, accentSoft: Color

    // MARK: Dusk — warm terracotta
    // Light: cream + warm whites   Dark: deep warm charcoal + terracotta
    static let dusk = ThemePalette(
        bg:         .adaptive(light: "#F5F1EA", dark: "#1A1714"),
        surface:    .adaptive(light: "#FFFFFF", dark: "#252119"),
        surfaceAlt: .adaptive(light: "#FAF7F2", dark: "#1F1C18"),
        ink:        .adaptive(light: "#1A1816", dark: "#EDE9E2"),
        ink2:       .adaptive(light: "#5C544A", dark: "#A89E92"),
        ink3:       .adaptive(light: "#9E978C", dark: "#6B6259"),
        divider:    .adaptiveOpacity(light: "#1A1816", dark: "#EDE9E2", lightOpacity: 0.07, darkOpacity: 0.10),
        accent:     .adaptive(light: "#C5573D", dark: "#D97059"),
        accentSoft: .adaptive(light: "#FBE9E3", dark: "#3A1E18")
    )

    // MARK: Tide — coastal blue
    // Light: soft grey-blue + white   Dark: deep navy + sky blue
    static let tide = ThemePalette(
        bg:         .adaptive(light: "#EEF1F4", dark: "#0C1220"),
        surface:    .adaptive(light: "#FFFFFF", dark: "#151E30"),
        surfaceAlt: .adaptive(light: "#F6F8FB", dark: "#111828"),
        ink:        .adaptive(light: "#0E1726", dark: "#E4ECF6"),
        ink2:       .adaptive(light: "#475569", dark: "#8AA3BF"),
        ink3:       .adaptive(light: "#94A3B8", dark: "#526880"),
        divider:    .adaptiveOpacity(light: "#0F172A", dark: "#E4ECF6", lightOpacity: 0.07, darkOpacity: 0.10),
        accent:     .adaptive(light: "#1F5FBF", dark: "#4A87D9"),
        accentSoft: .adaptive(light: "#E1ECFB", dark: "#18294A")
    )

    // MARK: Classic — iOS system style
    // Light: system grey + white   Dark: true iOS dark (grouped background)
    static let classic = ThemePalette(
        bg:         .adaptive(light: "#F2F2F7", dark: "#000000"),
        surface:    .adaptive(light: "#FFFFFF", dark: "#1C1C1E"),
        surfaceAlt: .adaptive(light: "#F8F8FB", dark: "#2C2C2E"),
        ink:        .adaptive(light: "#000000", dark: "#FFFFFF"),
        ink2:       .adaptiveOpacity(light: "#3C3C43", dark: "#EBEBF5", lightOpacity: 1.0, darkOpacity: 0.60),
        ink3:       .adaptiveOpacity(light: "#3C3C43", dark: "#EBEBF5", lightOpacity: 0.60, darkOpacity: 0.30),
        divider:    .adaptiveOpacity(light: "#3C3C43", dark: "#545458", lightOpacity: 0.18, darkOpacity: 0.65),
        accent:     .adaptive(light: "#007AFF", dark: "#0A84FF"),
        accentSoft: .adaptive(light: "#E1EFFE", dark: "#1C3561")
    )
}

// MARK: - Item Type Tints

struct ItemTint {
    let bg: Color
    let fg: Color
}

extension ItemType {
    var tint: ItemTint {
        switch self {
        case .flight:
            return ItemTint(
                bg: .adaptive(light: "#E3EEFB", dark: "#192B42"),
                fg: .adaptive(light: "#2A6FBF", dark: "#5A93D4")
            )
        case .hotel:
            return ItemTint(
                bg: .adaptive(light: "#F8E1E8", dark: "#3D1828"),
                fg: .adaptive(light: "#B73864", dark: "#D46382")
            )
        case .restaurant:
            return ItemTint(
                bg: .adaptive(light: "#FBEAD2", dark: "#3A2410"),
                fg: .adaptive(light: "#A86619", dark: "#D48C44")
            )
        case .activity:
            return ItemTint(
                bg: .adaptive(light: "#E9E0F5", dark: "#271B3C"),
                fg: .adaptive(light: "#6A45A8", dark: "#9470CC")
            )
        case .car:
            return ItemTint(
                bg: .adaptive(light: "#DEEFE2", dark: "#19311F"),
                fg: .adaptive(light: "#2E7D4A", dark: "#52A870")
            )
        case .transport:
            return ItemTint(
                bg: .adaptive(light: "#DDEEEE", dark: "#183030"),
                fg: .adaptive(light: "#1F7878", dark: "#3AA0A0")
            )
        case .cruise:
            return ItemTint(
                bg: .adaptive(light: "#DBE9F4", dark: "#182738"),
                fg: .adaptive(light: "#345D8B", dark: "#5A88B8")
            )
        case .note:
            return ItemTint(
                bg: .adaptive(light: "#EFECE6", dark: "#272420"),
                fg: .adaptive(light: "#5C544A", dark: "#9E978C")
            )
        case .place:
            return ItemTint(
                bg: .adaptive(light: "#F8DEDA", dark: "#3A1C18"),
                fg: .adaptive(light: "#B0432F", dark: "#D46A58")
            )
        case .journal:
            return ItemTint(
                bg: .adaptive(light: "#EDE0F5", dark: "#2B1C3E"),
                fg: .adaptive(light: "#7040A8", dark: "#9E6ACC")
            )
        }
    }
}

// MARK: - Theme Environment

struct ThemeKey: EnvironmentKey {
    static let defaultValue: AppTheme = .dusk
}

extension EnvironmentValues {
    var theme: AppTheme {
        get { self[ThemeKey.self] }
        set { self[ThemeKey.self] = newValue }
    }
}

// MARK: - Color Helpers

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }

    /// Returns a Color that automatically uses `lightHex` in light mode
    /// and `darkHex` in dark mode, without requiring @Environment in views.
    static func adaptive(light lightHex: String, dark darkHex: String) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(hex: darkHex)
                : UIColor(hex: lightHex)
        })
    }

    /// Adaptive color where each mode also has a custom opacity.
    static func adaptiveOpacity(
        light lightHex: String,
        dark darkHex: String,
        lightOpacity: CGFloat,
        darkOpacity: CGFloat
    ) -> Color {
        Color(UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(hex: darkHex).withAlphaComponent(darkOpacity)
                : UIColor(hex: lightHex).withAlphaComponent(lightOpacity)
        })
    }
}

// MARK: - UIColor hex init (used by adaptive helpers)

private extension UIColor {
    convenience init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            red: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: CGFloat(a) / 255
        )
    }
}

// MARK: - Destination Gradient

/// Deterministic gradient from a destination string.
/// Brightness adapts automatically for dark mode via UIColor dynamic provider.
struct DestinationGradient {
    static func colors(for destination: String) -> [Color] {
        let hash = abs(destination.unicodeScalars.reduce(0) { $0 &* 31 &+ Int($1.value) })
        let hue  = Double(hash % 360) / 360.0
        let hue2 = Double((hash + 40) % 360) / 360.0

        return [
            Color(UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(hue: hue,  saturation: 0.60, brightness: 0.65, alpha: 1)
                    : UIColor(hue: hue,  saturation: 0.55, brightness: 0.45, alpha: 1)
            }),
            Color(UIColor { traits in
                traits.userInterfaceStyle == .dark
                    ? UIColor(hue: hue2, saturation: 0.50, brightness: 0.50, alpha: 1)
                    : UIColor(hue: hue2, saturation: 0.45, brightness: 0.30, alpha: 1)
            })
        ]
    }
}
