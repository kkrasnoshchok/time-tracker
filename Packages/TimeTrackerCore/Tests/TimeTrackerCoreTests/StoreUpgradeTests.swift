import CoreData
import Foundation
import SwiftData
import Testing
@testable import TimeTrackerCore

@Suite(.tags(.disk))
@MainActor
struct StoreUpgradeTests {
    @Test func frozenV1CanWriteAndReopenRecordsAndTagLinks() throws {
        let temp = try TempDirectory()
        let url = temp.url.appendingPathComponent("store.sqlite")
        let schema = Schema(versionedSchema: SchemaV1.self)
        let id = UUID()
        let timestamp = Date(timeIntervalSinceReferenceDate: 750.125)
        do {
            let writer = try ModelContainer(for: schema, configurations: ModelConfiguration(url: url))
            let category = SchemaV1.EntryCategory(name: "Écriture", colorHex: "#123456", sortOrder: 7)
            let tag = SchemaV1.Tag(name: "черновик")
            let entry = SchemaV1.TimeEntry(
                id: id, start: timestamp, category: category, title: "Draft", notes: "First line\nSecond line"
            )
            entry.tags = [tag]
            writer.mainContext.insert(entry)
            try writer.mainContext.save()
        }
        let reader = try ModelContainer(for: schema, configurations: ModelConfiguration(url: url))
        let entry = try #require(reader.mainContext.fetch(FetchDescriptor<SchemaV1.TimeEntry>()).first)
        #expect(entry.id == id)
        #expect(entry.start == timestamp)
        #expect(entry.end == nil)
        #expect(entry.title == "Draft")
        #expect(entry.notes == "First line\nSecond line")
        #expect(entry.category?.name == "Écriture")
        #expect(entry.category?.colorHex == "#123456")
        #expect(entry.category?.sortOrder == 7)
        #expect(entry.category?.entries?.map(\.id) == [id])
        #expect(entry.tagList.map(\.name) == ["черновик"])
        #expect(entry.tagList.first?.entries?.map(\.id) == [id])
    }

    @Test func upgradePreservesFixtureAndKeepsTagsInTheSnapshot() throws {
        let temp = try TempDirectory()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        let before = try Data(contentsOf: source)
        let wal = URL(fileURLWithPath: source.path + "-wal")
        let walBefore = try Data(contentsOf: wal)
        let expected = try V1Fixture.expected()
        let snapshot = try StoreSnapshotter.create(
            from: source, in: try temp.subdirectory("Snapshots"), appVersion: "test", clock: TestClock()
        )
        let staged = try StoreBootstrap.stage(snapshot: snapshot, in: try temp.subdirectory("work"))
        #expect(try Data(contentsOf: source) == before)
        #expect(try Data(contentsOf: wal) == walBefore)
        let manifest = try StoreSnapshotter.verify(snapshot)
        #expect(manifest.tagCount == expected.counts.tags)
        #expect(manifest.tagLinkCount == expected.counts.tagLinks)
        #expect(manifest.runningEntryID == expected.runningEntryId)
        let drill = try SnapshotDrill.run(
            snapshot: snapshot.appendingPathComponent("store.sqlite"),
            expected: expected,
            workDirectory: try temp.subdirectory("drill")
        )
        #expect(drill.passed, "\(drill.lines)")
        let stage = try ModelContainer(
            for: Schema(versionedSchema: SchemaV2.self), configurations: ModelConfiguration(url: staged)
        )
        let entries = try stage.mainContext.fetch(FetchDescriptor<SchemaV2.TimeEntry>())
        let categories = try stage.mainContext.fetch(FetchDescriptor<SchemaV2.EntryCategory>())
        #expect(categories.allSatisfy { $0.symbolName == "circle.fill" && !$0.isArchived })
        #expect(Set(entries.map(\.id)) == Set(expected.entries.map(\.id)))
        #expect(entries.filter { $0.end == nil }.map(\.id) == [expected.runningEntryId])
        #expect(entries.filter { $0.title == nil }.allSatisfy { $0.activity == nil })
        for entry in entries {
            let original = try #require(expected.entries.first { $0.id == entry.id })
            #expect(entry.start == fixtureDate(original.start))
            #expect(entry.end == original.end.flatMap(fixtureDate))
            #expect(entry.title == original.title)
            #expect(entry.notes == original.notes)
            #expect(entry.category?.id == original.categoryId)
        }
    }

