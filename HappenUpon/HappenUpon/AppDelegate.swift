import CloudKit
import Combine
import UIKit
import UserNotifications

/// App delegate — handles CloudKit share invitations and push notifications.
final class AppDelegate: NSObject, UIApplicationDelegate, ObservableObject {

    /// Set when the user accepts a CloudKit share link.
    @Published var pendingShareMetadata: CKShare.Metadata?

    // MARK: - Launch

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        requestNotificationPermission()
        application.registerForRemoteNotifications()
        return true
    }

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
        guard let notification = CKNotification(fromRemoteNotificationDictionary: userInfo),
              notification.notificationType == .query else {
            completionHandler(.noData)
            return
        }
        print("🔔 CloudKit push received — subscriptionID: \(notification.subscriptionID ?? "unknown")")
        NotificationCenter.default.post(name: .cloudKitTripUpdated, object: notification.subscriptionID)
        completionHandler(.newData)
    }

    // MARK: - CloudKit share acceptance

    func application(
        _ application: UIApplication,
        userDidAcceptCloudKitShareWith cloudKitShareMetadata: CKShare.Metadata
    ) {
        DispatchQueue.main.async {
            self.pendingShareMetadata = cloudKitShareMetadata
        }
    }
}

// MARK: - Notification name

extension Notification.Name {
    static let cloudKitTripUpdated = Notification.Name("cloudKitTripUpdated")
}
