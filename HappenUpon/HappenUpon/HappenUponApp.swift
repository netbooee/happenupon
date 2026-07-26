// HappenUponApp.swift
//
// Entry point has moved to UIKit lifecycle:
//   • AppDelegate  — app-level lifecycle, ModelContainer, scene configuration
//   • SceneDelegate — window creation, CloudKit share callback
//   • RootView     — top-level SwiftUI view with VaultStore + theme state
//
// The @main attribute and WindowGroup that previously lived here are no longer
// needed because SceneDelegate creates the UIWindow and injects all environments.
