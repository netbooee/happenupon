import SwiftData

// MARK: - Schema V1 (current)

enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version = .init(1, 0, 0)
    static var models: [any PersistentModel.Type] = [
        Trip.self,
        TripDay.self,
        ItineraryItem.self,
        PackingList.self,
    ]
}

// MARK: - Migration Plan

/// Add future schema versions here. For each new version:
///   1. Define a new `enum SchemaV2: VersionedSchema { ... }` with updated model snapshots
///   2. Append `SchemaV2.self` to `schemas`
///   3. Add a `.lightweight(fromVersion:toVersion:)` or `.custom(...)` stage to `stages`
enum HappenUponMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] = [
        SchemaV1.self,
    ]

    /// No migrations needed yet — V1 is the baseline.
    static var stages: [MigrationStage] = []
}
