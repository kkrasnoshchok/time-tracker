import Foundation

/// A single journal draft. An existing entry keeps the same UUID across all its day rows.
public struct EntryEditor: Equatable, Identifiable {
    /// Where the composer puts the cursor when it opens: "+ Add note" opens it in the note.
    public enum Focus: Equatable, Sendable {
        case title
        case note
    }

    public let id: UUID
    let original: EntryDraft?
    public var draft: EntryDraft
    public let focus: Focus
    /// The gap the composer was opened from ("+ Log", `N` in a gap): the target of "Whole gap".
    public let gap: Range<Date>?

    public init(draft: EntryDraft, focus: Focus = .title, gap: Range<Date>? = nil) {
        id = UUID()
        original = nil
        self.draft = draft
        self.focus = focus
        self.gap = gap
    }

    public init(entry: TimeEntry, focus: Focus = .title) {
        id = entry.id
        let draft = EntryDraft(entry: entry)
        original = draft
        self.draft = draft
        self.focus = focus
        gap = nil
    }

    /// `true` for a new entry; `false` when the editor is bound to a saved entry's UUID.
    public var isNew: Bool { original == nil }

    public func resolvedDraft(current: EntryDraft) -> EntryDraft {
        guard let original else { return draft }
        var result = draft
        // Keep external changes to untouched fields, including a timer stop while editing.
        func keepCurrent<Value: Equatable>(_ field: WritableKeyPath<EntryDraft, Value>) {
            if draft[keyPath: field] == original[keyPath: field] {
                result[keyPath: field] = current[keyPath: field]
            }
        }
        keepCurrent(\.start)
        keepCurrent(\.end)
        keepCurrent(\.categoryID)
        keepCurrent(\.title)
        keepCurrent(\.notes)
        return result
    }

    public mutating func trim(to interval: Range<Date>) {
        draft.start = interval.lowerBound
        if draft.end != nil { draft.end = interval.upperBound }
    }

    /// The largest free window of `start..<upper` outside `busy` (sorted by start); the earlier one wins a tie.
    /// A running draft (`allowsEarlierWindows == false`) can only end at now, so only the last window counts.
    static func largestFreeWindow(
        from start: Date, to upper: Date, busy: [Range<Date>], allowsEarlierWindows: Bool
    ) -> Range<Date>? {
        var cursor = start
        var best: Range<Date>?
        func offer(_ window: Range<Date>) {
            guard !window.isEmpty else { return }
            if window.duration > (best?.duration ?? 0) { best = window }
        }
        for interval in busy {
            let lower = min(interval.lowerBound, upper)
            if allowsEarlierWindows, cursor < lower { offer(cursor..<lower) }
            cursor = max(cursor, min(interval.upperBound, upper))
        }
        if cursor < upper { offer(cursor..<upper) }
        return best
    }
}

public struct EntryConflict: Equatable {
    public let entry: EntrySnapshot
    public let trim: Range<Date>?

    /// "Overlaps Team sync 10:45–11:20": the first conflicting entry, by title, then category.
    public func message(timeZone: TimeZone) -> String {
        let name = entry.title ?? entry.category?.name ?? "Untitled"
        let end = entry.end.map { Self.clock($0, timeZone) } ?? "now"
        return "Overlaps \(name) \(Self.clock(entry.start, timeZone))–\(end)"
    }

    /// "Trim to 10:25–10:45", or `nil` when the typed range has no free time left.
    public func trimLabel(timeZone: TimeZone) -> String? {
        trim.map { "Trim to \(Self.clock($0.lowerBound, timeZone))–\(Self.clock($0.upperBound, timeZone))" }
    }

    static func clock(_ date: Date, _ timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: date)
    }
}

public enum EntryEditorCheck {
    case valid
    case invalid(StoreError)
    case overlap(EntryConflict, allowsSave: Bool)

    public var conflict: EntryConflict? {
        if case .overlap(let conflict, _) = self { return conflict }
        return nil
    }

    public var canSave: Bool {
        switch self {
        case .valid: true
        case .invalid: false
        case .overlap(_, let allowsSave): allowsSave
        }
    }
}

extension JournalDay.Row {
    /// Shows "+ Add note" on hover: no note, or only whitespace from a v1 row.
    public var needsNote: Bool {
        entry.notes?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true
    }
}

extension [JournalDay] {
    /// The day whose row hosts the composer for `id`: the preferred (clicked) half while it is
    /// still there, otherwise the newest day that shows the entry.
    public func day(containing id: UUID, preferring preferred: Date?) -> Date? {
        let days = filter { $0.entries.contains { $0.id == id } }.map(\.day)
        if let preferred, days.contains(preferred) { return preferred }
        return days.first
    }
}

private extension Range<Date> {
    var duration: TimeInterval { upperBound.timeIntervalSince(lowerBound) }
}
