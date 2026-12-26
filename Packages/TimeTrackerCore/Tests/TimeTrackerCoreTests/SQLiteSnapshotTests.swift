import Foundation
import Testing
@testable import TimeTrackerCore

/// Spike 1.2 (E01a): a snapshot of the v1 fixture, WAL included, taken by the SQLite backup API or `VACUUM INTO`,
/// restores on a separate path with 0 UUID, field, tag and link diffs.
@Suite(.tags(.disk))
@MainActor
struct SQLiteSnapshotTests {
    enum Method: String, CaseIterable {
        case backupAPI, vacuumInto

        func snapshot(from source: URL, to target: URL) throws(SnapshotError) {
            switch self {
            case .backupAPI: try SQLiteSnapshot.backup(from: source, to: target)
            case .vacuumInto: try SQLiteSnapshot.vacuumInto(from: source, to: target)
            }
        }
    }

    // E01A-REQ-09..12, INV-17
    @Test(arguments: Method.allCases)
    func snapshotOfTheFixtureRestoresWithZeroDiffs(method: Method) throws {
        let temp = try TempDirectory()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        let target = try temp.subdirectory("snapshot").appendingPathComponent("store.sqlite")

        try method.snapshot(from: source, to: target)

        let written = try FileManager.default.contentsOfDirectory(atPath: target.deletingLastPathComponent().path)
        #expect(written == ["store.sqlite"])
        let report = try SnapshotDrill.run(
            snapshot: target, expected: try V1Fixture.expected(), workDirectory: try temp.subdirectory("restore")
        )
        print("[\(method.rawValue)]\n" + report.lines.joined(separator: "\n"))
        #expect(report.passed, "\(report.lines)")
        #expect(report.missingWALOnly.isEmpty)
    }

    // The source data files stay as they were: a read-only connection never checkpoints the WAL on close.
    // `-shm` is the WAL index that every reader may rebuild; it holds no data, so it is not compared.
    @Test(arguments: Method.allCases)
    func snapshotLeavesTheSourceFilesUntouched(method: Method) throws {
        let temp = try TempDirectory()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        let before = try fileDigest(source.deletingLastPathComponent())

        try method.snapshot(from: source, to: temp.url.appendingPathComponent("snapshot.sqlite"))

        let after = try fileDigest(source.deletingLastPathComponent())
        let changed = Set(before.keys).union(after.keys).filter { before[$0] != after[$0] }.sorted()
        #expect(changed.isEmpty, "changed: \(changed)")
    }

    // Risk check: after a forced checkpoint the WAL is empty and the snapshot still has every record.
    @Test(arguments: Method.allCases)
    func snapshotAfterACheckpointStillHasZeroDiffs(method: Method) throws {
        let temp = try TempDirectory()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        do {
            try SQLiteProbe(path: source).execute("PRAGMA wal_checkpoint(TRUNCATE)")
        }
        let walSize = try FileManager.default.attributesOfItem(atPath: source.path + "-wal")[.size] as? Int
        #expect(walSize == 0)
        let target = temp.url.appendingPathComponent("snapshot.sqlite")

        try method.snapshot(from: source, to: target)

        let report = try SnapshotDrill.run(
            snapshot: target, expected: try V1Fixture.expected(), workDirectory: try temp.subdirectory("restore")
        )
        #expect(report.passed, "\(report.lines)")
    }

