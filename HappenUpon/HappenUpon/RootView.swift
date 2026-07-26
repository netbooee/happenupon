import SwiftUI

/// Top-level SwiftUI view created by SceneDelegate via UIHostingController.
/// Owns the two pieces of app-scoped SwiftUI state that require property wrappers:
///   • vaultStore (@State — needs SwiftUI lifetime management)
///   • themeRaw   (@AppStorage — UserDefaults-backed, reactive)
///
/// All other environment values (AppDelegate, StoreService, ModelContainer)
/// are injected by SceneDelegate before this view is instantiated.
struct RootView: View {
    @State private var vaultStore = VaultStore()
    @AppStorage("appTheme") private var themeRaw: String = AppTheme.dusk.rawValue

    private var theme: AppTheme { AppTheme(rawValue: themeRaw) ?? .dusk }

    var body: some View {
        ContentView()
            .environment(vaultStore)
            .environment(\.theme, theme)
    }
}
