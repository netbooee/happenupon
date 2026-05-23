//
//  HappenUponApp.swift
//  HappenUpon
//
//  Created by Tony Martinez on 5/12/26.
//

import SwiftUI
import SwiftData

@main
struct HappenUponApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false,
            cloudKitDatabase: .none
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

    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @State private var vaultStore = VaultStore()
    @StateObject private var store = StoreService.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(vaultStore)
                .environmentObject(store)
                .environmentObject(appDelegate)
        }
        .modelContainer(sharedModelContainer)
    }
}
