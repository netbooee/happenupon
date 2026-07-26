import CloudKit
import UIKit

// MARK: - Presenter

/// Presents the system share sheet with CloudKit collaboration support (iOS 16+ API).
enum CloudSharingPresenter {

    /// Creates / refreshes the CKShare for `trip` then presents UIActivityViewController.
    /// `trip.cloudKitRecordName` and `trip.isSharedByMe` are updated before the sheet appears.
    static func present(trip: Trip, onComplete: @escaping () -> Void) {
        let provider = NSItemProvider()

        provider.registerCKShare(
            container: CloudKitSharingService.shared.container,
            allowedSharingOptions: CKAllowedSharingOptions(allowedParticipantPermissionOptions: [.readOnly, .readWrite],
                                                            allowedParticipantAccessOptions: [.anyoneWithLink])
        ) {
            // Called lazily when the user taps a sharing destination
            let share = try await CloudKitSharingService.shared.shareTrip(trip)
            print("✅ CKShare ready — rootRecordName: \(trip.cloudKitRecordName ?? "nil")")
            await MainActor.run {
                // cloudKitRecordName is set to the ROOT record ID inside shareTrip —
                // do NOT overwrite it with share.recordID.recordName (that's the share record).
                trip.isSharedByMe = true
            }
            return share
        }

        let activityVC = UIActivityViewController(
            activityItems: [provider],
            applicationActivities: nil
        )
        activityVC.completionWithItemsHandler = { _, completed, _, _ in
            if completed {
                // Share succeeded — upload the hero image now that the record exists.
                // This runs after the share sheet closes so it never blocks the closure.
                Task { await CloudKitSharingService.shared.syncToCloud(trip) }
            }
            onComplete()
        }

        // iPad: anchor to the key window centre so it doesn't crash
        if let popover = activityVC.popoverPresentationController {
            let window = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first(where: \.isKeyWindow)
            popover.sourceView = window
            popover.sourceRect = CGRect(
                x: (window?.bounds.midX ?? 200),
                y: (window?.bounds.midY ?? 400),
                width: 0, height: 0
            )
            popover.permittedArrowDirections = []
        }

        topViewController()?.present(activityVC, animated: true)
    }

    private static func topViewController() -> UIViewController? {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let root  = scene.windows.first(where: \.isKeyWindow)?.rootViewController
        else { return nil }
        var top = root
        while let presented = top.presentedViewController { top = presented }
        return top
    }
}
