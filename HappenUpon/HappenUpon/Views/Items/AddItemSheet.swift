import SwiftUI

struct AddItemSheet: View {
    let day: TripDay
    let trip: Trip
    @Environment(\.dismiss)  private var dismiss
    @Environment(\.theme)    private var theme
    @EnvironmentObject private var store: StoreService

    @State private var showingEmailParse  = false
    @State private var showingPaywall     = false
    @State private var showingFlightForm  = false
    @State private var showingNoteForm    = false
    @State private var showingHotelForm   = false
    @State private var selectedOtherType: ItemType? = nil   // restaurant/activity/car/etc.

    // Two rows of item types
    private let row1: [ItemType] = [.flight, .hotel, .restaurant, .activity, .car]
    private let row2: [ItemType] = [.transport, .cruise, .place, .note, .journal]

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                // Drag indicator
                Capsule()
                    .fill(theme.ink3.opacity(0.35))
                    .frame(width: 36, height: 4)
                    .padding(.top, 10)
                    .padding(.bottom, 16)

                // Title + close
                HStack {
                    Text("Add to Day")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(theme.ink)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(theme.ink2)
                            .frame(width: 28, height: 28)
                            .background(theme.surfaceAlt, in: Circle())
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)

                // Item type grid (2 rows × 5)
                VStack(spacing: 12) {
                    itemRow(row1)
                    itemRow(row2)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)

                // Email parse banner
                emailParseBanner
                    .padding(.horizontal, 16)
                    .padding(.bottom, 32)
            }
        }
        .presentationDetents([.height(360)])
        .presentationDragIndicator(.hidden)
        .presentationCornerRadius(28)
        .sheet(isPresented: $showingEmailParse) {
            ParseEmailSheet(trip: trip)
        }
        .sheet(isPresented: $showingPaywall) {
            PaywallView()
        }
        .sheet(isPresented: $showingFlightForm) {
            FlightFormView(day: day, onSave: {
                showingFlightForm = false
                dismiss()
            })
        }
        .sheet(isPresented: $showingNoteForm) {
            NoteFormView(day: day, onSave: {
                showingNoteForm = false
                dismiss()
            })
        }
        .sheet(isPresented: $showingHotelForm) {
            HotelFormView(day: day, onSave: {
                showingHotelForm = false
                dismiss()
            })
        }
        .sheet(item: $selectedOtherType) { type in
            NavigationStack {
                ItemFormView(type: type, day: day, onSave: {
                    selectedOtherType = nil
                    dismiss()
                })
            }
        }
    }

    // MARK: - Item type row

    @ViewBuilder
    private func itemRow(_ types: [ItemType]) -> some View {
        HStack(spacing: 8) {
            ForEach(types, id: \.self) { type in
                itemButton(for: type)
            }
        }
    }

    @ViewBuilder
    private func itemButton(for type: ItemType) -> some View {
        let tint = type.tint
        Button {
            switch type {
            case .flight:  showingFlightForm = true
            case .note:    showingNoteForm   = true
            case .hotel:   showingHotelForm  = true
            default:       selectedOtherType = type
            }
        } label: {
            ItemTypeChip(type: type, tint: tint)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Email parse banner

    private var canParse: Bool { store.isPro || APIKeyService.shared.hasKey }

    private var emailParseBanner: some View {
        Button {
            if canParse { showingEmailParse = true }
            else        { showingPaywall    = true }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(theme.accent.opacity(0.12))
                        .frame(width: 40, height: 40)
                    Image(systemName: canParse ? "envelope.open" : "envelope.open.badge.clock")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(theme.accent)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("Add from Confirmation Email")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(theme.ink)
                        if !canParse {
                            Text("PRO")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(0.4)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color.yellow.opacity(0.25), in: Capsule())
                                .foregroundStyle(.orange)
                        }
                    }
                    Text(canParse
                         ? "Paste any booking email — we'll fill the form"
                         : "Pro or add your own API key in Settings")
                        .font(.system(size: 12))
                        .foregroundStyle(theme.ink2)
                }

                Spacer(minLength: 0)

                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.ink3)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(theme.divider, lineWidth: 0.5)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Item type chip

struct ItemTypeChip: View {
    @Environment(\.theme) private var theme
    let type: ItemType
    let tint: ItemTint

    var body: some View {
        VStack(spacing: 7) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(tint.bg)
                    .frame(width: 52, height: 52)
                Image(systemName: type.sfSymbol)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(tint.fg)
            }
            Text(type.label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(theme.ink2)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
    }
}

// Legacy button kept for any remaining callers
struct ItemTypeButton: View {
    @Environment(\.theme) private var theme
    let type: ItemType

    var body: some View {
        VStack(spacing: 10) {
            Text(type.emoji)
                .font(.system(size: 34))
                .frame(width: 68, height: 68)
                .background(theme.surfaceAlt, in: RoundedRectangle(cornerRadius: 16))
            Text(type.label)
                .font(.caption)
                .fontWeight(.medium)
                .multilineTextAlignment(.center)
                .foregroundStyle(theme.ink)
        }
    }
}
