import SwiftUI
import UIKit

struct SettingsView: View {
    @EnvironmentObject private var store: StoreService
    @Environment(\.theme) private var theme

    private let appVersion  = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    private let buildNumber = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"

    @State private var apiKeyInput   = ""
    @State private var hasKey        = APIKeyService.shared.hasKey
    @State private var apiKeySaved   = false
    @State private var apiKeyError:  String?
    @EnvironmentObject private var notifService: NotificationService

    @State private var showingPaywall      = false
    @State private var showingChangePlan   = false
    @State private var showingWelcome      = false
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack {
                theme.bg.ignoresSafeArea()

                List {
                    // App icon header
                    Section {
                        appIconHeader
                            .listRowBackground(theme.surface)
                    }

                    // Subscription status
                    planSection

                    // Email Auto-Parse
                    Section {
                        emailParseSection
                    } header: {
                        sectionHeader("Email Auto-Parse")
                    }
                    .listRowBackground(theme.surface)

                    // Notifications
                    Section {
                        NavigationLink(destination: NotificationsSettingsView()) {
                            settingsRowLabel(
                                icon: notifService.masterEnabled ? "bell.fill" : "bell.slash",
                                iconColor: theme.accent,
                                label: "Notifications"
                            )
                        }
                    } header: {
                        sectionHeader("Reminders")
                    }
                    .listRowBackground(theme.surface)

                    // Help
                    Section {
                        settingsRow(
                            icon: "hand.wave",
                            iconColor: theme.accent,
                            label: "Show Welcome Guide"
                        ) {
                            hasSeenWelcome = false
                            showingWelcome = true
                        }
                    } header: {
                        sectionHeader("Help")
                    }
                    .listRowBackground(theme.surface)

                    // About
                    Section {
                        HStack {
                            Text("Developer")
                                .foregroundStyle(theme.ink)
                            Spacer()
                            Text("Tony Martinez").foregroundStyle(theme.ink2)
                        }
                        HStack {
                            Text("Version")
                                .foregroundStyle(theme.ink)
                            Spacer()
                            Text("\(appVersion) (\(buildNumber))").foregroundStyle(theme.ink2)
                        }
                        Link(destination: URL(string: "https://happenuponapp.netlify.app/privacy.html")!) {
                            HStack {
                                Text("Privacy Policy").foregroundStyle(theme.ink)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption)
                                    .foregroundStyle(theme.ink3)
                            }
                        }
                        Link(destination: URL(string: "https://happenuponapp.netlify.app/terms.html")!) {
                            HStack {
                                Text("Terms of Use").foregroundStyle(theme.ink)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption)
                                    .foregroundStyle(theme.ink3)
                            }
                        }
                    } header: {
                        sectionHeader("About")
                    }
                    .listRowBackground(theme.surface)

