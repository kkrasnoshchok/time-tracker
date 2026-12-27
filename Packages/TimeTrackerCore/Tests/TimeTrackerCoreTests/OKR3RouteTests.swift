import Foundation
import Testing
@testable import TimeTrackerCore

/// OKR-3 (correction cost): scripted action counts for changing the time or note of a saved entry,
/// driven through the same Core calls the composer makes. Counting rule (OQ-29 still open): an action is
/// an open, an edit (one typed value, one ↑/↓ step or one preset) or a save; list navigation (`↓` to the
/// row, `⇥` between fields) is counted separately and not added to the action total.
@MainActor
struct OKR3RouteTests {
    private struct Route {
        var opens = 0
        var edits = 0
        var saves = 0
        var navigation = 0
        var actions: Int { opens + edits + saves }
    }

    private let time = TestTimeProvider(at(20))
    private let store: TimeStore
    private let work: EntryCategory
    private let viewModel: JournalViewModel
    private let calendar = ReportCalendar(timeZone: .gmt)

    init() throws {
        store = try TimeStore.inMemory(time: time)
        work = try store.addCategory(name: "Meetings", colorHex: "#BF5AF2")
        viewModel = JournalViewModel(store: store, calendar: calendar)
    }

    @Test func changeTheNoteByMouseCostsThreeActions() throws {
        let entry = try store.addEntry(span: TimeSpan(start: at(13), end: at(14)), category: work,
                                       title: "Team sync", notes: "draft")
        var route = Route()
        var editor = try #require(viewModel.editor(for: entry.id))
        route.opens += 1
        editor.draft.notes = "Export column order agreed"
        route.edits += 1
        try viewModel.save(editor)
        route.saves += 1
        #expect(entry.notes == "Export column order agreed")
        #expect(route.actions == 3 && route.navigation == 0)
    }

    @Test func addAMissingNoteOpensInTheNoteAndCostsThreeActions() throws {
        let entry = try store.addEntry(span: TimeSpan(start: at(11, 20), end: at(12)), category: work,
                                       title: "Team sync", notes: nil)
        var route = Route()
        var editor = try #require(viewModel.editor(for: entry.id, focus: .note))
        route.opens += 1
        #expect(editor.focus == .note, "no ⇥ needed to reach the note")
        editor.draft.notes = "Agenda"
        route.edits += 1
        try viewModel.save(editor)
        route.saves += 1
        #expect(entry.notes == "Agenda" && route.actions == 3)
    }

    @Test func changeTheEndByTypingCostsThreeActionsAndByArrowsFour() throws {
        let first = try store.addEntry(span: TimeSpan(start: at(15), end: at(16)), category: work,
                                       title: "Review", notes: nil)
        let entry = try store.addEntry(span: TimeSpan(start: at(13), end: at(14)), category: work,
                                       title: "Team sync", notes: nil)
        var typed = Route()
        var editor = try #require(viewModel.editor(for: entry.id))
        typed.opens += 1
        typed.navigation += 1
        _ = editor.setTime(.end, text: "14:10", calendar: calendar)
        typed.edits += 1
        try viewModel.save(editor)
        typed.saves += 1
        #expect(entry.end == at(14, 10) && typed.actions == 3 && typed.navigation == 1)

        // J2 keyboard path: ↓ to the row, ↩, ⇥ to End, ↑ ↑, ⌘↩.
        var keys = Route()
        let rows = [first.id, entry.id]
        let selected = try #require(JournalSelection.next(from: first.id, in: rows, step: 1))
        keys.navigation += 1
        var arrows = try #require(viewModel.editor(for: selected))
        keys.opens += 1
        keys.navigation += 1
        arrows.nudge(.end, by: EntryEditor.nudgeMinutes(shift: false))
        arrows.nudge(.end, by: EntryEditor.nudgeMinutes(shift: false))
        keys.edits += 2
        try viewModel.save(arrows)
        keys.saves += 1
        #expect(entry.end == at(14, 20))
        #expect(keys.actions == 4 && keys.navigation == 2, "6 key presses after ⌃⌥J")
    }

    @Test func logAGapWithAPresetCostsThreeActions() throws {
        try store.addEntry(span: TimeSpan(start: at(9), end: at(11)), category: work, title: "A", notes: nil)
        try store.addEntry(span: TimeSpan(start: at(11, 20), end: at(12)), category: work, title: "B", notes: nil)
        var route = Route()
        let gap = at(11)..<at(11, 20)
        var editor = EntryEditor(
            draft: EntryDraft(start: gap.lowerBound, end: gap.upperBound, categoryID: work.id), gap: gap
        )
        route.opens += 1
        editor.apply(.minutes(15))
        route.edits += 1
        let saved = try viewModel.save(editor)
        route.saves += 1
        #expect(saved.start == at(11) && saved.end == at(11, 15) && route.actions == 3)
    }
}
