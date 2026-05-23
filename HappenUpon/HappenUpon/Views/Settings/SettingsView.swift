import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var store: StoreService

    private let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    private let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"

    @State private var apiKeyInput = ""
    @State private var hasKey = APIKeyService.shared.hasKey
    @State private var apiKeySaved = false
    @State private var apiKeyError: String?
    @State private var showingPaywall = false
    @State private var showingChangePlan = false
    @State private var showingWelcome = false
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false

    var body: some View {
        NavigationStack {
            List {
                // App header
                Section {
                    HStack(spacing: 16) {
                        Group {
                            if let icon = UIImage(named: "AppIcon") {
                                Image(uiImage: icon)
                                    .resizable()
                                    .scaledToFill()
                            } else {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(LinearGradient(
                                        colors: [Color(red: 0.40, green: 0.75, blue: 1.00),
                                                 Color(red: 0.50, green: 0.40, blue: 0.95)],
                                        startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .overlay(Text("✈️").font(.system(size: 32)))
                            }
                        }
                        .frame(width: 64, height: 64)
                        .clipShape(RoundedRectangle(cornerRadius: 14))

                        VStack(alignment: .leading, spacing: 4) {
                            Text("HappenUpon")
                                .font(.title3)
                                .fontWeight(.bold)
                            Text("Version \(appVersion) (\(buildNumber))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                // Subscription status
                planSection

                // Email Auto-Parse — Pro uses Netlify proxy, free users need own key
                Section("Email Auto-Parse") {
                    if store.isPro {
                        HStack(spacing: 10) {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            Text("Powered by HappenUpon Pro — no API key needed")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    } else if hasKey {
                        HStack {
                            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            Text("API key saved")
                            Spacer()
                            Button("Remove") {
                                APIKeyService.shared.delete()
                                hasKey = false
                                apiKeyInput = ""
                            }
                            .foregroundStyle(.red)
                            .font(.caption)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Email Auto-Parse uses AI to extract booking details from confirmation emails. Pro subscribers get this for free — or enter your own Anthropic API key below.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Link(destination: URL(string: "https://console.anthropic.com/settings/keys")!) {
                                HStack(spacing: 4) {
                                    Image(systemName: "questionmark.circle")
                                    Text("How to get a free API key")
                                }
                                .font(.caption)
                            }
                            SecureField("sk-ant-...", text: $apiKeyInput)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                            if let error = apiKeyError {
                                Text(error).font(.caption).foregroundStyle(.red)
                            }
                            Button("Save Key") { saveAPIKey() }
                                .disabled(apiKeyInput.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Features") {
                    featureRow(emoji: "🗺️", title: "Multiple Trips",    detail: "Plan and manage your adventures")
                    featureRow(emoji: "✈️", title: "9 Item Types",       detail: "Flights, hotels, restaurants, activities & more")
                    featureRow(emoji: "🔒", title: "Secure Vault",       detail: "Passport, KTN & loyalty numbers in Keychain")
                    featureRow(emoji: "📄", title: "PDF Export",         detail: "Share your itinerary as a formatted PDF")
                    featureRow(emoji: "📧", title: "Email Auto-Parse",   detail: store.isPro ? "Paste any booking — extracted instantly" : "Pro feature")
                    featureRow(emoji: "☁️", title: "Trip Sharing",       detail: "Coming soon")
                }

                Section("Help") {
                    Button {
                        hasSeenWelcome = false
                        showingWelcome = true
                    } label: {
                        Label("Show Welcome Guide", systemImage: "hand.wave")
                    }
                }

                Section("About") {
                    HStack {
                        Text("Developer")
                        Spacer()
                        Text("Tony Martinez").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Version")
                        Spacer()
                        Text("\(appVersion) (\(buildNumber))").foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showingPaywall) {
                PaywallView()
            }
            .sheet(isPresented: $showingChangePlan) {
                ChangePlanSheet()
            }
            .sheet(isPresented: $showingWelcome) {
                WelcomeView()
            }
        }
    }

    // MARK: - Plan section

    @ViewBuilder
    private var planSection: some View {
        if store.isPro {
            Section("Subscription") {
                HStack(spacing: 12) {
                    Image(systemName: "star.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.yellow)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("HappenUpon Pro")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text(activePlanLabel)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
                .padding(.vertical, 2)

                Button("Change Plan") { showingChangePlan = true }

                Button("Restore Purchases") {
                    Task { await store.restore() }
                }
                .foregroundStyle(.secondary)

                if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                    Link("Manage Subscription", destination: url)
                }
            }
        } else {
            Section("Subscription") {
                Button { showingPaywall = true } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "star.circle")
                            .font(.title2)
                            .foregroundStyle(.yellow)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Free Plan")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(.primary)
                            Text("2 active/upcoming trips · Upgrade for unlimited access")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("Upgrade")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.accentColor.opacity(0.12), in: Capsule())
                            .foregroundStyle(Color.accentColor)
                    }
                }
                .buttonStyle(.plain)

                Button("Restore Purchases") {
                    Task { await store.restore() }
                }
                .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Helpers

    private var activePlanLabel: String {
        if store.purchasedIDs.contains(StoreService.lifetimeID) { return "Lifetime — thanks for your support!" }
        if store.purchasedIDs.contains(StoreService.yearlyID)   { return "Yearly subscription" }
        if store.purchasedIDs.contains(StoreService.monthlyID)  { return "Monthly subscription" }
        return "Active"
    }

    private func saveAPIKey() {
        do {
            try APIKeyService.shared.save(apiKeyInput)
            hasKey = true
            apiKeyError = nil
            apiKeyInput = ""
        } catch {
            apiKeyError = error.localizedDescription
        }
    }

    private func featureRow(emoji: String, title: String, detail: String) -> some View {
        HStack(spacing: 14) {
            Text(emoji)
                .font(.title3)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
