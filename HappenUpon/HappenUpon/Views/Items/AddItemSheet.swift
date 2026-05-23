import SwiftUI

struct AddItemSheet: View {
    let day: TripDay
    let trip: Trip
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: StoreService

    @State private var showingEmailParse = false
    @State private var showingPaywall = false

    private let columns = Array(repeating: GridItem(.flexible()), count: 3)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Email parse banner
                    Button {
                        if store.isPro {
                            showingEmailParse = true
                        } else {
                            showingPaywall = true
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: store.isPro ? "envelope.open" : "envelope.open.badge.clock")
                                .font(.title2)
                                .frame(width: 44, height: 44)
                                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                                .foregroundStyle(Color.accentColor)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text("Add from Confirmation Email")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(.primary)
                                    if !store.isPro {
                                        Text("PRO")
                                            .font(.caption2)
                                            .fontWeight(.bold)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 2)
                                            .background(.yellow.opacity(0.25), in: Capsule())
                                            .foregroundStyle(.orange)
                                    }
                                }
                                Text(store.isPro
                                     ? "Paste any booking email — we'll fill the form"
                                     : "Upgrade to Pro to auto-parse confirmation emails")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal)

                    // Item type grid
                    LazyVGrid(columns: columns, spacing: 20) {
                        ForEach(ItemType.allCases, id: \.self) { type in
                            NavigationLink {
                                ItemFormView(type: type, day: day, onSave: { dismiss() })
                            } label: {
                                ItemTypeButton(type: type)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical)
            }
            .navigationTitle("Add to Day")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showingEmailParse) {
                ParseEmailSheet(trip: trip)
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallView()
            }
        }
    }
}

struct ItemTypeButton: View {
    let type: ItemType

    var body: some View {
        VStack(spacing: 10) {
            Text(type.emoji)
                .font(.system(size: 34))
                .frame(width: 68, height: 68)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 16))
            Text(type.label)
                .font(.caption)
                .fontWeight(.medium)
                .multilineTextAlignment(.center)
                .foregroundStyle(.primary)
        }
    }
}
