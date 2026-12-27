import Foundation
import Testing
@testable import TimeTrackerCore

/// The shared inline composer (E04): one editor per entry UUID, a named conflict with Trim,
/// text-only edits of historical overlaps and edits of the running timer.
@MainActor
struct EntryEditorTests {
    private let time = TestTimeProvider(at(20))
    private let store: TimeStore
    private let work: EntryCategory
    private let study: EntryCategory
    private let viewModel: JournalViewModel

    init() throws {
        store = try TimeStore.inMemory(time: time)
        work = try store.addCategory(name: "Работа", colorHex: "#0A84FF")
        study = try store.addCategory(name: "Учёба", colorHex: "#30D158")
        viewModel = JournalViewModel(store: store, calendar: ReportCalendar(timeZone: .gmt))
    }

    @discardableResult
    private func add(_ start: Date, _ end: Date, title: String? = nil, notes: String? = nil) throws -> TimeEntry {
        try store.addEntry(span: TimeSpan(start: start, end: end), category: work, title: title, notes: notes)
    }

    private func draft(_ start: Date, _ end: Date?, title: String = "", notes: String = "") -> EntryDraft {
        EntryDraft(start: start, end: end, categoryID: work.id, title: title, notes: notes)
    }

    // MARK: Trim and historical overlaps

