import Foundation

/// The 7 days of the selected week above the timeline, each with a per-category mini bar (DESIGN.md).
public struct DayStrip: Equatable, Sendable {
    public struct Segment: Equatable, Sendable {
        public let categoryID: UUID?
        public let colorHex: String?
        public let seconds: TimeInterval
    }

    public struct Day: Equatable, Sendable, Identifiable {
        public let day: Date
        public let weekday: String
        public let number: String
        public let isToday: Bool
        /// Future days are disabled: there is nothing to correct yet.
        public let isFuture: Bool
        public let isSelected: Bool
        /// Categories in the day's order of first use.
        public let segments: [Segment]

        public var id: Date { day }
        public var total: TimeInterval { segments.reduce(0) { $0 + $1.seconds } }
    }

    /// "Week 51 · Dec 14 – 20".
    public let title: String
    public let days: [Day]

    /// Bars are drawn relative to the busiest day of the week.
    public var longestDay: TimeInterval { days.map(\.total).max() ?? 0 }

    static func make(
        selected: Date?, entries: [EntrySnapshot], calendar: ReportCalendar, now: Date
    ) -> DayStrip? {
        guard let week = calendar.range(for: .week, containing: selected ?? now) else { return nil }
        let today = calendar.dayStart(0, relativeTo: now)
        let projections = Dictionary(
            DayProjection.project(entries, in: week, calendar: calendar, now: now).map { ($0.day.lowerBound, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let days = (0..<7).compactMap { offset -> Day? in
            guard let day = calendar.dayStart(-offset, relativeTo: week.lowerBound) else { return nil }
            return Day(
                day: day,
                weekday: calendar.format(day, "EEE"),
                number: calendar.format(day, "d"),
                isToday: day == today,
                isFuture: today.map { day > $0 } ?? false,
                isSelected: day == selected,
                segments: segments(projections[day]?.contributions ?? [])
            )
        }
        let last = week.upperBound.addingTimeInterval(-1)
        let end = calendar.isSameMonth(week.lowerBound, last) ? calendar.format(last, "d")
            : calendar.format(last, "MMM d")
        let start = calendar.format(week.lowerBound, "MMM d")
        return DayStrip(title: "Week \(calendar.weekOfYear(week.lowerBound)) · \(start) – \(end)", days: days)
    }

    private static func segments(_ contributions: [DayProjection.Contribution]) -> [Segment] {
        var order: [UUID?] = []
        var seconds: [UUID?: TimeInterval] = [:]
        var colors: [UUID?: String] = [:]
        for contribution in contributions {
            let id = contribution.entry.category?.id
            if seconds[id] == nil { order.append(id) }
            seconds[id, default: 0] += contribution.duration
            colors[id] = contribution.entry.category?.colorHex
        }
        return order.map { Segment(categoryID: $0, colorHex: colors[$0], seconds: seconds[$0] ?? 0) }
    }
}

/// The summary card beside the timeline: total, categories with %, and the day's facts (J1).
public struct DaySummary: Equatable, Sendable {
    public struct Row: Equatable, Sendable, Identifiable {
        public let categoryID: UUID?
        public let name: String
        public let colorHex: String?
        public let seconds: TimeInterval
        /// Rounded share of the day's total.
        public let percent: Int

        public var id: String { categoryID?.uuidString ?? "none" }
    }

    /// "Today so far" for today, "Total" for a finished day.
    public let heading: String
    public let total: TimeInterval
    /// Largest first.
    public let rows: [Row]
    public let firstStart: Date?
    public let recordingSince: Date?
    public let gaps: [Range<Date>]

    init(day: JournalDay, isToday: Bool, now: Date) {
        heading = isToday ? "Today so far" : "Total"
        var seconds: [UUID?: TimeInterval] = [:]
        var categories: [UUID?: CategorySnapshot] = [:]
        for row in day.entries {
            let id = row.entry.category?.id
            seconds[id, default: 0] += row.duration(at: now)
            categories[id] = row.entry.category
        }
        let total = seconds.values.reduce(0, +)
        self.total = total
        rows = seconds.map { id, value -> Row in
            let category: CategorySnapshot? = categories[id] ?? nil
            let share: Int = total > 0 ? Int((value / total * 100).rounded()) : 0
            return Row(
                categoryID: id, name: category?.name ?? "No category", colorHex: category?.colorHex,
                seconds: value, percent: share
            )
        }.sorted(by: Self.largestFirst)
        firstStart = day.entries.map(\.interval.lowerBound).min()
        recordingSince = day.entries.first(where: \.isLive)?.entry.start
        gaps = day.gaps
    }

    private static func largestFirst(_ first: Row, _ second: Row) -> Bool {
        first.seconds != second.seconds ? first.seconds > second.seconds : first.name < second.name
    }

    /// "First start 09:00", "Recording since 14:10", "3 untracked gaps · 1 h 30 min".
    public func facts(timeZone: TimeZone) -> [String] {
        var facts: [String] = []
        if let firstStart { facts.append("First start \(EntryConflict.clock(firstStart, timeZone))") }
        if let recordingSince { facts.append("Recording since \(EntryConflict.clock(recordingSince, timeZone))") }
        if !gaps.isEmpty {
            let untracked = gaps.reduce(0) { $0 + $1.upperBound.timeIntervalSince($1.lowerBound) }
            let noun = gaps.count == 1 ? "gap" : "gaps"
            facts.append("\(gaps.count) untracked \(noun) · \(DurationFormat.short(untracked))")
        }
        return facts
    }
}
