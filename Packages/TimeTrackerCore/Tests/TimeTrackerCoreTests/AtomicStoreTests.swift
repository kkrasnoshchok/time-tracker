import Foundation
import SwiftData
import Testing
@testable import TimeTrackerCore

@MainActor
struct AtomicStoreTests {
    @Test func switchUsesOneRevisionAndRetryWithTheSameIDDoesNotWrite() throws {
        let clock = TestTimeProvider(at(10))
        let store = try TimeStore.inMemory(time: clock)
        let category = try store.addCategory(name: "Work", colorHex: "#111111")
        let first = try store.startTimer(id: UUID(), category: category, title: "First")
        clock.current = at(11)
        let nextID = UUID()
        let revision = store.revision
        let next = try store.startTimer(id: nextID, category: category, title: "Second")
        #expect(first.end == next.start)
        #expect(store.revision == revision + 1)
        clock.current = at(12)
        let retry = try store.startTimer(id: nextID, category: category, title: "Ignored")
        #expect(retry === next)
        #expect(next.end == nil && next.title == "Second")
        #expect(store.revision == revision + 1)
        #expect(store.entries(from: at(9), to: at(13)).count == 2)
    }

    @Test func failedSwitchRollsBackTheRunningEntryAndInsertsNothing() throws {
        let temp = try TempDirectory()
        let url = temp.url.appendingPathComponent("store.sqlite")
        let clock = TestTimeProvider(at(10))
        do {
            let store = TimeStore(container: try TimeStore.makeContainer(storeURL: url), time: clock)
            let category = try store.addCategory(name: "Work", colorHex: "#111111")
            try store.startTimer(category: category, title: "Existing")
        }

        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV2.self),
            configurations: ModelConfiguration(url: url, allowsSave: false, cloudKitDatabase: .none)
        )
        let readOnly = TimeStore(container: container, time: clock)
        let category = try #require(readOnly.categories().first)
        let running = try #require(readOnly.runningEntry())
        clock.current = at(11)
        #expect(throws: StoreError.self) {
            try readOnly.startTimer(id: UUID(), category: category, title: "New")
        }
        #expect(readOnly.revision == 0)
        #expect(!readOnly.context.hasChanges)
        #expect(running.end == nil)
        #expect(readOnly.entries(from: at(9), to: at(12)).map(\.title) == ["Existing"])
    }

    @Test func activityRenamePreservesEntryTitleAndMoveDropsAnIncompatibleLink() throws {
        let clock = TestTimeProvider(at(12))
        let store = try TimeStore.inMemory(time: clock)
        let work = try store.addCategory(name: "Deep  Work", colorHex: "#111111")
        let study = try store.addCategory(name: "Study", colorHex: "#222222")
        #expect(throws: StoreError.duplicateName) {
            try store.addCategory(name: "deep work", colorHex: "#222222")
        }
        let activity = try store.addActivity(name: "Plan  week", category: work)
        #expect(throws: StoreError.duplicateName) {
            try store.addActivity(name: "PLAN WEEK", category: work)
        }
        let timer = try store.startTimer(id: UUID(), activity: activity, startedAt: at(10))
        try store.stopTimer()
        try store.renameActivity(activity, to: "Reviewed")
        #expect(timer.title == "Plan week")
        #expect(timer.category?.id == work.id && timer.activity?.id == activity.id)
        try store.update(timer, span: TimeSpan(start: at(10), end: at(11)), category: study, title: timer.title,
                         notes: nil)
        #expect(timer.category?.id == study.id)
        #expect(timer.activity == nil)
    }

    @Test func startingWithANewCategoryWritesOnceAndRetainsNoCategoryOnValidationError() throws {
        let store = try TimeStore.inMemory(time: TestTimeProvider(at(12)))
        #expect(throws: StoreError.startInFuture) {
            try store.startTimer(
                id: UUID(), newCategoryName: "Study", colorHex: "#222222", title: "Math", startedAt: at(13)
            )
        }
        #expect(store.categories().isEmpty)
        #expect(store.revision == 0)
        let entry = try store.startTimer(id: UUID(), newCategoryName: "Study", colorHex: "#222222", title: "Math")
        #expect(store.revision == 1)
        #expect(entry.category?.name == "Study")
        #expect(entry.activity?.name == "Math")
        #expect(entry.activity?.category?.id == entry.category?.id)
    }
}
