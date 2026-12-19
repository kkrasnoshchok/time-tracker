import Foundation
import SwiftData
import Testing
@testable import TimeTrackerCore

/// Spike 1.1 (E01a): the v1 disk fixture written by v1 0.1.1 code opens through the frozen `SchemaV1`.
@Suite(.tags(.disk))
@MainActor
struct V1FixtureTests {
    // E01A-REQ-02
    @Test func fixtureHoldsEveryRequiredKindOfRecord() throws {
        let expected = try V1Fixture.expected()
        let entries = expected.entries

        #expect(entries.filter { $0.end == nil }.map(\.id) == [expected.runningEntryId])
        #expect(entries.contains { $0.categoryId == nil })
        #expect(entries.contains { !$0.tagIds.isEmpty })
        #expect(entries.contains { ($0.notes?.count ?? 0) >= 2_000 })
        let texts = entries.flatMap { [$0.title, $0.notes] }.compactMap { $0 } + expected.categories.map(\.name)
        #expect(texts.contains { text in text.unicodeScalars.contains { !$0.isASCII } })
        #expect(hasOverlap(entries))
        #expect(expected.counts.entries == entries.count)
        #expect(expected.counts.categories == expected.categories.count)
        #expect(expected.counts.tags == expected.tags.count)
        #expect(expected.counts.tagLinks == entries.reduce(0) { $0 + $1.tagIds.count })
        #expect(expected.sourceTag == "v1-0.1.1")
        #expect(expected.sourceCommit.hasPrefix("e57d65d"))
    }

    // E01A-REQ-03
    @Test func walHoldsEntriesMissingFromTheMainFile() throws {
        let temp = try TempDirectory()
        let expected = try V1Fixture.expected()
        #expect(!expected.walOnlyEntryIds.isEmpty)

        let fullStore = try V1Fixture.copyStore(to: try temp.subdirectory("full"))
        let walSize = try FileManager.default.attributesOfItem(atPath: fullStore.path + "-wal")[.size] as? Int
        #expect((walSize ?? 0) > 0)
        let withWAL = Set(try SQLiteProbe(path: fullStore).uuids("SELECT ZID FROM ZTIMEENTRY"))

        let mainOnly = try V1Fixture.copyStore(to: try temp.subdirectory("main-only"), files: ["store.sqlite"])
        let withoutWAL = Set(try SQLiteProbe(path: mainOnly).uuids("SELECT ZID FROM ZTIMEENTRY"))

        let all = Set(expected.entries.map(\.id))
        #expect(withWAL == all)
        #expect(withoutWAL == all.subtracting(expected.walOnlyEntryIds))
    }

    // E01A-REQ-05: OQ-4 verdict. Two fresh copies must give the same answer.
    @Test func storeMetadataMatchesTheSchemaV1Checksum() throws {
        var verdicts: [Bool] = []
        for run in 1...2 {
            let temp = try TempDirectory()
            let store = try V1Fixture.copyStore(to: temp.url)
            let check = try StoreMetadata.compatibility(of: store, with: SchemaV1.self)
            print("OQ-4 run \(run): \(check.matches ? "match" : "mismatch")")
            print("  store hashes: \(check.storeHashes.sorted { $0.key < $1.key })")
            print("  model hashes: \(check.modelHashes.sorted { $0.key < $1.key })")
            verdicts.append(check.matches)
        }
        #expect(verdicts == [true, true])
    }

    // E01A-REQ-07: version detection by store metadata, proven negative on a store of another shape.
    @Test func versionDetectionTellsV1FromAnotherSchema() throws {
        let temp = try TempDirectory()
        let v1Store = try V1Fixture.copyStore(to: try temp.subdirectory("v1"))
        #expect(try StoreMetadata.compatibility(of: v1Store, with: SchemaV1.self).matches)

        let otherURL = try temp.subdirectory("other").appendingPathComponent("store.sqlite")
        do {
            let container = try ModelContainer(
                for: Schema([ProbeModel.self]), configurations: ModelConfiguration(url: otherURL)
            )
            container.mainContext.insert(ProbeModel())
            try container.mainContext.save()
        }
        #expect(try !StoreMetadata.compatibility(of: otherURL, with: SchemaV1.self).matches)
    }

