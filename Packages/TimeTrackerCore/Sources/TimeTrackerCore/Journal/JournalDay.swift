import Foundation

public struct JournalDay: Equatable, Sendable {
    public struct Row: Equatable, Identifiable, Sendable {
        public let entry: EntrySnapshot
        public let interval: Range<Date>
        let liveUntil: Date?

        public var id: UUID { entry.id }
        public var isLive: Bool { liveUntil != nil }

        public func duration(at now: Date) -> TimeInterval {
            let end = liveUntil.map { max(interval.upperBound, min($0, now)) } ?? interval.upperBound
            return end.timeIntervalSince(interval.lowerBound)
        }
    }

    public let day: Date
    public let entries: [Row]
    public let gaps: [Range<Date>]
    public let total: TimeInterval
    private let asOf: Date
    private let liveUntil: Date?

    public func liveTotal(at now: Date) -> TimeInterval {
        guard let liveUntil else { return total }
        return total + max(0, min(now, liveUntil).timeIntervalSince(asOf))
    }

    static func group(
        _ entries: [EntrySnapshot], in period: Range<Date>, calendar: ReportCalendar, now: Date, showGaps: Bool
    ) -> [JournalDay] {
        let projections = DayProjection.project(entries, in: period, calendar: calendar, now: now)
        let days = Dictionary(uniqueKeysWithValues: projections.map { ($0.day, $0) })

        // Keep zero-length rows editable, including a timer in the instant it starts.
        var points: [Range<Date>: [DayProjection.Contribution]] = [:]
        let atBoundary = now == period.lowerBound || calendar.range(for: .day, containing: now)?.lowerBound == now
        for entry in entries {
            let startsVisibleSlice = atBoundary && entry.end == nil && entry.start < now
            guard startsVisibleSlice || (entry.end ?? now) <= entry.start else { continue }
            let point = startsVisibleSlice ? now : entry.start
            guard period.contains(point), let day = calendar.range(for: .day, containing: point) else { continue }
            points[day, default: []].append(.init(entry: entry, interval: point..<point))
        }

        return Set(days.keys).union(points.keys).map { day in
            let cutoff = min(day.upperBound, period.upperBound)
            let contributions = (days[day]?.contributions ?? []) + (points[day] ?? [])
            let rows = contributions.map { contribution in
                let entry = contribution.entry
                let isLive = entry.end == nil && entry.start <= now && period.contains(now) && day.contains(now)
                return Row(entry: entry, interval: contribution.interval, liveUntil: isLive ? cutoff : nil)
            }.sorted { first, second in
                if first.entry.start != second.entry.start { return first.entry.start > second.entry.start }
                return first.id.uuidString < second.id.uuidString
            }
            return JournalDay(
                day: day.lowerBound, entries: rows, gaps: showGaps ? (days[day]?.gaps ?? []) : [],
                total: days[day]?.total ?? 0, asOf: now,
                liveUntil: rows.contains(where: \.isLive) ? cutoff : nil
            )
        }.sorted { $0.day > $1.day }
    }
}
