import Foundation

/// English copy of the palette action row and option list (EXPERIENCE.md, Voice and tone; INV-15).
/// Pure functions, so every message is checked by a unit test instead of by eye.
public enum PaletteText {
    public static func message(for issue: PaletteIssue, now: Date, timeZone: TimeZone) -> String {
        switch issue {
        case .shiftTooLong(let token):
            "Shift too long: \(token). Use up to -12h, or log it in the Journal ⌃⌥J."
        case .startsBeforePreviousEnd(let start, let label, let end):
            "Starts at \(clock(start, timeZone)), before \(label) ended (\(clock(end, timeZone))). "
                + "Earliest start: \(shift(from: end, to: now))."
        case .startsBeforeRunning(let label, let start):
            "Starts before \(label) started (\(clock(start, timeZone))). Earliest: \(shift(from: start, to: now))."
        case .saveFailed:
            "Couldn't start. Your text is kept."
        }
    }

    /// Right-hand hint of the error row: what ⌥↩ does.
    public static func earliestHint(for issue: PaletteIssue, timeZone: TimeZone) -> String? {
        issue.earliestStart.map { "⌥↩ start at \(clock($0, timeZone))" }
    }

    /// The parse shown before Return: "Start Reading · started 14:10 · 15m ago · with note".
    public static func summary(for draft: PaletteDraft, now: Date, timeZone: TimeZone) -> String {
        var parts = ["Start \(draft.title ?? draft.category)"]
        if let shift = draft.shift {
            parts.append("started \(clock(now.addingTimeInterval(-shift.seconds), timeZone))")
            parts.append("\(duration(Int(shift.seconds) / 60)) ago")
        } else {
            parts.append("now")
        }
        if draft.note != nil { parts.append("with note") }
        return parts.joined(separator: " · ")
    }

    public static func optionTitle(for item: PaletteItem) -> String {
        let draft = item.draft
        switch item.kind {
        case .start:
            return draft.title.map { "Start “\($0)” in \(draft.category)" } ?? "Start \(draft.category)"
        case .newCategory:
            return "New category “\(draft.category)”"
        case .activity, .recent:
            return draft.title ?? draft.category
        }
    }

    /// The empty-field list gets a "Recent" heading.
    public static func isRecentList(_ items: [PaletteItem]) -> Bool {
        !items.isEmpty && items.allSatisfy { $0.kind == .recent }
    }

    /// `HH:mm` in the user's time zone; storage stays UTC (INV-4).
    static func clock(_ date: Date, _ timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
    }

    /// The shift that starts at `date`, in whole minutes rounded down: "-25m", "-1h35m", or "now".
    static func shift(from date: Date, to now: Date) -> String {
        let minutes = max(0, Int(now.timeIntervalSince(date)) / 60)
        return minutes == 0 ? "now" : "-" + duration(minutes)
    }

    static func duration(_ minutes: Int) -> String {
        let hours = minutes / 60
        let rest = minutes % 60
        switch (hours, rest) {
        case (0, _): return "\(rest)m"
        case (_, 0): return "\(hours)h"
        default: return "\(hours)h\(rest)m"
        }
    }
}
