import Foundation

/// Undo and category removal for the Journal window (EXPERIENCE.md → Undo and overlap).
extension JournalViewModel {
    public enum CategoryRemoval: Equatable, Sendable {
        /// The category has entries: it can only be archived.
        case archive
        /// Unused: it can be deleted, with the undo toast.
        case delete
    }

    var today: Date {
        let now = store.time.now()
        return calendar.dayStart(0, relativeTo: now) ?? now
    }

    /// Undoes the last delete or save. A failed undo (say, the time is taken now) keeps the offer.
    public func undoLast() throws(StoreError) {
        guard let undo else { return }
        guard undo.day == today else {
            self.undo = nil
            return
        }
        switch undo.action {
        case .recreate(let record, let allowing):
            try store.restore(record, after: nil, allowing: allowing)
        case .revert(let before, let after, let allowing):
            try store.restore(before, after: after, allowing: allowing)
        case .remove(let id):
            if let entry = try store.entry(withID: id) { try store.delete(entry) }
        case .recreateCategory(let record):
            try store.restoreCategory(record)
        }
        self.undo = nil
        reload()
    }

    /// Undo is per day: call when the local day may have changed.
    public func discardUndoIfDayChanged() {
        if let undo, undo.day != today { self.undo = nil }
    }

    func recordSave(_ entry: TimeEntry, action: JournalUndo.Action) {
        undo = JournalUndo(
            kind: .save, action: action, day: today, name: JournalUndo.entryName(entry),
            start: entry.start, end: entry.end
        )
    }

    /// Entries this one already overlaps: putting it back may keep those overlaps (R04), not add new ones.
    func historicalOverlaps(of entry: TimeEntry) -> Set<UUID> {
        guard let span = try? TimeSpan(start: entry.start, end: entry.end) else { return [] }
        return Set(store.conflicts(for: span, excluding: entry).map(\.id))
    }

    // MARK: Categories

    public func removal(for category: EntryCategory) -> CategoryRemoval {
        store.entryCount(in: category) > 0 ? .archive : .delete
    }

    public func deleteUnusedCategory(_ category: EntryCategory) throws(StoreError) {
        guard removal(for: category) == .delete else { throw .categoryHasEntries }
        let record = CategoryRecord(category)
        try store.deleteCategory(category, movingEntriesTo: nil)
        undo = JournalUndo(kind: .deleteCategory, action: .recreateCategory(record), day: today, name: record.name)
        reload()
    }

    public func setArchived(_ archived: Bool, for category: EntryCategory) throws(StoreError) {
        defer { reload() }
        try store.setArchived(archived, for: category)
    }

    /// Categories a draft can pick: active ones, plus the archived category the entry already has.
    public func selectableCategories(keeping id: UUID?) -> [EntryCategory] {
        categories.filter { !$0.isArchived || $0.id == id }
    }

    /// The category a new draft starts with: the first one that is not archived.
    public var defaultCategoryID: UUID? {
        categories.first { !$0.isArchived }?.id
    }
}
