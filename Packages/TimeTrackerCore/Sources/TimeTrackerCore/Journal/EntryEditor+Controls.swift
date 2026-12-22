import Foundation

/// Composer time controls: presets and ↑↓ steps in the start and end fields (EXPERIENCE.md).
extension EntryEditor {
    public enum TimeField: Equatable, Sendable {
        case start
        case end
    }

    /// 15m / 30m / 1h keep the start and set the end (J1: 11:00 + 30m → 11:30); Whole gap takes the gap bounds.
    public enum Preset: Equatable, Hashable, Sendable {
        case minutes(Int)
        case wholeGap

        public static let all: [Preset] = [.minutes(15), .minutes(30), .minutes(60), .wholeGap]

        public var label: String {
            switch self {
            case .minutes(let minutes): minutes % 60 == 0 ? "\(minutes / 60)h" : "\(minutes)m"
            case .wholeGap: "Whole gap"
            }
        }
    }

    /// ↑↓ change a time field by 5 minutes, ⇧↑↓ by 15.
    public static func nudgeMinutes(shift: Bool) -> Int { shift ? 15 : 5 }

    /// A running draft has no end to set, so no preset applies; Whole gap needs a gap.
    public func canApply(_ preset: Preset) -> Bool {
        guard draft.end != nil else { return false }
        if case .wholeGap = preset { return gap != nil }
        return true
    }

    public mutating func apply(_ preset: Preset) {
        guard canApply(preset) else { return }
        switch preset {
        case .minutes(let minutes):
            draft.end = draft.start.addingTimeInterval(TimeInterval(minutes * 60))
        case .wholeGap:
            guard let gap else { return }
            draft.start = gap.lowerBound
            draft.end = gap.upperBound
        }
    }

    /// Moves one field; the end of a running draft stays empty.
    public mutating func nudge(_ field: TimeField, by minutes: Int) {
        let step = TimeInterval(minutes * 60)
        switch field {
        case .start:
            draft.start = draft.start.addingTimeInterval(step)
        case .end:
            draft.end = draft.end?.addingTimeInterval(step)
        }
    }

    /// The live duration next to the time fields; a running draft counts up to `now`.
    public func durationLabel(now: Date) -> String {
        DurationFormat.short((draft.end ?? now).timeIntervalSince(draft.start))
    }

    /// "was 14:00": the saved value of a field the draft has changed, or `nil`.
    public func previousValue(of field: TimeField) -> Date? {
        guard let original else { return nil }
        switch field {
        case .start: return original.start == draft.start ? nil : original.start
        case .end: return original.end == draft.end ? nil : original.end
        }
    }

    /// "was 14:00" (J2) for the changed start and/or end, in the report zone; `nil` when nothing moved.
    public func wasLabel(calendar: ReportCalendar) -> String? {
        let changed = [TimeField.start, .end].compactMap(previousValue(of:))
        guard !changed.isEmpty else { return nil }
        return "was " + changed.map { calendar.format($0, "HH:mm") }.joined(separator: "–")
    }

    /// The saved entry's category: it stays selectable even when archived.
    public var savedCategoryID: UUID? { original?.categoryID }

    // MARK: Typed times

    /// "09:05" in the report zone; a running end reads "now".
    public func clockText(_ field: TimeField, calendar: ReportCalendar) -> String {
        switch field {
        case .start: calendar.format(draft.start, "HH:mm")
        case .end: draft.end.map { calendar.format($0, "HH:mm") } ?? "now"
        }
    }

    /// Applies a typed "H:mm" or "HH:mm". The start keeps its day; the end becomes the first time with that
    /// clock at or after the start, so "23:00–01:15" crosses midnight. Returns `false` and changes nothing
    /// for malformed text or the end of a running draft.
    @discardableResult
    public mutating func setTime(_ field: TimeField, text: String, calendar: ReportCalendar) -> Bool {
        guard let clock = Self.parseClock(text) else { return false }
        switch field {
        case .start:
            guard let day = calendar.dayStart(0, relativeTo: draft.start),
                  let start = calendar.time(clock.hour, clock.minute, on: day) else { return false }
            draft.start = start
        case .end:
            guard draft.end != nil, let day = calendar.dayStart(0, relativeTo: draft.start),
                  var end = calendar.time(clock.hour, clock.minute, on: day) else { return false }
            if end < draft.start, let next = calendar.dayStart(-1, relativeTo: day),
               let later = calendar.time(clock.hour, clock.minute, on: next) {
                end = later
            }
            draft.end = end
        }
        return true
    }

    /// Moves the draft to another day, keeping its clock times and duration.
    public mutating func move(toDay day: Date, calendar: ReportCalendar) {
        guard let from = calendar.dayStart(0, relativeTo: draft.start),
              let target = calendar.dayStart(0, relativeTo: day),
              let start = calendar.shift(draft.start, days: calendar.days(from: from, to: target)) else { return }
        let duration = draft.end.map { $0.timeIntervalSince(draft.start) }
        draft.start = start
        draft.end = duration.map { start.addingTimeInterval($0) }
    }

    static func parseClock(_ text: String) -> (hour: Int, minute: Int)? {
        let parts = text.trimmingCharacters(in: .whitespaces).split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, (1...2).contains(parts[0].count), parts[1].count == 2,
              parts.allSatisfy({ $0.allSatisfy(\.isASCII) && $0.allSatisfy(\.isNumber) }),
              let hour = Int(parts[0]), let minute = Int(parts[1]),
              (0..<24).contains(hour), (0..<60).contains(minute) else { return nil }
        return (hour, minute)
    }
}
