//
//  ContentView.swift
//  HappenUpon
//
//  Created by Tony Martinez on 5/12/26.
//

import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false
    @State private var showingWelcome = false

    var body: some View {
        TabView(selection: $selectedTab) {
            TripsView()
                .tabItem { Label("Trips", systemImage: "airplane") }
                .tag(0)

            AtlasView()
                .tabItem { Label("Atlas", systemImage: "globe") }
                .tag(1)

            GalleryView()
                .tabItem { Label("Gallery", systemImage: "photo.stack") }
                .tag(2)

            VaultView()
                .tabItem { Label("Vault", systemImage: "lock.fill") }
                .tag(3)

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gear") }
                .tag(4)
        }
        .sheet(isPresented: $showingWelcome) {
            WelcomeView()
        }
        .onAppear {
            if !hasSeenWelcome {
                // Small delay so the tab bar renders first
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showingWelcome = true
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
