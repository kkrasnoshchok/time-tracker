import Foundation
import Testing
@testable import TimeTrackerCore

@Suite(.tags(.disk))
@MainActor
struct StoreBootstrapTests {
    private struct FixtureClock: TimeProvider {
        func now() -> Date { Date(timeIntervalSince1970: 1_797_451_200) }
    }

    @Test func manualV2RestoreKeepsTheCurrentStoreAndRestoresThePreviewedSnapshot() throws {
        let temp = try TempDirectory()
        let live = temp.url.appendingPathComponent("store.sqlite")
        let backups = StoreBackups(storeURL: live, appVersion: "test", clock: FixtureClock())
        let external = try temp.subdirectory("manual")

        func schedule() throws -> UUID {
            guard case .freshInstall(let store) = StoreBootstrap.open(
                storeURL: live, appVersion: "test", clock: FixtureClock()
            ) else { throw UpgradeError.missingStore }
            let work = try store.addCategory(name: "Work", colorHex: "#111111")
            let entry = try store.startTimer(category: work, title: "Snapshot")
            let snapshot = try backups.create(in: external)
            let preview = try backups.preview(snapshot)
            #expect(preview.entryCount == 1)
            #expect(preview.hasRunningEntry)
            #expect(preview.createdAt == FixtureClock().now())
            _ = try store.addCategory(name: "Added later", colorHex: "#222222")
            try backups.scheduleRestore(preview)
            #expect(store.categories().count == 2)
            return entry.id
        }

        let entryID = try schedule()
        guard case .ready(let restored) = StoreBootstrap.open(
            storeURL: live, appVersion: "test", clock: FixtureClock()
        ) else { Issue.record("Expected to reopen the restored V2 store"); return }
        #expect(restored.categories().map(\.name) == ["Work"])
        #expect(restored.entries(from: .distantPast, to: .distantFuture).map(\.id) == [entryID])
        let internalSnapshots = temp.url.appendingPathComponent("Snapshots")
        let copies = try FileManager.default.contentsOfDirectory(at: internalSnapshots, includingPropertiesForKeys: nil)
        let copy = try #require(copies.first)
        let manifest = try StoreSnapshotter.verify(copy)
        #expect(manifest.schemaVersion == 2)
        #expect(manifest.categoryCount == 2)
    }

    @Test func opensTheV1FixtureAndExportsTheV1CSVWithoutItsTagColumn() throws {
        let temp = try TempDirectory()
        let live = try V1Fixture.copyStore(to: temp.url)
        let now = try Date("2026-12-16T20:00:00Z", strategy: .iso8601)
        let result = StoreBootstrap.open(storeURL: live, appVersion: "test", clock: FixtureClock())
        guard case .ready(let store) = result else {
            Issue.record("Expected an upgraded store")
            return
        }
        let rows = store.entries(from: .distantPast, to: .distantFuture).map { ExportRow(entry: $0, now: now) }
        let fixtures = try V1Fixture.directory().deletingLastPathComponent()
        let golden = fixtures.appendingPathComponent("v1-export-without-tags.csv")
        #expect(Data(CSVExporter.csv(rows).utf8) == (try Data(contentsOf: golden)))
    }

    @Test func backupPreventsFreshInstallAndEnablesCSVAndRestore() throws {
        let temp = try TempDirectory()
        let live = try V1Fixture.copyStore(to: temp.url)
        let snapshots = temp.url.appendingPathComponent("Snapshots")
        let snapshot = try StoreSnapshotter.create(from: live, in: snapshots, appVersion: "test", clock: FixtureClock())
        let manifestBefore = try Data(contentsOf: snapshot.appendingPathComponent("manifest.json"))
        for file in V1Fixture.storeFiles {
            try FileManager.default.removeItem(at: temp.url.appendingPathComponent(file))
        }
        let result = StoreBootstrap.open(storeURL: live, appVersion: "test", clock: FixtureClock())
        guard case .recovery(let recovery) = result else {
            Issue.record("A missing store with a snapshot must enter recovery")
            return
        }
        #expect(!FileManager.default.fileExists(atPath: live.path))
        let csv = try recovery.exportCSV()
        #expect(csv.hasPrefix("start,end,duration_seconds,category,title,notes\r\n"))
        try recovery.restoreLatestSnapshot()
        #expect(try StoreMetadata.compatibility(of: live, with: SchemaV1.self).matches)
        #expect(try Data(contentsOf: snapshot.appendingPathComponent("manifest.json")) == manifestBefore)
    }

    @Test func corruptStoreIsPreservedAndAnEmptyDirectoryIsFresh() throws {
        let temp = try TempDirectory()
        let live = temp.url.appendingPathComponent("store.sqlite")
        let bytes = Data("invalid store".utf8)
        try bytes.write(to: live)
        let result = StoreBootstrap.open(storeURL: live, appVersion: "test", clock: FixtureClock())
        guard case .recovery = result else { Issue.record("Expected recovery"); return }
        #expect(try Data(contentsOf: live) == bytes)

        let empty = try temp.subdirectory("fresh").appendingPathComponent("store.sqlite")
        do {
            let fresh = StoreBootstrap.open(storeURL: empty, appVersion: "test", clock: FixtureClock())
            guard case .freshInstall(let store) = fresh else { Issue.record("Expected fresh install"); return }
            withExtendedLifetime(store) {
                guard case .recovery = StoreBootstrap.open(storeURL: empty, appVersion: "test", clock: FixtureClock())
                else { Issue.record("Expected a second writer to be refused"); return }
            }
        }
        guard case .ready = StoreBootstrap.open(storeURL: empty, appVersion: "test", clock: FixtureClock()) else {
            Issue.record("Expected the existing empty store to stay empty")
            return
        }
    }
}
