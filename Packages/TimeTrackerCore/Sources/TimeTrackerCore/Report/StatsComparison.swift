import Foundation

public struct StatsComparison: Equatable, Sendable {
    public struct Period: Equatable, Sendable {
        public let range: Range<Date>
        public let days: [DayProjection]

        public var total: TimeInterval { days.reduce(0) { $0 + $1.total } }
    }

    public let selected: Period
    public let previous: Period
    public let isInProgress: Bool
    public let revision: UInt64

    public var difference: TimeInterval { selected.total - previous.total }

    /// The difference as a fraction of the full previous period, if it has recorded time.
    public var relativeChange: Double? {
        let base = previous.total
        return base > 0 ? (selected.total - base) / base : nil
    }
}

extension StoreReader {
    /// Reads both periods together and projects them in the specified report zone.
    @concurrent public func stats(
        for period: ReportCalendar.Period, containing date: Date, calendar: ReportCalendar, now: Date, revision: UInt64
    ) async throws -> StatsComparison? {
        guard let selected = calendar.range(for: period, containing: date),
              let previous = calendar.range(for: period, containing: selected.lowerBound.addingTimeInterval(-1))
        else { return nil }

        let isInProgress = selected.contains(now)
        let end = isInProgress ? now : selected.upperBound
        let rows = try await self.period(from: previous.lowerBound, to: end, now: now, revision: revision)
        try Task.checkCancellation()
        let days = DayProjection.project(rows.values, in: previous.lowerBound..<end, calendar: calendar, now: now)
        let previousDays = days.prefix { $0.day.lowerBound < selected.lowerBound }
        return StatsComparison(
            selected: .init(range: selected, days: Array(days.dropFirst(previousDays.count))),
            previous: .init(range: previous, days: Array(previousDays)),
            isInProgress: isInProgress, revision: rows.revision
        )
    }
}
