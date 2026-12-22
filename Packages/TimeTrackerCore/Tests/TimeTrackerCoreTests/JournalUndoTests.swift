import Foundation
import Testing
@testable import TimeTrackerCore

/// Undo for the Journal (EXPERIENCE.md → Undo and overlap): delete never asks, one level covers the
/// last delete or composer save, it restores the same UUID and clears when the day changes.
@MainActor
struct JournalUndoTests {
    private let time = TestTimeProvider(at(20))
    private let store: TimeStore
    private let work: EntryCategory
    private let study: EntryCategory
    private let viewModel: JournalViewModel

    init() throws {
        store = try TimeStore.inMemory(time: time)
        work = try store.addCategory(name: "Admin", colorHex: "#0A84FF")
        study = try store.addCategory(name: "Learning", colorHex: "#30D158")
        viewModel = JournalViewModel(store: store, calendar: ReportCalendar(timeZone: .gmt))
    }

    @discardableResult
    private func add(_ start: Date, _ end: Date, title: String? = "Inbox", notes: String? = nil) throws -> TimeEntry {
        try store.addEntry(span: TimeSpan(start: start, end: end), category: work, title: title, notes: notes)
    }

    @Test func deleteOffersUndoThatRestoresTheSameEntry() throws {
        let entry = try add(at(9), at(9, 30), notes: "triage")
        let id = entry.id
        let activityID = entry.activity?.id
        try viewModel.delete(entry)
        let undo = try #require(viewModel.undo)
        #expect(undo.message(timeZone: .gmt) == "Deleted “Inbox” 09:00–09:30")
        #expect(try store.entry(withID: id) == nil)

        try viewModel.undoLast()
        let restored = try #require(try store.entry(withID: id))
        #expect(restored.start == at(9) && restored.end == at(9, 30))
        #expect(restored.category?.id == work.id)
        #expect(restored.title == "Inbox" && restored.notes == "triage")
        #expect(restored.activity?.id == activityID)
        #expect(viewModel.undo == nil)
    }

    @Test func undoNamesTheCategoryWhenTheEntryHasNoTitleAndTheRunningEndAsNow() throws {
        let untitled = try add(at(8), at(8, 15), title: nil)
        try viewModel.delete(untitled)
        #expect(viewModel.undo?.message(timeZone: .gmt) == "Deleted “Admin” 08:00–08:15")
        let running = try store.startTimer(category: study, title: "Reading", startedAt: at(19))
        try viewModel.delete(running)
        #expect(viewModel.undo?.message(timeZone: .gmt) == "Deleted “Reading” 19:00–now")
        try viewModel.undoLast()
        #expect(store.runningEntry()?.id == running.id)
    }

    @Test func undoIsOneLevelAndTheNewestActionWins() throws {
        let first = try add(at(9), at(9, 30))
        let second = try add(at(10), at(10, 30), title: "Review")
        let firstID = first.id
        try viewModel.delete(first)
        try viewModel.delete(second)
        try viewModel.undoLast()
        #expect(try store.entry(withID: firstID) == nil)
        #expect(try store.entry(withID: second.id) != nil)
        #expect(viewModel.undo == nil)
        #expect(throws: Never.self) { try viewModel.undoLast() }
    }

    @Test func undoOfAnEditRevertsOnlyTheFieldsTheSaveChanged() throws {
        let entry = try add(at(9), at(9, 30), notes: "old")
        var editor = try #require(viewModel.editor(for: entry.id))
        editor.draft.end = at(9, 45)
        editor.draft.notes = "new"
        try viewModel.save(editor)
        #expect(viewModel.undo?.message(timeZone: .gmt) == "Saved “Inbox” 09:00–09:45")
        try store.update(entry, span: TimeSpan(start: at(9), end: at(9, 45)), category: study,
                         title: "Inbox", notes: "new")

        try viewModel.undoLast()
        #expect(entry.end == at(9, 30))
        #expect(entry.notes == "old")
        #expect(entry.category?.id == study.id)
    }

    @Test func undoOfANewEntryRemovesIt() throws {
        let editor = EntryEditor(draft: EntryDraft(start: at(11), end: at(11, 20), categoryID: work.id, title: "Spec"))
        let saved = try viewModel.save(editor)
        let id = saved.id
        #expect(viewModel.undo?.message(timeZone: .gmt) == "Saved “Spec” 11:00–11:20")
        try viewModel.undoLast()
        #expect(try store.entry(withID: id) == nil)
    }

    @Test func undoOfARunningEditKeepsAStopThatHappenedAfterTheSave() throws {
        let running = try store.startTimer(category: study, title: "Reading", startedAt: at(19))
        var editor = try #require(viewModel.editor(for: running.id))
        editor.draft.title = "Reading ch. 4"
        try viewModel.save(editor)
        time.current = at(19, 30)
        try store.stopTimer()
        try viewModel.undoLast()
        #expect(running.title == "Reading")
        #expect(running.end == at(19, 30))
    }

    @Test func undoRefusesANewOverlapButKeepsAHistoricalOne() throws {
        let deleted = try add(at(9), at(10))
        try store.addEntry(span: TimeSpan(start: at(9, 30), end: at(9, 45)), category: work,
                           title: "Nested", notes: nil, allowOverlap: true)
        try viewModel.delete(deleted)
        try viewModel.undoLast()
        #expect(try store.entry(withID: deleted.id) != nil)

        let again = try #require(try store.entry(withID: deleted.id))
        try viewModel.delete(again)
        try add(at(9, 50), at(10, 10), title: "Filled")
        #expect(throws: StoreError.self) { try viewModel.undoLast() }
        #expect(try store.entry(withID: deleted.id) == nil)
        #expect(viewModel.undo != nil, "the undo stays offered after a failed attempt")
    }

    @Test func undoClearsWhenTheDayChanges() throws {
        let entry = try add(at(9), at(9, 30))
        try viewModel.delete(entry)
        time.current = at(23, 59)
        viewModel.discardUndoIfDayChanged()
        #expect(viewModel.undo != nil)
        time.current = at(24, 1)
        viewModel.discardUndoIfDayChanged()
        #expect(viewModel.undo == nil)
    }

    @Test func undoAfterTheDayChangedDoesNothing() throws {
        let entry = try add(at(9), at(9, 30))
        let id = entry.id
        try viewModel.delete(entry)
        time.current = at(24, 1)
        try viewModel.undoLast()
        #expect(try store.entry(withID: id) == nil)
        #expect(viewModel.undo == nil)
    }

    @Test func deletingAnUnusedCategoryCanBeUndoneWithTheSameID() throws {
        let unused = try store.addCategory(name: "Garden", colorHex: "#FF9F0A")
        let id = unused.id
        let order = unused.sortOrder
        try viewModel.deleteUnusedCategory(unused)
        #expect(viewModel.undo?.message(timeZone: .gmt) == "Deleted category “Garden”")
        #expect(!store.categories().contains { $0.id == id })
        try viewModel.undoLast()
        let restored = try #require(store.categories().first { $0.id == id })
        #expect(restored.name == "Garden" && restored.colorHex == "#FF9F0A" && restored.sortOrder == order)
    }
}
