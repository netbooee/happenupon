import SwiftUI

struct WelcomeView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false
    @State private var neverShowAgain = true

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    // Hero
                    VStack(spacing: 12) {
                        Group {
                            if let icon = UIImage(named: "AppIcon") {
                                Image(uiImage: icon)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                RoundedRectangle(cornerRadius: 22)
                                    .fill(LinearGradient(
                                        colors: [Color(red: 0.40, green: 0.75, blue: 1.00),
                                                 Color(red: 0.50, green: 0.40, blue: 0.95)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .overlay(Text("✈️").font(.system(size: 40)))
                            }
                        }
                        .frame(width: 90, height: 90)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                        .shadow(color: .black.opacity(0.12), radius: 12, x: 0, y: 4)
                        .padding(.top, 40)

                        Text("Welcome to HappenUpon")
                            .font(.title)
                            .fontWeight(.bold)
                            .multilineTextAlignment(.center)

                        Text("Your personal travel itinerary planner.\nEverything in one place, right in your pocket.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                    .padding(.bottom, 36)

                    // Features
                    VStack(spacing: 0) {
                        featureRow(
                            emoji: "🗺️",
                            title: "Plan Every Trip",
                            detail: "Create day-by-day itineraries with flights, hotels, restaurants, activities and more.",
                            color: .blue
                        )
                        Divider().padding(.leading, 64)
                        featureRow(
                            emoji: "📧",
                            title: "Email Auto-Parse",
                            detail: "Paste any booking confirmation and we extract every detail instantly.",
                            color: .purple
                        )
                        Divider().padding(.leading, 64)
                        featureRow(
                            emoji: "🔒",
                            title: "Secure Vault",
                            detail: "Store your passport, Known Traveler Number, and loyalty cards in encrypted Keychain storage.",
                            color: .orange
                        )
                        Divider().padding(.leading, 64)
                        featureRow(
                            emoji: "☁️",
                            title: "Trip Sharing",
                            detail: "Share itineraries with travel companions via iCloud. Everyone stays in sync.",
                            color: .green
                        )
                        Divider().padding(.leading, 64)
                        featureRow(
                            emoji: "📄",
                            title: "PDF Export",
                            detail: "Export any itinerary as a beautifully formatted PDF to share or print.",
                            color: .red
                        )
                    }
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)
                    .padding(.bottom, 24)

                    // Tips
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Quick Tips")
                            .font(.headline)
                            .padding(.bottom, 2)
                        tipRow(icon: "plus.circle.fill", text: "Tap + on a trip to add any type of booking")
                        tipRow(icon: "doc.on.clipboard", text: "Use Email Auto-Parse to import confirmations instantly")
                        tipRow(icon: "person.2.circle.fill", text: "Share trips with the person icon in the top bar")
                        tipRow(icon: "square.and.arrow.up", text: "Export your itinerary as a PDF anytime")
                    }
                    .padding()
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                    .padding(.horizontal)
                    .padding(.bottom, 32)
                }
            }

            // Pinned bottom
            VStack(spacing: 12) {
                Divider()

                Toggle(isOn: $neverShowAgain) {
                    Text("Don't show this again")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)

                Button {
                    if neverShowAgain { hasSeenWelcome = true }
                    dismiss()
                } label: {
                    Text("Get Started")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(.regularMaterial)
        }
        .ignoresSafeArea(edges: .bottom)
    }

    private func featureRow(emoji: String, title: String, detail: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(color.opacity(0.15))
                    .frame(width: 44, height: 44)
                Text(emoji)
                    .font(.title3)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func tipRow(icon: String, text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(.blue)
                .frame(width: 20)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
