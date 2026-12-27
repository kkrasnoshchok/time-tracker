import CryptoKit
import Foundation
import SQLite3
import SwiftData

struct SnapshotManifest: Codable, Equatable {
    let formatVersion: Int
    let schemaVersion: Int
    let appVersion: String
    let createdAt: Date
    let entryCount: Int
    let categoryCount: Int
    let tagCount: Int
    let tagLinkCount: Int
    let runningEntryID: UUID?
    let sha256: String
}

@MainActor
enum StoreSnapshotter {
    static func create(
        from source: URL, in snapshots: URL, appVersion: String, clock: any TimeProvider, installBuild: Int? = nil
    ) throws -> URL {
        let files = FileManager.default
        try files.createDirectory(at: snapshots, withIntermediateDirectories: true)
        let draft = try makeWorkDirectory(in: snapshots)
        defer { try? files.removeItem(at: draft) }
        let store = draft.appendingPathComponent("store.sqlite")
        if installBuild != nil {
            try SQLiteSnapshot.backup(from: source, to: store)
        } else {
            try SQLiteSnapshot.vacuumInto(from: source, to: store)
        }
        let now = clock.now()
        let manifest = try inspect(snapshotStore: store, appVersion: appVersion, createdAt: now).manifest

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(manifest).write(to: draft.appendingPathComponent("manifest.json"), options: .atomic)

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyyMMdd'T'HHmmss'Z'"
        var name = formatter.string(from: now) + "-s\(manifest.schemaVersion)"
        if let installBuild { name += "-v\(appVersion)-build\(installBuild)" }
        var target = snapshots.appendingPathComponent(name, isDirectory: true)
        if files.fileExists(atPath: target.path) {
            target = snapshots.appendingPathComponent(name + "-" + UUID().uuidString, isDirectory: true)
        }
        try files.moveItem(at: draft, to: target)
        return target
    }

    static func verify(_ snapshot: URL) throws -> SnapshotManifest {
        try verifiedRecords(snapshot).manifest
    }

    static func verifiedRecords(
        _ snapshot: URL, stagingCopy: URL? = nil
    ) throws -> (manifest: SnapshotManifest, records: UpgradeRecords) {
        let data = try Data(contentsOf: snapshot.appendingPathComponent("manifest.json"))
        let manifest = try JSONDecoder().decode(SnapshotManifest.self, from: data)
        let store = snapshot.appendingPathComponent("store.sqlite")
        let current = try inspect(
            snapshotStore: store, appVersion: manifest.appVersion, createdAt: manifest.createdAt,
            expectedDigest: manifest.sha256, stagingCopy: stagingCopy
        )
        guard current.manifest == manifest else { throw UpgradeError.snapshotMismatch }
        return current
    }

    private static func inspect(
        snapshotStore source: URL, appVersion: String, createdAt: Date,
        expectedDigest: String? = nil, stagingCopy: URL? = nil
    ) throws -> (manifest: SnapshotManifest, records: UpgradeRecords) {
        let files = FileManager.default
        let work = try makeWorkDirectory(in: files.temporaryDirectory)
        defer { try? files.removeItem(at: work) }
        let copy = work.appendingPathComponent("store.sqlite")
        try files.copyItem(at: source, to: copy)
        let digest = try digest(of: copy)
        if let expectedDigest, expectedDigest != digest { throw UpgradeError.snapshotMismatch }
        try checkIntegrity(copy)
        let schemaVersion: Int
        let schema: Schema
        if try StoreMetadata.compatibility(of: copy, with: SchemaV2.self).matches {
            schemaVersion = 2
            schema = Schema(versionedSchema: SchemaV2.self)
        } else if try StoreMetadata.compatibility(of: copy, with: SchemaV1.self).matches {
            schemaVersion = 1
            schema = Schema(versionedSchema: SchemaV1.self)
        } else {
            throw UpgradeError.unsupportedSchema
        }
        if let stagingCopy { try files.copyItem(at: copy, to: stagingCopy) }

        let container = try ModelContainer(
            for: schema, configurations: ModelConfiguration(url: copy, cloudKitDatabase: .none)
        )
        let context = ModelContext(container)
        let records = try schemaVersion == 1 ? UpgradeRecords.v1(context) : UpgradeRecords.v2(context)
        let tagCount = try schemaVersion == 1 ? context.fetchCount(FetchDescriptor<SchemaV1.Tag>()) : 0
        let tagLinks = try schemaVersion == 1
            ? context.fetch(FetchDescriptor<SchemaV1.TimeEntry>()).reduce(0) { $0 + $1.tagList.count } : 0
        let running = records.entries.filter { $0.end == nil }
        guard running.count <= 1 else { throw UpgradeError.multipleRunningEntries }
        let manifest = SnapshotManifest(
            formatVersion: 1, schemaVersion: schemaVersion, appVersion: appVersion, createdAt: createdAt,
            entryCount: records.entries.count, categoryCount: records.categories.count,
            tagCount: tagCount, tagLinkCount: tagLinks,
            runningEntryID: running.first?.id, sha256: digest
        )
        return (manifest, records)
    }

    static func digest(of store: URL) throws -> String {
        try SHA256.hash(data: Data(contentsOf: store, options: .mappedIfSafe))
            .map { String(format: "%02x", $0) }.joined()
    }

    private static func checkIntegrity(_ store: URL) throws {
        var handle: OpaquePointer?
        // The private inspection copy has no WAL, even when the backup retained a WAL-mode header.
        let uri = store.absoluteString + "?immutable=1"
        let open = sqlite3_open_v2(uri, &handle, SQLITE_OPEN_READONLY | SQLITE_OPEN_URI, nil)
        defer { sqlite3_close(handle) }
        guard open == SQLITE_OK, let handle else { throw UpgradeError.snapshotIntegrity }

        var statement: OpaquePointer?
        let prepared = sqlite3_prepare_v2(handle, "PRAGMA integrity_check", -1, &statement, nil)
        defer { sqlite3_finalize(statement) }
        guard prepared == SQLITE_OK, sqlite3_step(statement) == SQLITE_ROW,
              let value = sqlite3_column_text(statement, 0), String(cString: value) == "ok",
              sqlite3_step(statement) == SQLITE_DONE else {
            throw UpgradeError.snapshotIntegrity
        }
    }

    static func makeWorkDirectory(in parent: URL) throws -> URL {
        let folder = parent.appendingPathComponent(".tt-" + UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        return folder
    }
}
