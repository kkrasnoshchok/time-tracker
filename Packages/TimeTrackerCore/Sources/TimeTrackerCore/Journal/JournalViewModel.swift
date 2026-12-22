import Foundation
import Observation

/// State behind the Journal window: filtered, day-grouped entries plus save/delete and category actions.
@MainActor
@Observable
public final class JournalViewModel {
    public var filter = EntryFilter() {
        didSet { reload() }
    }
    public private(set) var groups: [JournalDay] = []
    public private(set) var readRequest: UInt64 = 0
    public private(set) var isLoading = true
    public private(set) var readError: String?
    public private(set) var categories: [EntryCategory] = []
    /// The last delete or composer save, one level (EXPERIENCE.md → Undo and overlap).
    public internal(set) var undo: JournalUndo?
    /// The day the timeline shows (day strip); `nil` in a period mode such as "7 days".
    public internal(set) var selectedDay: Date?
    public internal(set) var strip: DayStrip?
    var isShowingReport = false

    let store: TimeStore
    public internal(set) var calendar: ReportCalendar

    public init(store: TimeStore, calendar: ReportCalendar) {
        self.store = store
        self.calendar = calendar
        categories = store.categories()
    }

    public func updatePeriod(daysBefore: Int?, calendar: ReportCalendar) {
        adopt(calendar)
        isShowingReport = false
        selectedDay = nil
        let now = store.time.now()
        var updated = filter
        updated.from = daysBefore.flatMap { calendar.dayStart($0, relativeTo: now) }
        updated.to = updated.from == nil ? nil : calendar.range(for: .day, containing: now)?.upperBound
        filter = updated
    }

    func adopt(_ calendar: ReportCalendar) {
        guard self.calendar.timeZone != calendar.timeZone else { return }
        self.calendar = calendar
        groups = []
        readError = nil
    }

    public func reload() {
        categories = store.categories()
        isLoading = true
        readRequest &+= 1
    }

    public func readEntries() async {
        let request = readRequest
        let revision = store.revision
        do {
            let result = try await store.reader.journal(
                filter: filter, calendar: calendar, now: store.time.now(), revision: revision
            )
            guard request == readRequest, !Task.isCancelled else { return }
            guard result.revision == store.revision else { reload(); return }
            groups = result.values
            readError = nil
            isLoading = false
            await readStrip(request: request)
        } catch {
            guard request == readRequest, !Task.isCancelled else { return }
            readError = error.localizedDescription
            isLoading = false
        }
    }

    public func editableEntry(id: UUID) -> TimeEntry? {
        try? store.entry(withID: id)
    }

    /// Opens the composer bound to a saved entry's UUID; every day row of the entry gets the same editor.
    public func editor(for id: UUID, focus: EntryEditor.Focus = .title) -> EntryEditor? {
        editableEntry(id: id).map { EntryEditor(entry: $0, focus: focus) }
    }

    // MARK: Entries

    public func check(_ editor: EntryEditor) -> EntryEditorCheck {
        do {
            let entry = try existingEntry(for: editor)
            let draft = entry.map { editor.resolvedDraft(current: EntryDraft(entry: $0)) } ?? editor.draft
            return try check(draft, to: entry)
        } catch {
            return .invalid(error)
        }
    }

    @discardableResult
    public func save(_ editor: EntryEditor) throws(StoreError) -> TimeEntry {
        if editor.original == nil, let saved = try store.entry(withID: editor.id) { return saved }
        let entry = try existingEntry(for: editor)
        let draft = entry.map { editor.resolvedDraft(current: EntryDraft(entry: $0)) } ?? editor.draft
        let check = try check(draft, to: entry)
        switch check {
        case .valid:
            return try save(draft, to: entry, idempotencyID: editor.id)
        case .invalid(let error):
            throw error
        case .overlap(_, true):
            return try save(draft, to: entry, idempotencyID: editor.id, allowOverlap: true)
        case .overlap:
            let span = try span(for: draft)
            throw .overlap(store.conflicts(for: span, excluding: entry).map(\.id))
        }
    }

    private func existingEntry(for editor: EntryEditor) throws(StoreError) -> TimeEntry? {
        guard editor.original != nil else { return nil }
        guard let entry = try store.entry(withID: editor.id) else { throw .notFound }
        return entry
    }

