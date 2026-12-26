import Foundation
import Testing
@testable import TimeTrackerCore

struct DayProjectionTests {
    private let utc = ReportCalendar(timeZone: TimeZone(secondsFromGMT: 0)!)

    @Test func weekStartsOnMondayAndMonthStartsOnTheFirst() throws {
        let sunday = instant("2026-01-04T12:00:00Z")
        let week = try #require(utc.range(for: .week, containing: sunday))
        let month = try #require(utc.range(for: .month, containing: sunday))
        #expect(week == instant("2025-12-29T00:00:00Z")..<instant("2026-01-05T00:00:00Z"))
        #expect(month == instant("2026-01-01T00:00:00Z")..<instant("2026-02-01T00:00:00Z"))
    }

    @Test func clipsPeriodEdgesAndKeepsTheSameEntryOnBothDays() throws {
        let start = instant("2026-12-16T22:00:00Z")
        let midnight = instant("2026-12-17T00:00:00Z")
        let end = instant("2026-12-17T02:00:00Z")
        let lower = instant("2026-12-16T23:30:00Z")
        let upper = instant("2026-12-17T00:30:00Z")
        let crossing = entry(start, end)
        let rows = [entry(start, lower), entry(upper, end), entry(midnight, midnight), crossing]
        let days = DayProjection.project(rows, in: lower..<upper, calendar: utc, now: end)
        try #require(days.count == 2)
        #expect(days.map(\.day.lowerBound) == [instant("2026-12-16T00:00:00Z"), midnight])
        #expect(days.map(\.total) == [1800, 1800])
        #expect(days.flatMap(\.contributions).map(\.entry) == [crossing, crossing])
        #expect(days.flatMap(\.contributions).map(\.interval) == [lower..<midnight, midnight..<upper])
    }

    @Test func mergesOverlapsAndTouchingIntervalsBeforeFindingInternalGaps() throws {
        let midnight = instant("2026-12-18T00:00:00Z")
        func hour(_ value: Int) -> Date { midnight.addingTimeInterval(Double(value) * 3600) }
        let rows = [entry(hour(15), hour(16)), entry(hour(9), hour(12)),
                    entry(hour(10), hour(11)), entry(hour(11), hour(13)), entry(hour(13), hour(14))]
        let day = try #require(DayProjection.project(rows, in: hour(0)..<hour(24), calendar: utc, now: hour(20)).first)
        #expect(day.total == 8 * 3600)
        #expect(day.coverage == [hour(9)..<hour(14), hour(15)..<hour(16)])
        #expect(day.gaps == [hour(14)..<hour(15)])
    }

    @Test func runningEntryStopsAtInjectedNowAndOnlyCountsWhenItHasElapsed() throws {
        let midnight = instant("2026-12-18T00:00:00Z")
        let now = midnight.addingTimeInterval(1800)
        let start = midnight.addingTimeInterval(-3600)
        let period = start..<midnight.addingTimeInterval(3600)
        let days = DayProjection.project([entry(start, nil)], in: period, calendar: utc, now: now)
        #expect(days.map(\.total) == [3600, 1800])
        #expect(DayProjection.project([entry(now, nil)], in: period, calendar: utc, now: now).isEmpty)
        #expect(DayProjection.project([entry(start, nil)], in: now..<now, calendar: utc, now: now).isEmpty)
    }

    @Test(arguments: [
        ("2026-03-08T05:00:00Z", "2026-03-09T04:00:00Z", 23),
        ("2026-11-01T04:00:00Z", "2026-11-02T05:00:00Z", 25)
    ])
    func daylightSavingDaysUseElapsedTime(start: String, end: String, hours: Int) throws {
        let calendar = ReportCalendar(timeZone: TimeZone(identifier: "America/New_York")!)
        let period = try #require(calendar.range(for: .day, containing: instant(start)))
        #expect(period == instant(start)..<instant(end))
        let row = entry(instant(start), instant(end))
        let day = try #require(DayProjection.project([row], in: period, calendar: calendar, now: instant(end)).first)
        #expect(day.day == period)
        #expect(day.total == Double(hours) * 3600)
        #expect(day.coverage == [period])
    }

    @Test func theDayAfterSkippedMidnightStartsAtMidnight() throws {
        let calendar = ReportCalendar(timeZone: TimeZone(identifier: "America/Sao_Paulo")!)
        let start = instant("2018-11-05T01:00:00Z")
        let nextMidnight = instant("2018-11-05T02:00:00Z")
        let end = instant("2018-11-05T03:00:00Z")
        let days = DayProjection.project([entry(start, end)], in: start..<end, calendar: calendar, now: end)
        #expect(days.map(\.day.lowerBound) == [instant("2018-11-04T03:00:00Z"), nextMidnight])
        #expect(days.map(\.total) == [3600, 3600])
    }

    private func entry(_ start: Date, _ end: Date?) -> EntrySnapshot {
        EntrySnapshot(TimeEntry(start: start, end: end), now: start)
    }

    private func instant(_ timestamp: String) -> Date {
        ISO8601DateFormatter().date(from: timestamp)!
    }
}