                    // Developer Tools (DEBUG builds only — never ships to App Store)
                    #if DEBUG
                    Section {
                        Toggle(isOn: Binding(
                            get: { store.debugForceProEnabled },
                            set: { store.debugForceProEnabled = $0 }
                        )) {
                            HStack(spacing: 12) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 7)
                                        .fill(Color.orange.opacity(0.15))
                                        .frame(width: 30, height: 30)
                                    Image(systemName: "hammer.fill")
                                        .font(.system(size: 13))
                                        .foregroundStyle(.orange)
                                }
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Force Pro Mode")
                                        .foregroundStyle(theme.ink)
                                    Text("Simulates a Pro subscription for testing")
                                        .font(.system(size: 11))
                                        .foregroundStyle(theme.ink3)
                                }
                            }
                        }
                        .tint(.orange)
                    } header: {
                        sectionHeader("Developer Tools 🛠")
                    } footer: {
                        Text("This section only appears in Debug builds and is removed from App Store releases.")
                            .font(.system(size: 11))
                            .foregroundStyle(theme.ink3)
                    }
                    .listRowBackground(theme.surface)
                    #endif

                    // Footer
                    Section {
                        Text("HappenUpon · Made with care ♥")
                            .font(.system(size: 12))
                            .foregroundStyle(theme.ink3)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .listRowBackground(Color.clear)
                    }
                }
                .scrollContentBackground(.hidden)
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.large)
        }
        .sheet(isPresented: $showingPaywall)    { PaywallView() }
        .sheet(isPresented: $showingChangePlan) { ChangePlanSheet() }
        .sheet(isPresented: $showingWelcome)    { WelcomeView() }
    }

    // MARK: - App icon header

    private var appIconHeader: some View {
        HStack(spacing: 16) {
            Group {
                if let icon = UIImage(named: "AppIcon") {
                    Image(uiImage: icon)
                        .resizable()
                        .scaledToFill()
                } else {
                    ZStack {
                        LinearGradient(
                            colors: [Color(red: 0.40, green: 0.75, blue: 1.00),
                                     Color(red: 0.85, green: 0.95, blue: 1.00)],
                            startPoint: .top, endPoint: .bottom
                        )
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 30, weight: .medium))
                            .foregroundStyle(.white)
                    }
                }
            }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.10), radius: 4, y: 2)

            VStack(alignment: .leading, spacing: 4) {
                Text("HappenUpon")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(theme.ink)
                Text("Version \(appVersion) (\(buildNumber))")
                    .font(.system(size: 13))
                    .foregroundStyle(theme.ink2)
            }
            Spacer()
        }
        .padding(.vertical, 6)
    }

    // MARK: - Plan section

    @ViewBuilder
    private var planSection: some View {
        if store.isPro {
            Section {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 9)
                            .fill(Color.yellow.opacity(0.18))
                            .frame(width: 36, height: 36)
                        Image(systemName: "star.fill")
                            .font(.system(size: 15))
                            .foregroundStyle(.yellow)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text("HappenUpon Pro")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(theme.ink)
                        Text(activePlanLabel)
                            .font(.system(size: 12))
                            .foregroundStyle(theme.ink2)
                    }
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
                .padding(.vertical, 2)

                settingsRow(icon: "arrow.triangle.2.circlepath", iconColor: theme.accent, label: "Change Plan") {
                    showingChangePlan = true
                }
                settingsRow(icon: "arrow.down.circle", iconColor: theme.ink2, label: "Restore Purchases") {
                    Task { await store.restore() }
                }
                if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                    Link(destination: url) {
                        settingsRowLabel(icon: "creditcard", iconColor: theme.ink2, label: "Manage Subscription")
                    }
                }
            } header: {
                sectionHeader("Subscription")
            }
            .listRowBackground(theme.surface)
        } else {
            Section {
                Button { showingPaywall = true } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 9)
                                .fill(theme.accent.opacity(0.12))
                                .frame(width: 36, height: 36)
                            Image(systemName: "sparkles")
                                .font(.system(size: 15))
                                .foregroundStyle(theme.accent)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Free Plan")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(theme.ink)
                            Text("2 active trips · Upgrade for unlimited access")
                                .font(.system(size: 12))
                                .foregroundStyle(theme.ink2)
                        }
                        Spacer()
                        Text("Upgrade")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(theme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(theme.accent.opacity(0.12), in: Capsule())
                    }
                }
                .buttonStyle(.plain)

                settingsRow(icon: "arrow.down.circle", iconColor: theme.ink2, label: "Restore Purchases") {
                    Task { await store.restore() }
                }
            } header: {
                sectionHeader("Subscription")
            }
            .listRowBackground(theme.surface)
        }
    }

    // MARK: - Email parse section

    @ViewBuilder
    private var emailParseSection: some View {
        if store.isPro {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                Text("Powered by HappenUpon Pro — no API key needed")
                    .font(.system(size: 14))
                    .foregroundStyle(theme.ink2)
            }
            .padding(.vertical, 2)
        } else if hasKey {
            HStack {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                Text("API key saved")
                    .foregroundStyle(theme.ink)
                Spacer()
                Button("Remove") {
                    APIKeyService.shared.delete()
                    hasKey = false
                    apiKeyInput = ""
                }
                .foregroundStyle(.red)
                .font(.system(size: 13))
            }
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("Paste any booking confirmation email and we'll extract the details automatically. Use HappenUpon Pro or bring your own free Anthropic API key.")
                    .font(.system(size: 13))
                    .foregroundStyle(theme.ink2)
                    .lineSpacing(2)

                Link(destination: URL(string: "https://console.anthropic.com/settings/keys")!) {
                    HStack(spacing: 4) {
                        Image(systemName: "key")
                        Text("Get a free Anthropic API key")
                    }
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(theme.accent)
                }

                SecureField("sk-ant-...", text: $apiKeyInput)
                    .font(.system(size: 14))
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .foregroundStyle(theme.ink)

                if let error = apiKeyError {
                    Text(error).font(.caption).foregroundStyle(.red)
                }

                Button("Save API Key") { saveAPIKey() }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.accent)
                    .disabled(apiKeyInput.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.vertical, 4)
        }
    }

    // MARK: - Row helpers

    private func settingsRow(icon: String, iconColor: Color, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            settingsRowLabel(icon: icon, iconColor: iconColor, label: label)
        }
        .buttonStyle(.plain)
    }

    private func settingsRowLabel(icon: String, iconColor: Color, label: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 30, height: 30)
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(iconColor)
            }
            Text(label)
                .foregroundStyle(theme.ink)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(theme.ink3)
        }
    }

    private func sectionHeader(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .bold))
            .tracking(1.0)
            .foregroundStyle(theme.ink3)
            .textCase(nil)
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
}
