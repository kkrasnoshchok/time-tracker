import Foundation
import SwiftData
@testable import TimeTrackerCore

/// Spike 1.2 drill: opens a temporary copy of a snapshot through `SchemaV1` (entries, categories) and raw SQLite
/// (tags, entry–tag links) and diffs it against `expected.json` (E01A-REQ-10..13). Reference code for E02's
/// `UpgradeVerifier`.
struct DrillReport {
    var counts = V1Expected.Counts(entries: 0, categories: 0, tags: 0, tagLinks: 0)
    var countDiffs: [String] = []
    var uuidDiffs: [UUID] = []
    var fieldDiffs: [UUID] = []
    var tagDiffs: [UUID] = []
    var tagLinkDiffs: [String] = []
    var walOnlyPresent: [UUID] = []
    var missingWALOnly: [UUID] = []

    var passed: Bool {
        countDiffs.isEmpty && uuidDiffs.isEmpty && fieldDiffs.isEmpty && tagDiffs.isEmpty && tagLinkDiffs.isEmpty
            && missingWALOnly.isEmpty
    }

    var lines: [String] {
        var lines = [
            "entries=\(counts.entries) categories=\(counts.categories) tags=\(counts.tags) "
                + "tag_links=\(counts.tagLinks)",
            "count_diffs=\(countDiffs.count) uuid_diffs=\(uuidDiffs.count) field_diffs=\(fieldDiffs.count) "
                + "tag_diffs=\(tagDiffs.count) tag_link_diffs=\(tagLinkDiffs.count) "
                + "wal_only_missing=\(missingWALOnly.count)"
        ]
        lines += walOnlyPresent.map { "wal-only entry present: \($0)" }
        lines += countDiffs.map { "count differs: \($0)" }
        lines += uuidDiffs.map { "uuid differs: \($0)" }
        lines += fieldDiffs.map { "field differs: \($0)" }
        lines += tagDiffs.map { "tag differs: \($0)" }
        lines += tagLinkDiffs.map { "tag link differs: \($0)" }
        lines += missingWALOnly.map { "wal-only entry missing: \($0)" }
        lines.append(passed ? "drill: PASS" : "drill: FAIL")
        return lines
    }
}

@MainActor
enum SnapshotDrill {
    /// Copies `snapshot` into `workDirectory` and checks the copy; the snapshot file itself is never opened.
    static func run(snapshot: URL, expected: V1Expected, workDirectory: URL) throws -> DrillReport {
        let copy = workDirectory.appendingPathComponent("store.sqlite")
        try FileManager.default.copyItem(at: snapshot, to: copy)
        var report = DrillReport()

        let probe = try SQLiteProbe(path: copy)
        let tagRows = try probe.uuidRows("SELECT ZID, ZNAME FROM ZTAG")
        let links = try probe.uuidRows("""
            SELECT e.ZID, t.ZID FROM Z_2ENTRIES j
            JOIN ZTIMEENTRY e ON e.Z_PK = j.Z_3ENTRIES JOIN ZTAG t ON t.Z_PK = j.Z_2TAGS
            """).map { "\($0.0?.uuidString ?? "?") #\($0.1)" }

        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV1.self), configurations: ModelConfiguration(url: copy)
        )
        let categories = try container.mainContext.fetch(FetchDescriptor<SchemaV1.EntryCategory>())
        let entries = try container.mainContext.fetch(FetchDescriptor<SchemaV1.TimeEntry>())
        report.counts = .init(
            entries: entries.count, categories: categories.count, tags: tagRows.count, tagLinks: links.count
        )

        let actualRecords = records(categories: categories, entries: entries)
        let expectedRecords = records(expected)
        report.uuidDiffs = sorted(Set(actualRecords.keys).symmetricDifference(expectedRecords.keys))
        report.fieldDiffs = sorted(Set(actualRecords.keys).intersection(expectedRecords.keys).filter {
            actualRecords[$0] != expectedRecords[$0]
        })
        var tagNames: [UUID: String] = [:]
        for (id, name) in tagRows { if let id { tagNames[id] = name } }
        let expectedTagNames = Dictionary(expected.tags.map { ($0.id, $0.name) }) { first, _ in first }
        report.tagDiffs = sorted(Set(tagNames.keys).union(expectedTagNames.keys).filter {
            tagNames[$0] != expectedTagNames[$0]
        })
        let expectedLinks = expected.entries.flatMap { entry in entry.tagIds.map { "\(entry.id) #\($0)" } }
        report.tagLinkDiffs = Set(links).symmetricDifference(expectedLinks).sorted()
        report.walOnlyPresent = expected.walOnlyEntryIds.filter { actualRecords[$0] != nil }
        report.missingWALOnly = expected.walOnlyEntryIds.filter { actualRecords[$0] == nil }

        let wanted = expected.counts
        for (name, actual, target) in [
            ("entries", report.counts.entries, wanted.entries),
            ("categories", report.counts.categories, wanted.categories),
            ("tags", report.counts.tags, wanted.tags),
            ("tag_links", report.counts.tagLinks, wanted.tagLinks)
        ] where actual != target {
            report.countDiffs.append("\(name) \(actual) != \(target)")
        }
        return report
    }

    /// Carried fields per UUID. Times are compared as exact `Date` values, not as formatted text (INV-7).
    private static func records(
        categories: [SchemaV1.EntryCategory], entries: [SchemaV1.TimeEntry]
    ) -> [UUID: [String?]] {
        var records: [UUID: [String?]] = [:]
        for category in categories {
            records[category.id] = [category.name, category.colorHex, String(category.sortOrder)]
        }
        for entry in entries {
            records[entry.id] = [
                exact(entry.start), entry.end.map(exact), entry.category?.id.uuidString, entry.title, entry.notes
            ]
        }
        return records
    }

    private static func records(_ expected: V1Expected) -> [UUID: [String?]] {
        var records: [UUID: [String?]] = [:]
        for category in expected.categories {
            records[category.id] = [category.name, category.colorHex, String(category.sortOrder)]
        }
        for entry in expected.entries {
            records[entry.id] = [
                fixtureDate(entry.start).map(exact), entry.end.flatMap(fixtureDate).map(exact),
                entry.categoryId?.uuidString, entry.title, entry.notes
            ]
        }
        return records
    }

    private static func exact(_ date: Date) -> String {
        String(date.timeIntervalSinceReferenceDate.bitPattern)
    }

    private static func sorted(_ ids: some Collection<UUID>) -> [UUID] {
        ids.sorted { $0.uuidString < $1.uuidString }
    }
}
