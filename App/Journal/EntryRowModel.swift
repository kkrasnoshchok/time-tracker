import Foundation
import TimeTrackerCore

/// Everything a Journal row shows, computed from plain values so it can be tested
/// without a view (like a selector that turns state into props).
struct EntryRowModel: Equatable {
    let start: Date
    let displayTitle: String
    let displayCategory: String
    let duration: TimeInterval
    let isRunning: Bool
    let isLong: Bool

    init(
        start: Date, end: Date?, title: String?, categoryName: String?, now: Date,
        contribution: JournalDay.Row? = nil
    ) {
        self.start = contribution?.interval.lowerBound ?? start
        displayTitle = title ?? EntryRowText.untitled
        displayCategory = categoryName ?? ""
        duration = contribution?.duration(at: now) ?? (end ?? now).timeIntervalSince(start)
        isRunning = contribution?.isLive ?? (end == nil)
        isLong = LongEntry.isLong(start: start, end: end, now: now)
    }

    init(row: JournalDay.Row, now: Date) {
        self.init(
            start: row.entry.start, end: row.entry.end, title: row.entry.title,
            categoryName: row.entry.category?.name, now: now, contribution: row
        )
    }

    var accessibilityLabel: String {
        EntryRowText.accessibilityLabel(
            title: displayTitle == EntryRowText.untitled ? nil : displayTitle,
            category: displayCategory, duration: duration, isLong: isLong, isRunning: isRunning)
    }
}
