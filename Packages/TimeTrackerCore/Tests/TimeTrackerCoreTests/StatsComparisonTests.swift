import Foundation
import Testing
@testable import TimeTrackerCore

@MainActor
struct StatsComparisonTests {
    private let warsaw = ReportCalendar(timeZone: TimeZone(identifier: "Europe/Warsaw")!)

    @Test func breakdownUsesCalendarDaysAndTheSameCategoryTotalsAsJournal() async throws {
        let now = instant("2026-03-30T09:00:00Z")
        let store = try TimeStore.inMemory(time: TestTimeProvider(now))
        let work = try store.addCategory(name: "Work", colorHex: "#111111")
        let rest = try store.addCategory(name: "Rest", colorHex: "#222222")
        try store.addEntry(
            span: TimeSpan(start: instant("2026-03-28T22:00:00Z"), end: instant("2026-03-29T00:00:00Z")),
            category: work, title: nil, notes: nil
        )
        try store.addEntry(
            span: TimeSpan(start: instant("2026-03-29T00:00:00Z"), end: instant("2026-03-29T00:30:00Z")),
            category: rest, title: nil, notes: nil
        )
        let comparison = try await #require(store.reader.stats(
            for: .week, containing: now, calendar: warsaw, now: now, revision: store.revision
        ))
        let period = comparison.previous
        let days = period.dailyTotals(calendar: warsaw)
        #expect(days.count == 7)
        #expect(days.map(\.total) == [0, 0, 0, 0, 0, 3600, 5400])
        let last = try #require(days.last)
        #expect(last.range.upperBound.timeIntervalSince(last.range.lowerBound) == 82_800)
        #expect(period.categoryTotals.map(\.total) == [7200, 1800])
        let workFilter = EntryFilter(category: work.id, from: period.range.lowerBound, to: period.range.upperBound)
        let journal = try await store.reader.journal(
            filter: workFilter, calendar: warsaw, now: now, revision: store.revision
        )
        #expect(journal.values.reduce(0) { $0 + $1.total } == period.categoryTotals.first?.total)
    }

    @Test func currentWeekComparesAgainstTheFullPreviousWeekAcrossDST() async throws {
        let now = instant("2026-03-29T23:00:00Z")
        let store = try TimeStore.inMemory(time: TestTimeProvider(now))
        let category = try store.addCategory(name: "Work", colorHex: "#111111")
        let boundary = instant("2026-03-29T22:00:00Z")
        let timer = try store.startTimer(
            category: category, title: nil, startedAt: instant("2026-03-29T20:00:00Z")
        )

        let comparison = try await #require(store.reader.stats(
            for: .week, containing: now, calendar: warsaw, now: now, revision: store.revision
        ))

        #expect(comparison.revision == store.revision)
        #expect(comparison.selected.range == boundary..<instant("2026-04-05T22:00:00Z"))
        #expect(comparison.previous.range == instant("2026-03-22T23:00:00Z")..<boundary)
        #expect(comparison.isInProgress)
        #expect(comparison.selected.total == 3_600)
        #expect(comparison.previous.total == 7_200)
        #expect(comparison.difference == -3_600)
        #expect(comparison.relativeChange == -0.5)
        let contributions = (comparison.previous.days + comparison.selected.days).flatMap(\.contributions)
        #expect(contributions.map(\.entry.id) == [timer.id, timer.id])
        #expect(contributions.last?.interval == boundary..<now)
    }

    @Test func currentMonthWithZeroBaseKeepsAbsoluteDifferenceAndStopsAtNow() async throws {
        let now = instant("2026-02-01T10:00:00Z")
        let clock = TestTimeProvider(instant("2026-02-01T12:00:00Z"))
        let store = try TimeStore.inMemory(time: clock)
        let category = try store.addCategory(name: "Work", colorHex: "#111111")
        try store.addEntry(
            span: TimeSpan(start: instant("2026-02-01T09:00:00Z"), end: clock.current),
            category: category, title: nil, notes: nil
        )

        let comparison = try await #require(store.reader.stats(
            for: .month, containing: now, calendar: warsaw, now: now, revision: store.revision
        ))

        #expect(comparison.selected.range == instant("2026-01-31T23:00:00Z")..<instant("2026-02-28T23:00:00Z"))
        #expect(comparison.previous.range == instant("2025-12-31T23:00:00Z")..<instant("2026-01-31T23:00:00Z"))
        #expect(comparison.previous.total == 0)
        #expect(comparison.difference == 3_600)
        #expect(comparison.relativeChange == nil)
    }

    @Test func finishedDayUsesWholeRangeAndKeepsOverlappingTime() async throws {
        let start = instant("2026-03-28T23:00:00Z")
        let end = instant("2026-03-29T22:00:00Z")
        let store = try TimeStore.inMemory(time: TestTimeProvider(end))
        let category = try store.addCategory(name: "Work", colorHex: "#111111")
        try store.addEntry(span: TimeSpan(start: start, end: end), category: category, title: nil, notes: nil)
        try store.addEntry(
            span: TimeSpan(start: instant("2026-03-29T21:00:00Z"), end: end),
            category: category, title: nil, notes: nil, allowOverlap: true
        )

        let comparison = try await #require(store.reader.stats(
            for: .day, containing: start, calendar: warsaw, now: end, revision: store.revision
        ))

        #expect(!comparison.isInProgress)
        #expect(comparison.selected.range == start..<end)
        #expect(comparison.previous.range == instant("2026-03-27T23:00:00Z")..<start)
        #expect(comparison.selected.total == 24 * 3_600)
        #expect(comparison.selected.days.first?.coverage == [start..<end])
    }

    private func instant(_ timestamp: String) -> Date {
        ISO8601DateFormatter().date(from: timestamp)!
    }
}
