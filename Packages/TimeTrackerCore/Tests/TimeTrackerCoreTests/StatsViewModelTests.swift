import Foundation
import Testing
@testable import TimeTrackerCore

@MainActor
struct StatsViewModelTests {
    private let calendar = ReportCalendar(timeZone: TimeZone(identifier: "Europe/Warsaw")!)

    @Test func currentWeekRefreshesAcrossMidnightAndComparesWithTheFullPreviousWeek() async throws {
        let clock = TestTimeProvider(instant("2026-03-29T21:59:00Z"))
        let store = try TimeStore.inMemory(time: clock)
        let model = StatsViewModel(store: store, calendar: calendar)
        let earlier = instant("2026-03-29T20:00:00Z")
        let category = try store.addCategory(name: "Work", colorHex: "#111111")
        try store.startTimer(category: category, title: nil, startedAt: earlier)

        let before = try #require(model.request(now: clock.current, isTiming: true))
        await model.load(before)
        #expect(model.comparison?.selected.total == 7_140)
        #expect(model.progress(now: clock.current)?.day == 7)

        clock.current = instant("2026-03-29T23:00:00Z")
        let after = try #require(model.request(now: clock.current, isTiming: true))
        await model.load(after)
        #expect(before != after)
        #expect(model.comparison?.selected.range.lowerBound == instant("2026-03-29T22:00:00Z"))
        #expect(model.comparison?.selected.total == 3_600)
        #expect(model.comparison?.previous.total == 7_200)
        #expect(model.progress(now: clock.current)?.day == 1)
        #expect(model.progress(now: clock.current)?.length == 7)
    }

    @Test func previousMonthStaysSelectedAcrossMidnightAndNextReturnsToCurrent() async throws {
        let clock = TestTimeProvider(instant("2026-03-31T21:59:00Z"))
        let store = try TimeStore.inMemory(time: clock)
        let model = StatsViewModel(store: store, calendar: calendar)
        model.period = .month
        model.previous(now: clock.current)

        let february = try #require(model.request(now: clock.current, isTiming: true))
        await model.load(february)
        #expect(model.comparison?.selected.range == instant("2026-01-31T23:00:00Z")..<instant("2026-02-28T23:00:00Z"))
        #expect(model.comparison?.relativeChange == nil)
        #expect(model.progress(now: clock.current) == nil)

        clock.current = instant("2026-03-31T22:00:00Z")
        #expect(model.request(now: clock.current, isTiming: true) == february)
        model.next(now: clock.current)
        #expect(model.request(now: clock.current, isTiming: true)?.range.lowerBound == instant("2026-02-28T23:00:00Z"))
        model.next(now: clock.current)
        #expect(model.request(now: clock.current, isTiming: true)?.range.lowerBound == instant("2026-03-31T22:00:00Z"))
        #expect(!model.canAdvance(now: clock.current))
    }

    @Test func changingReportZoneUpdatesTodayInJournalStatsAndCSV() async throws {
        let midnight = at(0)
        let now = midnight.addingTimeInterval(-15 * 60)
        let store = try TimeStore.inMemory(time: TestTimeProvider(now))
        let viewModel = JournalViewModel(store: store, calendar: ReportCalendar(timeZone: .gmt))
        let work = try store.addCategory(name: "Work", colorHex: "#111111")
        let start = midnight.addingTimeInterval(-90 * 60)
        let crossing = try store.addEntry(
            span: TimeSpan(start: start, end: now), category: work, title: "Crossing", notes: nil
        )
        try store.addEntry(
            span: TimeSpan(start: midnight.addingTimeInterval(-120 * 60), end: start),
            category: work, title: "Earlier", notes: nil
        )
        let stats = StatsViewModel(store: store, calendar: viewModel.calendar)
        stats.period = .day

        viewModel.updatePeriod(daysBefore: 0, calendar: viewModel.calendar)
        await viewModel.readEntries()
        let utcRequest = try #require(stats.request(now: now, isTiming: false))
        await stats.load(utcRequest)
        #expect(viewModel.exportRows().map(\.title) == ["Earlier", "Crossing"])
        #expect(viewModel.groups.first?.total == 6300)
        #expect(stats.comparison?.selected.total == 6300)

        let warsaw = ReportCalendar(timeZone: TimeZone(identifier: "Europe/Warsaw")!)
        viewModel.updatePeriod(daysBefore: 0, calendar: warsaw)
        stats.setCalendar(warsaw)
        await stats.load(utcRequest)
        #expect(stats.comparison == nil)
        let warsawRequest = try #require(stats.request(now: now, isTiming: false))
        await stats.load(warsawRequest)
        await viewModel.readEntries()

        #expect(warsawRequest != utcRequest)
        #expect(stats.comparison?.selected.total == 2700)
        #expect(viewModel.groups.first?.total == stats.comparison?.selected.total)
        #expect(viewModel.groups.first?.entries.map(\.id) == [crossing.id])
        #expect(viewModel.exportRows().map(\.start) == [start])
        #expect(viewModel.editableEntry(id: crossing.id)?.start == start)
    }

    @Test func changingReportZoneKeepsTheSelectedHistoricalDay() throws {
        let now = instant("2026-03-30T12:00:00Z")
        let store = try TimeStore.inMemory(time: TestTimeProvider(now))
        let model = StatsViewModel(store: store, calendar: calendar)
        model.period = .day
        model.previous(now: now)
        let warsaw = try #require(model.request(now: now, isTiming: false))
        #expect(warsaw.range == instant("2026-03-28T23:00:00Z")..<instant("2026-03-29T22:00:00Z"))

        let tokyo = ReportCalendar(timeZone: try #require(TimeZone(identifier: "Asia/Tokyo")))
        model.setCalendar(tokyo)
        let request = try #require(model.request(now: now, isTiming: false))
        #expect(request.range == instant("2026-03-28T15:00:00Z")..<instant("2026-03-29T15:00:00Z"))
    }

    private func instant(_ timestamp: String) -> Date {
        ISO8601DateFormatter().date(from: timestamp)!
    }
}
