import SwiftUI

// Shared card style used by FlightFormView, HotelFormView, and future item forms.
// Applies the theme surface background + hairline divider border + horizontal padding.

struct FormCardModifier: ViewModifier {
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(theme.divider, lineWidth: 0.5))
            .padding(.horizontal, 16)
    }
}

extension View {
    func formCard() -> some View {
        modifier(FormCardModifier())
    }
}