    private func check(_ draft: EntryDraft, to entry: TimeEntry?) throws(StoreError) -> EntryEditorCheck {
        _ = try category(for: draft, to: entry)
        if entry == nil, draft.end == nil { throw .missingEnd }
        let span = try span(for: draft)
        try store.validateTiming(span)
        let conflicts = store.conflicts(for: span, excluding: entry)
        guard let first = conflicts.first else { return .valid }

        let now = store.time.now()
        let trim = EntryEditor.largestFreeWindow(
            from: draft.start, to: draft.end ?? now,
            busy: conflicts.map { $0.start..<max($0.start, $0.end ?? now) },
            allowsEarlierWindows: draft.end != nil
        )

        let allowsSave = entry.map {
            $0.start == draft.start && $0.end == draft.end && $0.category?.id == draft.categoryID
        } ?? false
        return .overlap(EntryConflict(entry: EntrySnapshot(first, now: now), trim: trim), allowsSave: allowsSave)
    }

    /// Creates an entry (`entry == nil`) or updates the given one from the draft.
    @discardableResult
    public func save(
        _ draft: EntryDraft,
        to entry: TimeEntry?,
        idempotencyID: UUID = UUID(),
        allowOverlap: Bool = false
    ) throws(StoreError) -> TimeEntry {
        let category = try category(for: draft, to: entry)
        let span = try span(for: draft)
        let saved: TimeEntry
        if let entry {
            let before = EntryRecord(entry)
            let allowing = historicalOverlaps(of: entry)
            try store.update(
                entry, span: span, category: category, title: draft.title,
                notes: draft.notes, allowOverlap: allowOverlap
            )
            saved = entry
            recordSave(saved, action: .revert(before: before, after: EntryRecord(saved), allowing: allowing))
        } else {
            guard let category else { throw .notFound }
            saved = try store.addEntry(
                id: idempotencyID, span: span, category: category, title: draft.title,
                notes: draft.notes, allowOverlap: allowOverlap
            )
            recordSave(saved, action: .remove(saved.id))
        }
        reload()
        return saved
    }

    private func category(for draft: EntryDraft, to entry: TimeEntry?) throws(StoreError) -> EntryCategory? {
        if let entry, draft.categoryID == entry.category?.id { return entry.category }
        guard let id = draft.categoryID else { throw .noCategory }
        guard let category = categories.first(where: { $0.id == id }) else { throw .categoryNotFound }
        return category
    }

    private func span(for draft: EntryDraft) throws(StoreError) -> TimeSpan {
        do {
            return try TimeSpan(start: draft.start, end: draft.end)
        } catch {
            throw .endBeforeStart
        }
    }

    /// Never asks: the toast offers undo instead (J3).
    public func delete(_ entry: TimeEntry) throws(StoreError) {
        let record = EntryRecord(entry)
        let allowing = historicalOverlaps(of: entry)
        let name = JournalUndo.entryName(entry)
        try store.delete(entry)
        undo = JournalUndo(
            kind: .deleteEntry, action: .recreate(record, allowing: allowing), day: today,
            name: name, start: record.start, end: record.end
        )
        reload()
    }

    /// Entries matching the current filter in export format. `TimeStore.entries` returns oldest first.
    public func exportRows(matching scope: EntryFilter? = nil) -> [ExportRow] {
        let now = store.time.now()
        return store.entries(from: .distantPast, to: .distantFuture)
            .filter { (scope ?? filter).matches($0, now: now) }
            .map { ExportRow(entry: $0, now: now) }
    }

    // MARK: Categories

    @discardableResult
    public func addCategory(
        name: String, colorHex: String, symbolName: String = "circle.fill"
    ) throws(StoreError) -> EntryCategory {
        defer { reload() }
        return try store.addCategory(name: name, colorHex: colorHex, symbolName: symbolName)
    }

    public func updateCategory(
        _ category: EntryCategory, name: String, colorHex: String, symbolName: String
    ) throws(StoreError) {
        defer { reload() }
        try store.updateCategory(category, name: name, colorHex: colorHex, symbolName: symbolName)
    }

    public func renameCategory(_ category: EntryCategory, to name: String) throws(StoreError) {
        defer { reload() }
        try store.renameCategory(category, to: name)
    }

    public func setColor(_ colorHex: String, for category: EntryCategory) throws(StoreError) {
        defer { reload() }
        try store.setColor(colorHex, for: category)
    }

    public func reorderCategories(_ ordered: [EntryCategory]) throws(StoreError) {
        defer { reload() }
        try store.reorderCategories(ordered)
    }

    public func deleteCategory(
        _ category: EntryCategory,
        movingEntriesTo destination: EntryCategory?
    ) throws(StoreError) {
        defer { reload() }
        try store.deleteCategory(category, movingEntriesTo: destination)
    }
}