    @Test func trimUsesTheLargestFreeWindowAcrossAllConflicts() async throws {
        let first = try add(at(9, 15), at(10), title: "Team sync")
        try store.addEntry(span: TimeSpan(start: at(9, 30), end: at(9, 45)),
                           category: work, title: "Nested", notes: nil, allowOverlap: true)
        try add(at(11, 30), at(12), title: "Review")
        var editor = EntryEditor(draft: draft(at(9), at(12, 15), title: "Focus", notes: "Keep me"))
        let conflict = try #require(viewModel.check(editor).conflict)
        #expect(conflict.entry.id == first.id)
        #expect(conflict.entry.title == "Team sync")
        #expect(conflict.trim == at(10)..<at(11, 30))
        #expect(!viewModel.check(editor).canSave)
        #expect(throws: StoreError.self) { try viewModel.save(editor) }
        editor.trim(to: try #require(conflict.trim))
        let entry = try viewModel.save(editor)
        #expect(entry.start == at(10) && entry.end == at(11, 30))
        #expect(entry.title == "Focus" && entry.notes == "Keep me")
        #expect(try viewModel.save(editor).id == entry.id)
        await viewModel.readEntries()
        #expect(viewModel.groups.first?.total == 10_800)
    }

    @Test func trimPrefersEarlierEqualWindowAndOmitsFullyCoveredDrafts() throws {
        try add(at(10), at(11))
        let split = EntryEditor(draft: draft(at(9), at(12)))
        #expect(viewModel.check(split).conflict?.trim == at(9)..<at(10))
        let covered = EntryEditor(draft: draft(at(10, 15), at(10, 45)))
        let check = viewModel.check(covered)
        #expect(check.conflict != nil && check.conflict?.trim == nil)
        #expect(!check.canSave)
    }

    @Test func historicalOverlapAllowsTextButRejectsTimingOrCategoryChanges() throws {
        try add(at(9), at(10))
        let entry = try store.addEntry(span: TimeSpan(start: at(9, 30), end: at(10, 30)),
                                       category: work, title: "Legacy", notes: nil, allowOverlap: true)
        var editor = EntryEditor(entry: entry)
        editor.draft.notes = "Keep the original bounds"
        let check = viewModel.check(editor)
        #expect(check.conflict != nil && check.canSave)
        #expect(try viewModel.save(editor).notes == "Keep the original bounds")
        editor.draft.start = at(9, 45)
        #expect(!viewModel.check(editor).canSave)
        #expect(throws: StoreError.self) { try viewModel.save(editor) }
        editor.draft.start = entry.start
        editor.draft.categoryID = study.id
        #expect(!viewModel.check(editor).canSave)
        #expect(entry.start == at(9, 30) && entry.category?.id == work.id)
    }

    @Test func staleRunningEditorPreservesStopAndExternalNote() throws {
        time.current = at(10)
        let entry = try store.startTimer(category: work, title: "Running")
        var editor = EntryEditor(entry: entry)
        editor.draft.title = "Renamed"
        time.current = at(11)
        try store.stopTimer()
        try store.setNotes("From the popover", for: entry)
        let saved = try viewModel.save(editor)
        #expect(saved.id == entry.id && saved.end == at(11))
        #expect(saved.title == "Renamed" && saved.notes == "From the popover")
        #expect(store.runningEntry() == nil)
    }

    @Test func runningTrimKeepsTheTimerRunning() throws {
        try add(at(9, 30), at(10))
        time.current = at(11)
        let entry = try store.startTimer(category: work, title: "Running")
        time.current = at(12)
        var editor = EntryEditor(entry: entry)
        editor.draft.start = at(9)
        let trim = try #require(viewModel.check(editor).conflict?.trim)
        #expect(trim == at(10)..<at(12))
        editor.trim(to: trim)
        #expect(try viewModel.save(editor).end == nil)
        #expect(entry.start == at(10) && store.runningEntry()?.id == entry.id)
    }

    @Test func uncategorizedLegacyEntryAcceptsANote() throws {
        let entry = TimeEntry(start: at(9), end: at(10))
        store.context.insert(entry)
        try store.save()
        var editor = EntryEditor(entry: entry)
        editor.draft.notes = "Imported item"
        #expect(viewModel.check(editor).canSave)
        #expect(try viewModel.save(editor).notes == "Imported item")
        #expect(entry.category == nil)
    }

    @Test func touchingEntriesDoNotConflict() throws {
        try add(at(9), at(10))
        #expect(viewModel.check(EntryEditor(draft: draft(at(10), at(11)))).conflict == nil)
        #expect(viewModel.check(EntryEditor(draft: draft(at(8), at(9)))).canSave)
    }

    // MARK: Named conflict

    @Test func conflictNamesTheEntryAndOffersTrimInTheReportZone() throws {
        try add(at(9, 15), at(10), title: "Team sync")
        let conflict = try #require(viewModel.check(EntryEditor(draft: draft(at(9), at(10, 30)))).conflict)
        let berlin = try #require(TimeZone(identifier: "Europe/Berlin"))
        #expect(conflict.message(timeZone: .gmt) == "Overlaps Team sync 09:15–10:00")
        #expect(conflict.trimLabel(timeZone: .gmt) == "Trim to 10:00–10:30")
        #expect(conflict.message(timeZone: berlin) == "Overlaps Team sync 10:15–11:00")
        #expect(conflict.trimLabel(timeZone: berlin) == "Trim to 11:00–11:30")
    }

    @Test func untitledConflictUsesTheCategoryAndARunningOneEndsNow() throws {
        time.current = at(9)
        try store.startTimer(category: work, title: nil)
        time.current = at(10)
        let conflict = try #require(viewModel.check(EntryEditor(draft: draft(at(8), at(9, 30)))).conflict)
        #expect(conflict.message(timeZone: .gmt) == "Overlaps Работа 09:00–now")
        #expect(conflict.trimLabel(timeZone: .gmt) == "Trim to 08:00–09:00")
    }

    @Test func conflictWithAnUncategorizedUntitledEntryStaysReadable() throws {
        let legacy = TimeEntry(start: at(9), end: at(10))
        store.context.insert(legacy)
        try store.save()
        let check = viewModel.check(EntryEditor(draft: draft(at(9, 15), at(9, 45))))
        let conflict = try #require(check.conflict)
        #expect(conflict.message(timeZone: .gmt) == "Overlaps Untitled 09:00–10:00")
        #expect(conflict.trimLabel(timeZone: .gmt) == nil)
    }

    // MARK: Editor by UUID

    @Test func addNoteOpensTheEditorWithFocusInTheNote() async throws {
        let bare = try add(at(9), at(10), title: "Bare")
        try add(at(11), at(12), title: "Noted", notes: "Done")
        let blank = TimeEntry(start: at(13), end: at(14))
        blank.notes = "  "
        store.context.insert(blank)
        try store.save()
        viewModel.reload()
        await viewModel.readEntries()
        let rows = try #require(viewModel.groups.first).entries
        #expect(rows.filter(\.needsNote).map(\.id) == [blank.id, bare.id])

        let editor = try #require(viewModel.editor(for: bare.id, focus: .note))
        #expect(editor.id == bare.id && editor.focus == .note)
        #expect(editor.draft == EntryDraft(entry: bare))
        #expect(viewModel.editor(for: bare.id)?.focus == .title)
        #expect(viewModel.editor(for: UUID()) == nil)
        #expect(EntryEditor(draft: draft(at(9), at(10))).focus == .title)
    }

    @Test func bothHalvesOfAMidnightEntryOpenOneEditor() async throws {
        let crossing = try add(at(0).addingTimeInterval(-1800), at(0, 30), title: "Overnight")
        viewModel.reload()
        await viewModel.readEntries()
        let days = viewModel.groups.map(\.day)
        try #require(days.count == 2)
        let editors = viewModel.groups.compactMap { $0.entries.first.flatMap { viewModel.editor(for: $0.id) } }
        #expect(editors.map(\.id) == [crossing.id, crossing.id])

        #expect(viewModel.groups.day(containing: crossing.id, preferring: days[1]) == days[1])
        #expect(viewModel.groups.day(containing: crossing.id, preferring: at(0).addingTimeInterval(-86_400 * 5))
            == days[0])
        #expect(viewModel.groups.day(containing: crossing.id, preferring: nil) == days[0])
        #expect(viewModel.groups.day(containing: UUID(), preferring: days[0]) == nil)

        var editor = editors[1]
        editor.draft.notes = "Late"
        try viewModel.save(editor)
        await viewModel.readEntries()
        #expect(viewModel.groups.allSatisfy { $0.entries.first?.entry.notes == "Late" })
        #expect(viewModel.groups.map(\.total) == [1800, 1800])
    }

    // MARK: Running timer

    @Test func runningEditorRejectsAStartAfterNowAndKeepsTheEndEmpty() throws {
        time.current = at(10)
        let entry = try store.startTimer(category: work, title: "Running")
        var editor = try #require(viewModel.editor(for: entry.id))
        editor.draft.start = at(10, 5)
        guard case .invalid(.startInFuture) = viewModel.check(editor) else {
            Issue.record("a start after now must be invalid")
            return
        }
        editor.draft.start = at(9, 50)
        editor.draft.notes = "Earlier"
        #expect(viewModel.check(editor).canSave)
        let saved = try viewModel.save(editor)
        #expect(saved.start == at(9, 50) && saved.end == nil && saved.notes == "Earlier")
        #expect(store.runningEntry()?.id == entry.id)
    }
}
