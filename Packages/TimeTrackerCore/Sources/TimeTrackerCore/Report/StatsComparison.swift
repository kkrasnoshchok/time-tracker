import Foundation

public struct StatsComparison: Equatable, Sendable {
    public struct Period: Equatable, Sendable {
        public let range: Range<Date>
        public let days: [DayProjection]

        public var total: TimeInterval { days.reduce(0) { $0 + $1.total } }

        public var categoryTotals: [CategoryTotal] {
            Self.categories(days.flatMap(\.contributions))
        }

        public func dailyTotals(calendar: ReportCalendar) -> [DailyTotal] {
            let byStart = Dictionary(uniqueKeysWithValues: days.map { ($0.day.lowerBound, $0) })
            var start = range.lowerBound
            var result: [DailyTotal] = []
            while start < range.upperBound, let day = calendar.range(for: .day, containing: start) {
                let projection = byStart[start]
                result.append(DailyTotal(
                    range: day, total: projection?.total ?? 0,
                    categories: Self.categories(projection?.contributions ?? [])
                ))
                start = day.upperBound
            }
            return result
        }

        private static func categories(_ contributions: [DayProjection.Contribution]) -> [CategoryTotal] {
            let groups = Dictionary(grouping: contributions, by: { $0.entry.category?.id })
            return groups.values.map { group in
                CategoryTotal(category: group.first?.entry.category, total: group.reduce(0) { $0 + $1.duration })
            }.sorted {
                if $0.total != $1.total { return $0.total > $1.total }
                return ($0.category?.name ?? "", $0.id?.uuidString ?? "")
                    < ($1.category?.name ?? "", $1.id?.uuidString ?? "")
            }
        }
    }

    public struct CategoryTotal: Identifiable, Equatable, Sendable {
        public let category: CategorySnapshot?
        public let total: TimeInterval
        public var id: UUID? { category?.id }
    }

    public struct DailyTotal: Identifiable, Equatable, Sendable {
        public let range: Range<Date>
        public let total: TimeInterval
        public let categories: [CategoryTotal]
        public var id: Date { range.lowerBound }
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
