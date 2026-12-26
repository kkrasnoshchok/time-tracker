import Foundation

/// An entry the start time is checked against; `end == nil` for the running one.
public struct PaletteEntryRef: Equatable, Sendable {
    public let label: String
    public let start: Date
    public let end: Date?

    public init(label: String, start: Date, end: Date?) {
        self.label = label
        self.start = start
        self.end = end
    }
}

/// Why Return starts nothing (EXPERIENCE.md, Palette errors). The line is never cleared.
public enum PaletteIssue: Equatable, Sendable {
    case shiftTooLong(String)
    case startsBeforePreviousEnd(start: Date, label: String, previousEnd: Date)
    case startsBeforeRunning(label: String, runningStart: Date)
    case saveFailed

    /// Where ⌥↩ starts instead, if this issue has a way out by time.
    public var earliestStart: Date? {
        switch self {
        case .startsBeforePreviousEnd(_, _, let end): end
        case .startsBeforeRunning(_, let start): start
        case .shiftTooLong, .saveFailed: nil
        }
    }
}

public enum PaletteTiming {
    /// The running entry may not start after the new one (it would get a negative length on switch);
    /// a finished entry may not end after the new start. An end equal to the start is not an overlap.
    public static func issue(start: Date, running: PaletteEntryRef?, finished: [PaletteEntryRef]) -> PaletteIssue? {
        if let running, start < running.start {
            return .startsBeforeRunning(label: running.label, runningStart: running.start)
        }
        var latest: (label: String, end: Date)?
        for entry in finished {
            guard let end = entry.end, end > start else { continue }
            if latest == nil || end > latest!.end { latest = (entry.label, end) }
        }
        guard let latest else { return nil }
        return .startsBeforePreviousEnd(start: start, label: latest.label, previousEnd: latest.end)
    }
}
