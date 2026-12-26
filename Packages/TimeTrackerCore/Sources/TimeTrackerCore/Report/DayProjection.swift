import Foundation

public struct DayProjection: Equatable, Sendable {
    public struct Contribution: Equatable, Sendable {
        public let entry: EntrySnapshot
        public let interval: Range<Date>

        public var duration: TimeInterval {
            interval.upperBound.timeIntervalSince(interval.lowerBound)
        }
    }

    public let day: Range<Date>
    public let contributions: [Contribution]
    /// Sum of recorded durations, including each entry's share of any overlap.
    public let total: TimeInterval
    /// Union of recorded intervals, in chronological order.
    public let coverage: [Range<Date>]
    /// Positive breaks between successive covered intervals inside the day.
    public let gaps: [Range<Date>]

    /// Returns days with positive contributions, oldest first. Contributions are clipped
    /// to the requested period. A running entry ends at the supplied instant for this calculation.
    public static func project(
        _ entries: [EntrySnapshot], in period: Range<Date>, calendar: ReportCalendar, now: Date
    ) -> [DayProjection] {
        var days: [Range<Date>: [Contribution]] = [:]
        for entry in entries.sorted(by: { $0.start < $1.start }) {
            var start = max(entry.start, period.lowerBound)
            let end = min(entry.end ?? now, period.upperBound)
            while start < end, let day = calendar.range(for: .day, containing: start) {
                let cutoff = min(end, day.upperBound)
                days[day, default: []].append(Contribution(entry: entry, interval: start..<cutoff))
                start = cutoff
            }
        }

        return days.map { summarize(day: $0.key, contributions: $0.value) }
            .sorted { $0.day.lowerBound < $1.day.lowerBound }
    }

    private static func summarize(day: Range<Date>, contributions: [Contribution]) -> DayProjection {
        var coverage: [Range<Date>] = []
        var gaps: [Range<Date>] = []
        for contribution in contributions {
            let interval = contribution.interval
            if let last = coverage.last {
                if interval.lowerBound <= last.upperBound {
                    coverage[coverage.count - 1] = last.lowerBound..<max(last.upperBound, interval.upperBound)
                    continue
                }
                gaps.append(last.upperBound..<interval.lowerBound)
            }
            coverage.append(interval)
        }
        let total = contributions.reduce(0) { $0 + $1.duration }
        return DayProjection(day: day, contributions: contributions, total: total, coverage: coverage, gaps: gaps)
    }
}