    @Test func stagingVerifierReportsTheUUIDOfAnEditedRecord() throws {
        let temp = try TempDirectory()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        let snapshot = try StoreSnapshotter.create(
            from: source, in: try temp.subdirectory("Snapshots"), appVersion: "test", clock: TestClock()
        )
        let before = try StoreSnapshotter.verifiedRecords(snapshot).records
        let store = try StoreBootstrap.stage(snapshot: snapshot, in: try temp.subdirectory("work"))
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV2.self), configurations: ModelConfiguration(url: store)
        )
        let context = ModelContext(container)
        let entry = try #require(context.fetch(FetchDescriptor<SchemaV2.TimeEntry>()).first { $0.category != nil })
        entry.title = "Edited"
        entry.category = nil
        try context.save()
        let diff = try UpgradeVerifier.compare(before, UpgradeRecords.v2(context))
        #expect(diff.fieldDiffs == [entry.id])
        #expect(diff.linkDiffs == [entry.id])
        #expect(diff.uuidDiffs.isEmpty)
        #expect(diff.countDiffs == 0)
    }

    @Test func theV2ModelHasOptionalLinksAndNoTagsOrUniqueConstraints() throws {
        let model = try #require(NSManagedObjectModel.makeManagedObjectModel(for: SchemaV2.models))
        #expect(Set(model.entitiesByName.keys) == ["TimeEntry", "EntryCategory", "Activity"])
        let entry = try #require(model.entitiesByName["TimeEntry"])
        #expect(entry.relationshipsByName["activity"]?.isOptional == true)
        #expect(entry.relationshipsByName["tags"] == nil)
        #expect(entry.indexes.isEmpty)
        for entity in model.entities {
            #expect(entity.uniquenessConstraints.isEmpty)
            let optionalLinks = entity.relationshipsByName.values.allSatisfy { $0.isOptional }
            #expect(optionalLinks)
            #expect(entity.attributesByName.values.allSatisfy { $0.isOptional || $0.defaultValue != nil })
        }
    }

    @Test func tamperedManifestStopsBeforeStaging() throws {
        let temp = try TempDirectory()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        let snapshot = try StoreSnapshotter.create(
            from: source, in: try temp.subdirectory("Snapshots"), appVersion: "test", clock: TestClock()
        )
        let manifestURL = snapshot.appendingPathComponent("manifest.json")
        let data = try Data(contentsOf: manifestURL)
        var manifest = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])
        manifest["tagLinkCount"] = 0
        try JSONSerialization.data(withJSONObject: manifest).write(to: manifestURL)
        let work = try temp.subdirectory("work")
        #expect(throws: UpgradeError.snapshotMismatch) { try StoreBootstrap.stage(snapshot: snapshot, in: work) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: work.path).isEmpty)
    }

    @Test func tamperedSnapshotStopsBeforeStaging() throws {
        let temp = try TempDirectory()
        let source = try V1Fixture.copyStore(to: try temp.subdirectory("source"))
        let snapshot = try StoreSnapshotter.create(
            from: source, in: try temp.subdirectory("Snapshots"), appVersion: "test", clock: TestClock()
        )
        let store = snapshot.appendingPathComponent("store.sqlite")
        try Data("corrupt".utf8).write(to: store)
        let work = try temp.subdirectory("work")
        #expect(throws: UpgradeError.self) { try StoreBootstrap.stage(snapshot: snapshot, in: work) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: work.path).isEmpty)
    }

    @Test func aSecondBackfillKeepsTheFirstSpellingAndActivityIDs() throws {
        let schema = Schema(versionedSchema: SchemaV2.self)
        let container = try ModelContainer(for: schema, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let context = container.mainContext
        let date = Date(timeIntervalSinceReferenceDate: 1)
        let category = SchemaV2.EntryCategory(name: "Personal", colorHex: "#ABCDEF", sortOrder: 0)
        let first = SchemaV2.TimeEntry(start: date, category: category, title: "  Café\tNotes ")
        let second = SchemaV2.TimeEntry(start: date.addingTimeInterval(1), category: category, title: "CAFÉ NOTES")
        let uncategorized = SchemaV2.TimeEntry(start: date, title: "café notes")
        let blank = SchemaV2.TimeEntry(start: date, title: " \n ")
        for entry in [second, first, uncategorized, blank] { context.insert(entry) }
        try ActivityBackfill.run(in: context)
        let id = try #require(first.activity?.id)
        try ActivityBackfill.run(in: context)
        #expect(first.activity?.name == "Café Notes")
        #expect(second.activity?.id == id)
        #expect(second.title == "CAFÉ NOTES")
        #expect(uncategorized.activity?.category == nil)
        #expect(uncategorized.activity?.id != id)
        #expect(blank.activity == nil)
        #expect(try context.fetchCount(FetchDescriptor<SchemaV2.Activity>()) == 2)
    }
}

private struct TestClock: TimeProvider {
    func now() -> Date { Date(timeIntervalSince1970: 1_767_225_600) }
}
