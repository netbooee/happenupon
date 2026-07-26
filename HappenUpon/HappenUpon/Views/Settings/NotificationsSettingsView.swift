import SwiftUI
import UserNotifications

struct NotificationsSettingsView: View {
    @EnvironmentObject private var notifService: NotificationService
    @Environment(\.theme) private var theme

    // Ordered list of notifiable types to display
    private let rows: [(typeRaw: String, emoji: String, label: String)] = [
        ("flight",     "✈️", "Flights"),
        ("hotel",      "🏨", "Hotel check-in"),
        ("restaurant", "🍽️", "Restaurant reservations"),
        ("activity",   "🎭", "Activities"),
        ("car",        "🚗", "Car rentals"),
        ("transport",  "🚌", "Transport"),
        ("cruise",     "🚢", "Cruise embarkation"),
    ]

    var body: some View {
        ZStack {
            theme.bg.ignoresSafeArea()
            List {
                masterSection
                if notifService.authorizationStatus == .denied {
                    deniedBanner
                }
                if notifService.masterEnabled && notifService.authorizationStatus != .denied {
                    typesSection
                }
            }
            .scrollContentBackground(.hidden)
            .listStyle(.insetGrouped)
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.large)
        .task { await notifService.refreshStatus() }
    }

    // MARK: - Master toggle

    private var masterSection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { notifService.masterEnabled },
                set: { newVal in
                    if newVal && notifService.authorizationStatus == .notDetermined {
                        Task { await notifService.requestPermission() }
                    } else if newVal && notifService.authorizationStatus == .denied {
                        // Can't enable — system blocked. Open Settings instead.
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            UIApplication.shared.open(url)
                        }
                    } else {
                        notifService.masterEnabled = newVal
                    }
                }
            )) {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 7)
                            .fill(theme.accent.opacity(0.12))
                            .frame(width: 30, height: 30)
                        Image(systemName: "bell.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(theme.accent)
                    }
                    Text("Enable Reminders")
                        .foregroundStyle(theme.ink)
                }
            }
            .tint(theme.accent)
        } footer: {
            Text("HappenUpon sends local reminders before flights, check-ins, reservations, and more. No account needed.")
                .font(.system(size: 12))
                .foregroundStyle(theme.ink3)
        }
        .listRowBackground(theme.surface)
    }

    // MARK: - Denied banner

    private var deniedBanner: some View {
        Section {
            HStack(spacing: 10) {
                Image(systemName: "bell.slash.fill")
                    .foregroundStyle(.red)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Notifications blocked")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(theme.ink)
                    Text("Allow notifications for HappenUpon in iOS Settings.")
                        .font(.system(size: 12))
                        .foregroundStyle(theme.ink2)
                }
                Spacer()
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(theme.accent)
            }
            .padding(.vertical, 2)
        }
        .listRowBackground(theme.surface)
    }

    // MARK: - Per-type section

    private var typesSection: some View {
        Section {
            ForEach(rows, id: \.typeRaw) { row in
                typeRow(row)
            }
        } header: {
            Text("REMIND ME FOR")
                .font(.system(size: 11, weight: .bold))
                .tracking(1.0)
                .foregroundStyle(theme.ink3)
                .textCase(nil)
        }
        .listRowBackground(theme.surface)
    }

    @ViewBuilder
    private func typeRow(_ row: (typeRaw: String, emoji: String, label: String)) -> some View {
        let isOn    = notifService.typeSettings[row.typeRaw]?.enabled ?? false
        let options = NotificationService.timingOptions(for: row.typeRaw)
        let current = notifService.typeSettings[row.typeRaw]?.minutesBefore ?? options[0].minutes
        let currentLabel = options.first(where: { $0.minutes == current })?.label ?? options[0].label

        HStack(spacing: 12) {
            Text(row.emoji).font(.body)

            Text(row.label)
                .font(.system(size: 15))
                .foregroundStyle(theme.ink)

            Spacer()

            if isOn {
                if options.count > 1 {
                    // Tappable timing chip
                    Menu {
                        ForEach(options, id: \.minutes) { opt in
                            Button {
                                var updated = notifService.typeSettings
                                if var s = updated[row.typeRaw] { s.minutesBefore = opt.minutes; updated[row.typeRaw] = s }
                                notifService.typeSettings = updated
                            } label: {
                                if opt.minutes == current {
                                    Label(opt.label, systemImage: "checkmark")
                                } else {
                                    Text(opt.label)
                                }
                            }
                        }
                    } label: {
                        Text(shortLabel(currentLabel))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(theme.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(theme.accent.opacity(0.10), in: Capsule())
                    }
                } else {
                    Text(shortLabel(options[0].label))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(theme.ink3)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(theme.surfaceAlt, in: Capsule())
                }
            }

            Toggle("", isOn: typeBoolBinding(for: row.typeRaw))
                .labelsHidden()
                .tint(theme.accent)
        }
    }

    /// Shortens "3 hours before" → "3 hrs" etc. for the compact chip.
    private func shortLabel(_ label: String) -> String {
        label
            .replacingOccurrences(of: " before", with: "")
            .replacingOccurrences(of: "hours", with: "hrs")
            .replacingOccurrences(of: "hour", with: "hr")
            .replacingOccurrences(of: "minutes", with: "min")
            .replacingOccurrences(of: "Morning of check-in (9 AM)", with: "9 AM day-of")
    }

    // MARK: - Bindings

    private func typeBoolBinding(for typeRaw: String) -> Binding<Bool> {
        Binding(
            get: { notifService.typeSettings[typeRaw]?.enabled ?? false },
            set: { newVal in
                var updated = notifService.typeSettings
                if var setting = updated[typeRaw] {
                    setting.enabled = newVal
                    updated[typeRaw] = setting
                } else {
                    let defaults = NotificationService.defaultTypeSettings
                    var setting = defaults[typeRaw] ?? NotificationService.TypeSetting(enabled: true, minutesBefore: 60)
                    setting.enabled = newVal
                    updated[typeRaw] = setting
                }
                notifService.typeSettings = updated
            }
        )
    }

    private func timingBinding(for typeRaw: String) -> Binding<Int> {
        Binding(
            get: { notifService.typeSettings[typeRaw]?.minutesBefore ?? 60 },
            set: { newVal in
                var updated = notifService.typeSettings
                if var setting = updated[typeRaw] {
                    setting.minutesBefore = newVal
                    updated[typeRaw] = setting
                }
                notifService.typeSettings = updated
            }
        )
    }
}
