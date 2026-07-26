import Combine
import Foundation
import UserNotifications

@MainActor
final class NotificationService: ObservableObject {
    static let shared = NotificationService()

    // MARK: - Settings model

    struct TypeSetting: Codable {
        var enabled: Bool
        var minutesBefore: Int  // 0 = "morning of" sentinel (hotel)
    }

    // MARK: - Published state

    @Published var masterEnabled: Bool {
        didSet { UserDefaults.standard.set(masterEnabled, forKey: Keys.master) }
    }

    @Published var typeSettings: [String: TypeSetting] {
        didSet {
            if let data = try? JSONEncoder().encode(typeSettings) {
                UserDefaults.standard.set(data, forKey: Keys.types)
            }
        }
    }

    @Published var mutedItemIDs: Set<String> {
        didSet {
            UserDefaults.standard.set(Array(mutedItemIDs), forKey: Keys.muted)
        }
    }

    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined

    // MARK: - Init

    private init() {
        masterEnabled = UserDefaults.standard.bool(forKey: Keys.master)

        if let data = UserDefaults.standard.data(forKey: Keys.types),
           let decoded = try? JSONDecoder().decode([String: TypeSetting].self, from: data) {
            typeSettings = decoded
        } else {
            typeSettings = Self.defaultTypeSettings
        }

        let arr = UserDefaults.standard.stringArray(forKey: Keys.muted) ?? []
        mutedItemIDs = Set(arr)
    }

    // MARK: - Constants

    private enum Keys {
        static let master = "notif_master"
        static let types  = "notif_types"
        static let muted  = "notif_muted"
    }

    static let notifiableTypes: Set<String> = [
        "flight", "hotel", "car", "restaurant", "activity", "transport", "cruise"
    ]

    static let defaultTypeSettings: [String: TypeSetting] = [
        "flight":     TypeSetting(enabled: true, minutesBefore: 180),
        "hotel":      TypeSetting(enabled: true, minutesBefore: 0),
        "car":        TypeSetting(enabled: true, minutesBefore: 120),
        "restaurant": TypeSetting(enabled: true, minutesBefore: 60),
        "activity":   TypeSetting(enabled: true, minutesBefore: 60),
        "transport":  TypeSetting(enabled: true, minutesBefore: 60),
        "cruise":     TypeSetting(enabled: true, minutesBefore: 180),
    ]

    // MARK: - Timing options per type

    static func timingOptions(for typeRaw: String) -> [(label: String, minutes: Int)] {
        switch typeRaw {
        case "flight", "cruise":
            return [
                ("30 minutes before", 30),
                ("1 hour before", 60),
                ("2 hours before", 120),
                ("3 hours before", 180),
                ("6 hours before", 360),
                ("12 hours before", 720),
                ("24 hours before", 1440),
            ]
        case "hotel":
            return [("Morning of check-in (9 AM)", 0)]
        case "restaurant", "activity", "transport":
            return [
                ("15 minutes before", 15),
                ("30 minutes before", 30),
                ("1 hour before", 60),
                ("2 hours before", 120),
            ]
        case "car":
            return [
                ("30 minutes before", 30),
                ("1 hour before", 60),
                ("2 hours before", 120),
                ("3 hours before", 180),
            ]
        default:
            return [("1 hour before", 60)]
        }
    }

    // MARK: - Permission

    func requestPermission() async {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            await refreshStatus()
            if !granted { masterEnabled = false }
        } catch {
            await refreshStatus()
        }
    }

    func refreshStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    // MARK: - Per-item mute

    func isMuted(_ item: ItineraryItem) -> Bool {
        mutedItemIDs.contains(item.id.uuidString)
    }

    func setMuted(_ item: ItineraryItem, muted: Bool) {
        var updated = mutedItemIDs
        if muted { updated.insert(item.id.uuidString) }
        else      { updated.remove(item.id.uuidString) }
        mutedItemIDs = updated
    }

    // MARK: - Schedule / cancel

    func schedule(for item: ItineraryItem) {
        cancel(for: item)

        guard masterEnabled,
              Self.notifiableTypes.contains(item.typeRaw),
              let setting = typeSettings[item.typeRaw],
              setting.enabled,
              !isMuted(item),
              let day = item.day
        else { return }

        let fireDate: Date
        if item.typeRaw == "hotel" {
            guard let morning = Calendar.current.date(
                bySettingHour: 9, minute: 0, second: 0, of: day.date)
            else { return }
            fireDate = morning
        } else {
            let base: Date
            if let t = item.time {
                base = t
            } else {
                guard let morning = Calendar.current.date(
                    bySettingHour: 9, minute: 0, second: 0, of: day.date)
                else { return }
                base = morning
            }
            fireDate = base.addingTimeInterval(TimeInterval(-setting.minutesBefore * 60))
        }

        guard fireDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = notifTitle(for: item)
        content.body  = notifBody(for: item, minutes: setting.minutesBefore)
        content.sound = .default

        let comps = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(
            identifier: notifID(for: item), content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func cancel(for item: ItineraryItem) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [notifID(for: item)])
    }

    // MARK: - Private helpers

    private func notifID(for item: ItineraryItem) -> String {
        "happenupon-\(item.id.uuidString)"
    }

    private func notifTitle(for item: ItineraryItem) -> String {
        switch item.typeRaw {
        case "flight":     return "✈️ Flight reminder"
        case "hotel":      return "🏨 Check-in today"
        case "car":        return "🚗 Car pickup reminder"
        case "restaurant": return "🍽️ Reservation reminder"
        case "activity":   return "🎭 Activity reminder"
        case "transport":  return "🚌 Transport reminder"
        case "cruise":     return "🚢 Embarkation reminder"
        default:           return item.title.isEmpty ? item.type.label : item.title
        }
    }

    private func notifBody(for item: ItineraryItem, minutes: Int) -> String {
        let name = item.title.isEmpty ? item.type.label : item.title
        if item.typeRaw == "hotel" { return "\(name) — check-in is today." }
        return "\(name) \(timeLabel(minutes))."
    }

    private func timeLabel(_ minutes: Int) -> String {
        if minutes == 0  { return "is today" }
        if minutes < 60  { return "in \(minutes) minutes" }
        let h = minutes / 60
        return h == 1 ? "in 1 hour" : "in \(h) hours"
    }
}
