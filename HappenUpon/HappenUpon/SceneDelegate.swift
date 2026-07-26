import CloudKit
import SwiftData
import SwiftUI
import UIKit
import UserNotifications

/// UIWindowSceneDelegate — creates the SwiftUI window and handles CloudKit share acceptance.
///
/// Why this exists: SwiftUI's WindowGroup uses UIKit's scene lifecycle internally.
/// On iOS 13+, when scenes are active, CloudKit share callbacks route to
/// UIWindowSceneDelegate.windowScene(_:userDidAcceptCloudKitShareWith:) — NOT to
/// UIApplicationDelegate.application(_:userDidAcceptCloudKitShareWith:).
/// Without this class the share callback was silently dropped every time.
final class SceneDelegate: NSObject, UIWindowSceneDelegate {

    var window: UIWindow?

    override init() {
        super.init()
        print("🏗️ SceneDelegate: init() called")
    }

    // MARK: - Scene connection

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        print("🎬 SceneDelegate: scene(_:willConnectTo:) called")

        guard let windowScene = scene as? UIWindowScene else {
            print("❌ SceneDelegate: failed to cast scene to UIWindowScene")
            return
        }
        print("✅ SceneDelegate: got UIWindowScene")

        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else {
            print("❌ SceneDelegate: failed to get AppDelegate — delegate is \(String(describing: UIApplication.shared.delegate))")
            return
        }
        print("✅ SceneDelegate: got AppDelegate")

        let window = UIWindow(windowScene: windowScene)
        let rootView = RootView()
            .environmentObject(appDelegate)
            .environmentObject(StoreService.shared)
            .environmentObject(NotificationService.shared)
            .modelContainer(appDelegate.sharedModelContainer)

        window.rootViewController = UIHostingController(rootView: rootView)
        self.window = window
        window.makeKeyAndVisible()
        print("✅ SceneDelegate: window created and visible")

        // Handle cold-launch from a CloudKit share link (metadata lives in connectionOptions)
        if let metadata = connectionOptions.cloudKitShareMetadata {
            DispatchQueue.main.async {
                appDelegate.pendingShareMetadata = metadata
            }
        }
    }

    // MARK: - CloudKit share acceptance (scene-level, iOS 13+)

    func windowScene(
        _ windowScene: UIWindowScene,
        userDidAcceptCloudKitShareWith cloudKitShareMetadata: CKShare.Metadata
    ) {
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else { return }
        print("✅ SceneDelegate: windowScene userDidAcceptCloudKitShareWith called")
        DispatchQueue.main.async {
            appDelegate.pendingShareMetadata = cloudKitShareMetadata
        }
    }
}
