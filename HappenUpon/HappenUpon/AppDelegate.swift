import CloudKit
import Combine
import SwiftData
import UIKit
import UserNotifications

/// App delegate — app-level lifecycle, scene configuration, CloudKit, and push notifications.
final class AppDelegate: NSObject, UIApplicationDelegate, ObservableObject {

    /// Set when the user accepts a CloudKit share link (forwarded from SceneDelegate).
    @Published var pendingShareMetadata: CKShare.Metadata?

    /// Shared SwiftData model container — owned here so SceneDelegate can inject it.
    lazy var sharedModelContainer: ModelContainer = {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .private("iCloud.com.martinez.HappenUpon")
        )
        do {
            return try ModelContainer(
                for: schema,
                migrationPlan: HappenUponMigrationPlan.self,
                configurations: [modelConfiguration]
            )
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }()

    // MARK: - Launch

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        if let manifest = Bundle.main.object(forInfoDictionaryKey: "UIApplicationSceneManifest") {
            print("✅ Scene manifest found in bundle: \(manifest)")
        } else {
            print("❌ Scene manifest NOT found — Info.plist edits are being ignored!")
        }
        requestNotificationPermission()
        application.registerForRemoteNotifications()
        return true
    }

    // MARK: - Scene configuration

    /// Returns a SceneDelegate so iOS calls windowScene(_:userDidAcceptCloudKitShareWith:)
    /// on the scene delegate rather than silently dropping the CloudKit share callback.
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        print("🏗️ AppDelegate: configurationForConnecting called")
        let config = UISceneConfiguration(
            name: "Default Configuration",
            sessionRole: connectingSceneSession.role
        )
        config.delegateClass = SceneDelegate.self
        return config
    }

    func application(
        _ application: UIApplication,
        didDiscardSceneSessions sceneSessions: Set<UISceneSession>
    ) {}

    // MARK: - Notification permission

    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error { print("🔔 Notification permission error: \(error)") }
            else { print("🔔 Notification permission granted: \(granted)") }
        }
    }

    // MARK: - Remote notification registration

    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        print("🔔 Registered for remote notifications")
    }

    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        print("🔔 Failed to register for remote notifications: \(error)")
    }

    // MARK: - Incoming push (CloudKit subscription)

    func application(_ application: UIApplication,
                     didReceiveRemoteNotification userInfo: [AnyHashable: Any],
                     fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        guard let notification = CKNotification(fromRemoteNotificationDictionary: userInfo) else {
            completionHandler(.noData)
            return
        }

        // IMPORTANT: Only handle notifications from our own CKShare subscriptions.
        // SwiftData also uses CloudKit push notifications (with .recordZone type) for
        // its own device-to-device sync. If we intercept those, SwiftData never gets
        // background time to process them and personal trip sync breaks.
        // Our subscriptions always have IDs starting with "happonupon-zone-".
        guard let subscriptionID = notification.subscriptionID,
              subscriptionID.hasPrefix("happonupon-zone-") else {
            // Not our subscription — return immediately so SwiftData can process it.
            completionHandler(.noData)
            return
        }

        print("🔔 CloudKit push received for sharing subscription: \(subscriptionID)")

        // Wake any open TripDetailView that's listening
        NotificationCenter.default.post(name: .cloudKitTripUpdated, object: nil)

        // Background fetch: refresh all received shared trips so updates land even
        // when the recipient isn't on the TripDetailView screen.
        Task { @MainActor in
            let context = ModelContext(self.sharedModelContainer)
            let descriptor = FetchDescriptor<Trip>()
            if let trips = try? context.fetch(descriptor) {
                let sharedTrips = trips.filter { !$0.isSharedByMe && $0.cloudKitRecordName != nil }
                for trip in sharedTrips {
                    await CloudKitSharingService.shared.refreshSharedTrip(trip, into: context)
                }
            }
            completionHandler(.newData)
        }
    }

    // MARK: - CloudKit share acceptance (non-scene fallback — kept for safety)

    func application(
        _ application: UIApplication,
        userDidAcceptCloudKitShareWith cloudKitShareMetadata: CKShare.Metadata
    ) {
        // In scene-based apps iOS calls windowScene(_:userDidAcceptCloudKitShareWith:) on
        // SceneDelegate instead. This is a safety fallback for edge cases.
        DispatchQueue.main.async {
            self.pendingShareMetadata = cloudKitShareMetadata
        }
    }
}

// MARK: - Notification name

extension Notification.Name {
    static let cloudKitTripUpdated = Notification.Name("cloudKitTripUpdated")
}
