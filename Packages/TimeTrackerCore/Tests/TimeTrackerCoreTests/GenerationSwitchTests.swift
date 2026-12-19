import Foundation
import SwiftData
import Testing
@testable import TimeTrackerCore

@Suite(.tags(.disk))
@MainActor
struct GenerationSwitchTests {
    enum Stop: CaseIterable {
        case snapshotted, staged, verified, activating, mainMoved, walMoved, shmMoved, installed, active

        var event: GenerationSwitch.Event {
            switch self {
            case .snapshotted: .snapshotted
            case .staged: .staged
            case .verified: .verified
            case .activating: .activating
            case .mainMoved: .movedOriginal("store.sqlite")
            case .walMoved: .movedOriginal("store.sqlite-wal")
            case .shmMoved: .movedOriginal("store.sqlite-shm")
            case .installed: .installed
            case .active: .active
            }
        }
    }

    private struct Interrupted: Error {}
    private struct Clock: TimeProvider {
        func now() -> Date { Date(timeIntervalSince1970: 1_767_225_600) }
    }

    @Test(arguments: Stop.allCases)
    func restartPreservesEveryEntryAndArchivesTheOriginalFiles(stop: Stop) throws {
        let temp = try TempDirectory()
        let live = try V1Fixture.copyStore(to: temp.url)
        let before = try Data(contentsOf: live)
        let walBefore = try Data(contentsOf: URL(fileURLWithPath: live.path + "-wal"))
        let upgrade = GenerationSwitch(directory: temp.url, appVersion: "test", clock: Clock())
        #expect(throws: Interrupted.self) {
            try upgrade.upgradeV1 { event in if event == stop.event { throw Interrupted() } }
        }

        let restarted = GenerationSwitch(directory: temp.url, appVersion: "test", clock: Clock())
        try restarted.upgradeV1()
        try restarted.upgradeV1()

        let generations = temp.url.appendingPathComponent("Generations")
        let archived = try #require(FileManager.default.contentsOfDirectory(
            at: generations, includingPropertiesForKeys: nil
        ).first)
        #expect(try Data(contentsOf: archived.appendingPathComponent("store.sqlite")) == before)
        #expect(try Data(contentsOf: archived.appendingPathComponent("store.sqlite-wal")) == walBefore)
        #expect(FileManager.default.fileExists(atPath: archived.appendingPathComponent("store.sqlite-shm").path))
        #expect(!FileManager.default.fileExists(atPath: live.path + "-wal"))
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV2.self), configurations: ModelConfiguration(url: live)
        )
        let entries = try ModelContext(container).fetch(FetchDescriptor<SchemaV2.TimeEntry>())
        let expected = try V1Fixture.expected()
        #expect(Set(entries.map(\.id)) == Set(expected.entries.map(\.id)))
        #expect(entries.filter { $0.end == nil }.map(\.id) == [expected.runningEntryId])
        #expect(!FileManager.default.fileExists(atPath: temp.url.appendingPathComponent("upgrade-state.json").path))
    }

    @Test func lostStageAfterMovingTheMainFileRollsBackThePreviousGeneration() throws {
        let temp = try TempDirectory()
        let live = try V1Fixture.copyStore(to: temp.url)
        let before = try Data(contentsOf: live)
        let walBefore = try Data(contentsOf: URL(fileURLWithPath: live.path + "-wal"))
        let upgrade = GenerationSwitch(directory: temp.url, appVersion: "test", clock: Clock())
        #expect(throws: Interrupted.self) {
            try upgrade.upgradeV1 { event in
                if event == .movedOriginal("store.sqlite") { throw Interrupted() }
            }
        }

        let contents = try FileManager.default.contentsOfDirectory(at: temp.url, includingPropertiesForKeys: nil)
        let attempt = try #require(contents.first { $0.lastPathComponent.hasPrefix(".upgrade-") })
        try FileManager.default.removeItem(at: attempt.appendingPathComponent("store.sqlite"))

        #expect(throws: UpgradeError.stagingLost) { try upgrade.upgradeV1() }
        #expect(try Data(contentsOf: live) == before)
        #expect(try Data(contentsOf: URL(fileURLWithPath: live.path + "-wal")) == walBefore)
        try upgrade.upgradeV1()
        #expect(try StoreMetadata.compatibility(of: live, with: SchemaV2.self).matches)
    }
}
