import Foundation

public enum DurationFormat {
    /// Running-timer style: `0:42`, `12:05`, `1:02:05`. Negative values show as zero.
    public static func clock(_ interval: TimeInterval) -> String {
        let total = Int(max(0, interval))
        let hours = total / 3600
        let minutes = total % 3600 / 60
        let seconds = total % 60
        let paddedSeconds = seconds < 10 ? "0\(seconds)" : "\(seconds)"
        if hours > 0 {
            let paddedMinutes = minutes < 10 ? "0\(minutes)" : "\(minutes)"
            return "\(hours):\(paddedMinutes):\(paddedSeconds)"
        }
        return "\(minutes):\(paddedSeconds)"
    }

    /// Journal style: `45 мин`, `1 ч`, `1 ч 30 мин`. Seconds are dropped.
    public static func short(_ interval: TimeInterval) -> String {
        let total = Int(max(0, interval))
        let hours = total / 3600
        let minutes = total % 3600 / 60
        if hours == 0 { return "\(minutes) min" }
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
    }

    /// Live card timer: `h:mm` for the large numerals and `:ss` for the half-size seconds (DESIGN.md, Typography).
    public static func live(_ interval: TimeInterval) -> (hoursMinutes: String, seconds: String) {
        let total = Int(max(0, interval))
        let minutes = total % 3600 / 60
        let seconds = total % 60
        return ("\(total / 3600):\(minutes < 10 ? "0" : "")\(minutes)", ":\(seconds < 10 ? "0" : "")\(seconds)")
    }

    /// Compact totals as in the mockups: `4h 20m`, `45m`, `3h`, minutes padded once hours show.
    public static func compact(_ interval: TimeInterval) -> String {
        let total = Int(max(0, interval))
        let hours = total / 3600
        let minutes = total % 3600 / 60
        if hours == 0 { return "\(minutes)m" }
        if minutes == 0 { return "\(hours)h" }
        return "\(hours)h \(minutes < 10 ? "0" : "")\(minutes)m"
    }
}
