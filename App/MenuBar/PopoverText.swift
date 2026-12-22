import Foundation
import TimeTrackerCore

/// Pure strings for the popover, kept out of the views so they can be tested.
enum PopoverText {
    static let startTimer = "Start a timer"
    static let noCategory = "No category"

    static func idleHint(paletteShortcut: String?) -> String {
        guard let paletteShortcut, !paletteShortcut.isEmpty else {
            return "The palette hotkey is not set. Set it in Settings."
        }
        return "Start a timer \(paletteShortcut)"
    }

    static func categoryName(_ name: String?) -> String {
        guard let name, !name.isEmpty else { return noCategory }
        return name
    }

    /// «долго» for a running entry, from the Core rule (`LongEntry`); nil when it is not long.
    static func longNote(start: Date, now: Date) -> String? {
        LongEntry.isLong(start: start, end: nil, now: now) ? EntryRowText.longNote : nil
    }

    /// VoiceOver reading of the elapsed time, with «долго» when it applies.
    static func elapsedAccessibilityLabel(elapsed: TimeInterval, isLong: Bool) -> String {
        let time = DurationFormat.short(elapsed)
        let seconds = Int(max(0, elapsed)) % 60
        let label = "\(time) \(seconds) s"
        return isLong ? "\(label), \(EntryRowText.longNote)" : label
    }

    static let notePlaceholder = "Add a note…"
    static let noteMeta = "Autosaves · ⌃⌥N from anywhere"
    static let idleNoteHint = "Nothing is running, so there is no entry to note. Start a timer first."

    /// "since 14:10" on the live card, in the report time zone.
    static func since(_ start: Date, timeZone: TimeZone) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened, locale: Locale(identifier: "en_GB"))
        style.timeZone = timeZone
        return "since \(start.formatted(style))"
    }

    static func today(_ total: TimeInterval) -> String {
        DurationFormat.compact(total)
    }
}