    @Test func onlineBackupOfAClosedWALStoreNeedsNoSidecars() throws {
        let temp = try TempDirectory()
        let fixture = try V1Fixture.copyStore(to: try temp.subdirectory("fixture"))
        let closed = try temp.subdirectory("closed").appendingPathComponent("store.sqlite")
        let result = temp.url.appendingPathComponent("snapshot.sqlite")
        try SQLiteSnapshot.backup(from: fixture, to: closed)
        try SQLiteSnapshot.backup(from: closed, to: result)

        #expect(try FileManager.default.contentsOfDirectory(atPath: closed.deletingLastPathComponent().path)
            == ["store.sqlite"])
        let report = try SnapshotDrill.run(
            snapshot: result, expected: try V1Fixture.expected(), workDirectory: try temp.subdirectory("restore")
        )
        #expect(report.passed, "\(report.lines)")
    }

    enum Tamper: String, CaseIterable {
        case editTitle, deleteWALOnlyEntry, renameTag, dropTagLink

        func sql(_ expected: V1Expected) -> String {
            switch self {
            case .editTitle:
                "UPDATE ZTIMEENTRY SET ZTITLE = 'tampered' WHERE ZID = \(blob(victim(expected)))"
            case .deleteWALOnlyEntry:
                "DELETE FROM ZTIMEENTRY WHERE ZID = \(blob(victim(expected)))"
            case .renameTag:
                "UPDATE ZTAG SET ZNAME = 'tampered' WHERE ZID = \(blob(victim(expected)))"
            case .dropTagLink:
                "DELETE FROM Z_2ENTRIES WHERE Z_3ENTRIES = (SELECT Z_PK FROM ZTIMEENTRY WHERE ZID = "
                    + "\(blob(victim(expected)))) AND Z_2TAGS = (SELECT Z_PK FROM ZTAG WHERE ZID = "
                    + "\(blob(linkedTag(expected))))"
            }
        }

        func victim(_ expected: V1Expected) -> UUID {
            switch self {
            case .editTitle: expected.entries.first { $0.title != nil }!.id
            case .deleteWALOnlyEntry: expected.walOnlyEntryIds[0]
            case .renameTag: expected.tags[0].id
            case .dropTagLink: expected.entries.first { !$0.tagIds.isEmpty }!.id
            }
        }

        func linkedTag(_ expected: V1Expected) -> UUID {
            expected.entries.first { $0.id == victim(expected) }!.tagIds[0]
        }

        private func blob(_ id: UUID) -> String {
            "X'\(id.uuidString.replacingOccurrences(of: "-", with: ""))'"
        }
    }

    // E01A-REQ-13: each kind of damage is listed by UUID and fails the drill. The edit goes into a copy of the
    // snapshot; the snapshot file itself is not opened.
    @Test(arguments: Tamper.allCases)
    func drillListsADamagedRecordAndFails(tamper: Tamper) throws {
        let temp = try TempDirectory()
        let expected = try V1Fixture.expected()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        let snapshot = temp.url.appendingPathComponent("snapshot.sqlite")
        try SQLiteSnapshot.vacuumInto(from: source, to: snapshot)
        let tampered = try temp.subdirectory("tampered").appendingPathComponent("store.sqlite")
        try FileManager.default.copyItem(at: snapshot, to: tampered)
        do {
            try SQLiteProbe(path: tampered).execute(tamper.sql(expected))
        }

        let report = try SnapshotDrill.run(
            snapshot: tampered, expected: expected, workDirectory: try temp.subdirectory("restore")
        )

        let victim = tamper.victim(expected)
        #expect(!report.passed)
        #expect(report.lines.last == "drill: FAIL")
        switch tamper {
        case .editTitle:
            #expect(report.fieldDiffs == [victim])
            #expect(report.lines.contains("field differs: \(victim)"))
        case .deleteWALOnlyEntry:
            #expect(report.uuidDiffs == [victim])
            #expect(report.missingWALOnly == [victim])
            #expect(report.lines.contains("wal-only entry missing: \(victim)"))
        case .renameTag:
            #expect(report.tagDiffs == [victim])
            #expect(report.lines.contains("tag differs: \(victim)"))
        case .dropTagLink:
            let link = "\(victim) #\(tamper.linkedTag(expected))"
            #expect(report.tagLinkDiffs == [link])
            #expect(report.countDiffs.contains { $0.hasPrefix("tag_links") })
        }
    }

    @Test func drillListsEveryWALOnlyEntryAsPresent() throws {
        let temp = try TempDirectory()
        let expected = try V1Fixture.expected()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        let snapshot = temp.url.appendingPathComponent("snapshot.sqlite")
        try SQLiteSnapshot.vacuumInto(from: source, to: snapshot)

        let report = try SnapshotDrill.run(
            snapshot: snapshot, expected: expected, workDirectory: try temp.subdirectory("restore")
        )

        #expect(report.walOnlyPresent == expected.walOnlyEntryIds)
        for id in expected.walOnlyEntryIds {
            #expect(report.lines.contains("wal-only entry present: \(id)"))
        }
    }

    @Test func snapshotRefusesToOverwriteAnExistingFile() throws {
        let temp = try TempDirectory()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        let target = temp.url.appendingPathComponent("snapshot.sqlite")
        try Data("keep".utf8).write(to: target)

        #expect(throws: SnapshotError.targetExists) { try SQLiteSnapshot.backup(from: source, to: target) }
        #expect(throws: SnapshotError.targetExists) { try SQLiteSnapshot.vacuumInto(from: source, to: target) }
        #expect(try Data(contentsOf: target) == Data("keep".utf8))
    }

    @Test(arguments: Method.allCases)
    func snapshotOfAMissingSourceFailsAndLeavesNoTarget(method: Method) throws {
        let temp = try TempDirectory()
        let missing = temp.url.appendingPathComponent("absent.sqlite")
        let target = temp.url.appendingPathComponent("snapshot.sqlite")

        #expect(throws: SnapshotError.self) { try method.snapshot(from: missing, to: target) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: temp.url.path).isEmpty)
    }

    // A source that is not a database fails after the target file was created; the partial target is removed.
    @Test(arguments: Method.allCases)
    func failedSnapshotLeavesNoPartialTarget(method: Method) throws {
        let temp = try TempDirectory()
        let garbage = temp.url.appendingPathComponent("garbage.sqlite")
        try Data(repeating: 0x41, count: 8_192).write(to: garbage)
        let folder = try temp.subdirectory("snapshot")
        let target = folder.appendingPathComponent("store.sqlite")

        #expect(throws: SnapshotError.self) { try method.snapshot(from: garbage, to: target) }

        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
    }

    @Test(arguments: Method.allCases)
    func snapshotIntoAMissingFolderFailsAndCanBeRetried(method: Method) throws {
        let temp = try TempDirectory()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        let target = temp.url.appendingPathComponent("absent/snapshot.sqlite")

        #expect(throws: SnapshotError.self) { try method.snapshot(from: source, to: target) }

        _ = try temp.subdirectory("absent")
        try method.snapshot(from: source, to: target)
        #expect(FileManager.default.fileExists(atPath: target.path))
    }

    private func fileDigest(_ directory: URL) throws -> [String: Data] {
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        return try Dictionary(uniqueKeysWithValues: names.filter { !$0.hasSuffix("-shm") }.map {
            ($0, try Data(contentsOf: directory.appendingPathComponent($0)))
        })
    }
}
