import Foundation

/// Journal filter. All conditions that are set must hold, including overlap with the half-open period.
public struct EntryFilter: Equatable, Sendable {
    public var category: UUID?
    public var text: String
    public var from: Date?
    public var to: Date?

    public var isActive: Bool {
        category != nil || from != nil || to != nil || !searchText.isEmpty
    }

    /// Search and the category filter hide gaps (R07); a day or period range does not.
    public var hidesGaps: Bool {
        category != nil || !searchText.isEmpty
    }

    private var searchText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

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

    var period: Range<Date>? {
        let start = from ?? .distantPast
        let end = to ?? .distantFuture
        return start < end ? start..<end : nil
    }

    public func matches(_ entry: TimeEntry, now: Date) -> Bool {
        guard let period, entry.start < period.upperBound else { return false }
        let end = entry.end ?? now
        let overlaps = end > entry.start ? end > period.lowerBound : period.contains(entry.start)
        let touchesLiveStart = entry.end == nil && now == period.lowerBound
        guard overlaps || touchesLiveStart else { return false }
        return matchesDetails(categoryID: entry.category?.id, title: entry.title, notes: entry.notes)
    }

    func matchesDetails(_ entry: EntrySnapshot) -> Bool {
        matchesDetails(categoryID: entry.category?.id, title: entry.title, notes: entry.notes)
    }

    private func matchesDetails(categoryID: UUID?, title: String?, notes: String?) -> Bool {
        if let category, categoryID != category { return false }
        let needle = searchText
        if needle.isEmpty { return true }
        let haystacks = [title, notes].compactMap { $0 }
        return haystacks.contains { $0.lowercased().contains(needle) }
    }
}
