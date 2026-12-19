import Foundation

/// Journal filter. All conditions that are set must hold. `from` is inclusive, `to` exclusive,
/// and both compare against the entry's start.
public struct EntryFilter: Equatable, Sendable {
    public var category: UUID?
    public var text: String
    public var from: Date?
    public var to: Date?

    public init(
        category: UUID? = nil,
        text: String = "",
        from: Date? = nil,
        to: Date? = nil
    ) {
        self.category = category
        self.text = text
        self.from = from
        self.to = to
    }

    public func matches(_ entry: TimeEntry) -> Bool {
        matches(categoryID: entry.category?.id, start: entry.start, title: entry.title, notes: entry.notes)
    }

    func matches(_ entry: EntrySnapshot) -> Bool {
        matches(categoryID: entry.category?.id, start: entry.start, title: entry.title, notes: entry.notes)
    }

    private func matches(categoryID: UUID?, start: Date, title: String?, notes: String?) -> Bool {
        if let category, categoryID != category { return false }
        if let from, start < from { return false }
        if let to, start >= to { return false }
        let needle = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if needle.isEmpty { return true }
        let haystacks = [title, notes].compactMap { $0 }
        return haystacks.contains { $0.lowercased().contains(needle) }
    }
}
