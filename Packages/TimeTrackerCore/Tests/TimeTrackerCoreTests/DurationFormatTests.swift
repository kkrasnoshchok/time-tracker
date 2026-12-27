import Foundation
import Testing
@testable import TimeTrackerCore

struct DurationFormatTests {
    @Test(arguments: [
        (0.0, "0:00"),
        (42.0, "0:42"),
        (59.9, "0:59"),
        (125.0, "2:05"),
        (3599.0, "59:59"),
        (3600.0, "1:00:00"),
        (3725.0, "1:02:05"),
        (36_000.0, "10:00:00"),
        (360_000.0, "100:00:00"),
        (-5.0, "0:00")
    ])
    func clockFormat(seconds: Double, expected: String) {
        #expect(DurationFormat.clock(seconds) == expected)
    }

    @Test(arguments: [
        (0.0, "0 min"),
        (59.0, "0 min"),
        (60.0, "1 min"),
        (2700.0, "45 min"),
        (3600.0, "1 h"),
        (3660.0, "1 h 1 min"),
        (5400.0, "1 h 30 min"),
        (90_000.0, "25 h"),
        (-30.0, "0 min")
    ])
    func shortFormat(seconds: Double, expected: String) {
        #expect(DurationFormat.short(seconds) == expected)
    }

    /// Live card timer (DESIGN.md: `h:mm` large, seconds at half size): `0:15` + `:42`.
    @Test(arguments: [
        (0.0, "0:00", ":00"),
        (942, "0:15", ":42"),
        (3725, "1:02", ":05"),
        (36_000, "10:00", ":00"),
        (-5, "0:00", ":00")
    ])
    func liveSplitsHoursMinutesFromSeconds(interval: TimeInterval, main: String, seconds: String) {
        let parts = DurationFormat.live(interval)
        #expect(parts.hoursMinutes == main)
        #expect(parts.seconds == seconds)
    }

    /// Big totals in the popover footer and Stats hero: `4h 20m`, `45m`, `3h`.
    @Test(arguments: [
        (TimeInterval(0), "0m"), (2700, "45m"), (10_800, "3h"), (15_600, "4h 20m"), (14_700, "4h 05m")
    ])
    func compactTotal(interval: TimeInterval, expected: String) {
        #expect(DurationFormat.compact(interval) == expected)
    }
}
