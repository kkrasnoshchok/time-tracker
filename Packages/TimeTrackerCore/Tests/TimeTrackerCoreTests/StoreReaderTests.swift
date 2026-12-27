import Foundation
import SwiftData
import Testing
@testable import TimeTrackerCore

@MainActor
struct StoreReaderTests {
    @Test func periodReturnsHalfOpenOverlapValuesAndUsesTheCurrentRevision() async throws {
        let clock = TestTimeProvider(at(12))
        let store = try TimeStore.inMemory(time: clock)
        let category = try store.addCategory(name: "Work", colorHex: "#111111")
        try store.addEntry(span: TimeSpan(start: at(8), end: at(9)), category: category, title: "Before", notes: nil)
        let row = try store.addEntry(
            span: TimeSpan(start: at(9), end: at(10, 30)), category: category, title: "Inside", notes: "Note"
        )
        let running = try store.startTimer(category: category, title: "Now", startedAt: at(11))
        let reader = store.reader
        let isBackground = try await reader.read { _ in !Thread.isMainThread }
        #expect(isBackground)
        let first = try await reader.period(from: at(9), to: at(12), now: at(12), revision: store.revision)
        #expect(first.revision == store.revision)
        #expect(first.values.map(\.id) == [row.id, running.id])
        #expect(first.values.map(\.durationSeconds) == [5_400, 3_600])
        #expect(first.values[0].category?.name == "Work")
        #expect(first.values[0].notes == "Note")
        clock.current = at(12, 30)
        try store.stopTimer()
        let next = try await reader.period(from: at(9), to: at(13), now: at(13), revision: store.revision)
        #expect(next.revision > first.revision)
        #expect(next.values.last?.end == at(12, 30))
        #expect(first.values.last?.end == nil)
    }

    @Test func journalLoadsOnlyTheRequestedPeriodAfterConstruction() async throws {
        let clock = TestTimeProvider(at(12))
        let store = try TimeStore.inMemory(time: clock)
        let category = try store.addCategory(name: "Work", colorHex: "#111111")
        try store.addEntry(span: TimeSpan(start: at(8), end: at(9)), category: category, title: "First", notes: nil)
        let matching = try store.addEntry(
            span: TimeSpan(start: at(10), end: at(11)), category: category, title: "Second", notes: "Match"
        )
        let journal = JournalViewModel(store: store, calendar: ReportCalendar(timeZone: Calendar.utc.timeZone))
        #expect(journal.groups.isEmpty)
        journal.filter = EntryFilter(text: "match", from: at(10), to: at(12))
        await journal.readEntries()
        #expect(journal.groups.flatMap(\.entries).map(\.id) == [matching.id])
        #expect(journal.editableEntry(id: matching.id) === matching)
    }

    @Test func migratedRecentNamesMatchTheV1FixtureOrder() async throws {
        let temp = try TempDirectory()
        let storeURL = try V1Fixture.copyStore(to: temp.url)
        let clock = TestTimeProvider(at(12))
        guard case .ready(let store) = StoreBootstrap.open(storeURL: storeURL, appVersion: "test", clock: clock)
        else { Issue.record("Expected an upgraded fixture"); return }

        let expected = try V1Fixture.expected()
        let groups = Dictionary(grouping: expected.entries.compactMap { row in
            row.title.map { (title: $0, start: row.start) }
        }, by: \.title)
        let v1Recents = groups.sorted {
            if $0.value.count != $1.value.count { return $0.value.count > $1.value.count }
            return $0.value.map(\.start).max() ?? "" > $1.value.map(\.start).max() ?? ""
        }.map(\.key)

        let reader = store.reader
        let result = try await reader.recents(limit: 50, revision: store.revision)
        #expect(result.values.map(\.name) == v1Recents)
    }

    @Test func journalShowsOnlyInternalGapsAndRemovesOneAfterLoggingIt() async throws {
        let store = try TimeStore.inMemory(time: TestTimeProvider(at(12)))
        let category = try store.addCategory(name: "Work", colorHex: "#111111")
        try store.addEntry(span: TimeSpan(start: at(8), end: at(10)), category: category, title: "First", notes: nil)
        try store.addEntry(
            span: TimeSpan(start: at(8, 30), end: at(9)), category: category,
            title: "Nested", notes: nil, allowOverlap: true
        )
        try store.addEntry(
            span: TimeSpan(start: at(10, 20), end: at(11)), category: category, title: "Second", notes: nil
        )
        let journal = JournalViewModel(store: store, calendar: ReportCalendar(timeZone: .gmt))
        await journal.readEntries()
        let day = try #require(journal.groups.first)
        #expect(day.gaps == [at(10)..<at(10, 20)])

        let gap = try #require(day.gaps.first)
        try journal.save(EntryDraft(start: gap.lowerBound, end: gap.upperBound, categoryID: category.id), to: nil)
        await journal.readEntries()
        #expect(journal.groups.first?.gaps == [])
        #expect(journal.groups.first?.total == day.total + 1_200)
    }

    /// Search and the category filter hide gaps (R07); a day or period range keeps them (J1 day strip).
    @Test func journalHidesGapsForSearchAndCategoryButNotForADateRange() async throws {
        let store = try TimeStore.inMemory(time: TestTimeProvider(at(12)))
        let category = try store.addCategory(name: "Work", colorHex: "#111111")
        try store.addEntry(span: TimeSpan(start: at(8), end: at(9)), category: category, title: "Work 1", notes: nil)
        try store.addEntry(span: TimeSpan(start: at(10), end: at(11)), category: category, title: "Work 2", notes: nil)
        let journal = JournalViewModel(store: store, calendar: ReportCalendar(timeZone: .gmt))

        for filter in [EntryFilter(category: category.id), EntryFilter(text: "Work")] {
            journal.filter = filter
            await journal.readEntries()
            #expect(journal.groups.first?.entries.count == 2)
            #expect(journal.groups.first?.gaps == [])
        }
        for filter in [EntryFilter(from: at(7)), EntryFilter(to: at(12))] {
            journal.filter = filter
            await journal.readEntries()
            #expect(journal.groups.first?.gaps == [at(9)..<at(10)])
        }

        journal.filter = EntryFilter(text: " \n")
        await journal.readEntries()
        #expect(journal.groups.first?.gaps == [at(9)..<at(10)])
    }
}
