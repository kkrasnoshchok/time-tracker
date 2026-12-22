import Foundation
import TimeTrackerCore

/// Pure text for the menu bar item, kept out of the view so it can be tested.
enum MenuBarLabel {
    static let noCategory = "No category"
    static let idle = "No timer running"
    static let lessThanAMinute = "less than a minute"

    /// Visible category and elapsed time rounded down to the minute.
    static func text(category: String?, elapsed: TimeInterval) -> String {
        "\(name(category)) \(Int(max(0, elapsed) / 60))m"
    }

    /// VoiceOver sentence: category and elapsed time, or the idle state.
    static func accessibilityLabel(category: String?, elapsed: TimeInterval?, title: String? = nil) -> String {
        guard let elapsed else { return idle }
        let spoken = elapsed < 60 ? lessThanAMinute : DurationFormat.short(elapsed)
        return [title, name(category), spoken].compactMap { $0 }.joined(separator: ", ")
    }

    private static func name(_ category: String?) -> String {
        guard let category, !category.isEmpty else { return noCategory }
        return category
    }
}