    // INV-7, INV-4: every carried field and every tag link read back through SchemaV1 equals expected.json.
    @Test func opensThroughSchemaV1WithEveryFieldAndTag() throws {
        let temp = try TempDirectory()
        let store = try V1Fixture.copyStore(to: temp.url)
        let expected = try V1Fixture.expected()
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV1.self), configurations: ModelConfiguration(url: store)
        )
        let context = container.mainContext

        let categories = try context.fetch(FetchDescriptor<SchemaV1.EntryCategory>())
            .map { V1Expected.Category(id: $0.id, name: $0.name, colorHex: $0.colorHex, sortOrder: $0.sortOrder) }
        #expect(categories.sorted(by: uuidOrder) == expected.categories.sorted(by: uuidOrder))

        let tags = try context.fetch(FetchDescriptor<SchemaV1.Tag>())
            .map { V1Expected.TagRecord(id: $0.id, name: $0.name) }
        #expect(tags.sorted(by: uuidOrder) == expected.tags.sorted(by: uuidOrder))

        let entries = try context.fetch(FetchDescriptor<SchemaV1.TimeEntry>()).map { entry in
            V1Expected.Entry(
                id: entry.id,
                start: exact(entry.start),
                end: entry.end.map(exact),
                categoryId: entry.category?.id,
                title: entry.title,
                notes: entry.notes,
                tagIds: entry.tagList.map(\.id).sorted { $0.uuidString < $1.uuidString }
            )
        }
        let wanted = expected.entries.map { entry in
            V1Expected.Entry(
                id: entry.id, start: fixtureDate(entry.start).map(exact) ?? "bad",
                end: entry.end.map { fixtureDate($0).map(exact) ?? "bad" }, categoryId: entry.categoryId,
                title: entry.title, notes: entry.notes,
                tagIds: entry.tagIds.sorted { $0.uuidString < $1.uuidString }
            )
        }
        let diffs = Set(entries.map { $0 as V1Expected.Entry }.map(EntryKey.init))
            .symmetricDifference(Set(wanted.map(EntryKey.init)))
        #expect(diffs.isEmpty, "differing entries: \(diffs.map(\.id))")
        #expect(entries.count == expected.counts.entries)
    }

    // OQ-4 as E02 meets it: a migration plan whose first schema is SchemaV1 accepts the unversioned v1 store.
    @Test func opensThroughAMigrationPlanStartingAtSchemaV1() throws {
        let temp = try TempDirectory()
        let store = try V1Fixture.copyStore(to: temp.url)
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV1.self),
            migrationPlan: V1OnlyPlan.self,
            configurations: ModelConfiguration(url: store)
        )

        let entries = try container.mainContext.fetch(FetchDescriptor<SchemaV1.TimeEntry>())
        #expect(Set(entries.map(\.id)) == Set(try V1Fixture.expected().entries.map(\.id)))
    }

    @Test func metadataOfAMissingFileIsUnreadable() throws {
        let temp = try TempDirectory()
        let missing = temp.url.appendingPathComponent("absent.sqlite")

        #expect {
            try StoreMetadata.compatibility(of: missing, with: SchemaV1.self)
        } throws: { error in
            if case .unreadable = error as? StoreMetadataError { true } else { false }
        }
    }

    /// Bit-exact time, so a sub-second drift is a diff (INV-7).
    private func exact(_ date: Date) -> String {
        String(date.timeIntervalSinceReferenceDate.bitPattern)
    }

    private func uuidOrder<T>(_ lhs: T, _ rhs: T) -> Bool where T: Identifiable, T.ID == UUID {
        lhs.id.uuidString < rhs.id.uuidString
    }

    private func hasOverlap(_ entries: [V1Expected.Entry]) -> Bool {
        let closed = entries.compactMap { entry -> (Date, Date)? in
            guard let start = fixtureDate(entry.start), let end = entry.end.flatMap(fixtureDate) else { return nil }
            return (start, end)
        }
        for (index, first) in closed.enumerated() {
            for second in closed[(index + 1)...] where first.0 < second.1 && second.0 < first.1 {
                return true
            }
        }
        return false
    }
}

extension V1Expected.Category: Identifiable {}
extension V1Expected.TagRecord: Identifiable {}

/// Hashable view of an entry, so a mismatch names the differing UUIDs.
private struct EntryKey: Hashable {
    let id: UUID
    let fields: [String?]

    init(_ entry: V1Expected.Entry) {
        id = entry.id
        fields = [entry.start, entry.end, entry.categoryId?.uuidString, entry.title, entry.notes]
            + entry.tagIds.map(\.uuidString)
    }
}

enum V1OnlyPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

/// A model of another shape, to prove the metadata check says "not v1".
@Model
final class ProbeModel {
    var name: String = ""

    init() {}
}
