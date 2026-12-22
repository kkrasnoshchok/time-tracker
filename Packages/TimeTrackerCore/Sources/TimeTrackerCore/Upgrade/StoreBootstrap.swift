import Foundation
import SwiftData

enum UpgradeError: Error, Equatable {
    case upgradeLock
    case invalidJournal
    case stagingLost
    case missingStore
    case missingSnapshot
    case unsupportedSchema
    case snapshotMismatch
    case snapshotIntegrity
    case multipleRunningEntries
    case duplicateActivity
    case stagingMismatch(UpgradeDiff)
}

@MainActor
public enum StoreBootstrap {
    public enum Outcome {
        case ready(TimeStore)
        case freshInstall(TimeStore)
        case recovery(RecoveryReport)
    }

    public static func open(storeURL: URL, appVersion: String, clock: any TimeProvider) -> Outcome {
        let directory = storeURL.deletingLastPathComponent()
        let files = FileManager.default
        do {
            try files.createDirectory(at: directory, withIntermediateDirectories: true)
            let lease = try StoreLease(directory: directory)
            let generation = GenerationSwitch(
                directory: directory, appVersion: appVersion, clock: clock, storeName: storeURL.lastPathComponent
            )
            try generation.resumePending()
            let backups = StoreBackups(storeURL: storeURL, appVersion: appVersion, clock: clock)
            try backups.restorePending(using: generation)

            let exists = files.fileExists(atPath: storeURL.path)
            if exists {
                try generation.upgradeV1()
            } else {
                let previousData = [
                    storeURL.path + "-wal", storeURL.path + "-shm",
                    directory.appendingPathComponent("Snapshots").path,
                    directory.appendingPathComponent("Generations").path
                ]
                guard !previousData.contains(where: { files.fileExists(atPath: $0) }) else {
                    throw UpgradeError.missingStore
                }
            }

            let store = TimeStore(container: try TimeStore.makeContainer(storeURL: storeURL), time: clock)
            store.storeLease = lease
            return exists ? .ready(store) : .freshInstall(store)
        } catch {
            return .recovery(RecoveryReport(storeURL: storeURL, appVersion: appVersion, clock: clock, error: error))
        }
    }

    /// Returns a single-file, verified V2 copy. The caller owns its directory.
    static func stage(snapshot: URL, in parent: URL) throws -> URL {
        let files = FileManager.default
        let work = try StoreSnapshotter.makeWorkDirectory(in: parent)
        do {
            let input = work.appendingPathComponent("migration.sqlite")
            let staged = work.appendingPathComponent("store.sqlite")
            let (_, before) = try StoreSnapshotter.verifiedRecords(snapshot, stagingCopy: input)
            try migrate(input)
            try SQLiteSnapshot.vacuumInto(from: input, to: staged)
            let after = try readV2(staged, in: work)
            let diff = UpgradeVerifier.compare(before, after)
            guard diff.isEmpty else { throw UpgradeError.stagingMismatch(diff) }
            for suffix in ["", "-wal", "-shm"] {
                let file = URL(fileURLWithPath: input.path + suffix)
                if files.fileExists(atPath: file.path) { try files.removeItem(at: file) }
            }
            return staged
        } catch {
            try? files.removeItem(at: work)
            throw error
        }
    }

    private static func migrate(_ store: URL) throws {
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV2.self), migrationPlan: StoreMigrationPlan.self,
            configurations: ModelConfiguration(url: store, cloudKitDatabase: .none)
        )
        try ActivityBackfill.run(in: ModelContext(container))
    }

    private static func readV2(_ store: URL, in work: URL) throws -> UpgradeRecords {
        let files = FileManager.default
        let inspection = try StoreSnapshotter.makeWorkDirectory(in: work)
        defer { try? files.removeItem(at: inspection) }
        let copy = inspection.appendingPathComponent("store.sqlite")
        try files.copyItem(at: store, to: copy)
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV2.self),
            configurations: ModelConfiguration(url: copy, cloudKitDatabase: .none)
        )
        return try UpgradeRecords.v2(ModelContext(container))
    }
}
