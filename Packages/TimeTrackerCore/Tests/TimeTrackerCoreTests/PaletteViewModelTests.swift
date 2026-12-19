import Foundation
import SwiftData
import Testing
@testable import TimeTrackerCore

@MainActor
struct PaletteViewModelTests {
    private let time = TestTimeProvider(at(14, 25))
    private let store: TimeStore
    private let deep: EntryCategory
    private let learning: EntryCategory
    private let meetings: EntryCategory
    private let utc = TimeZone(identifier: "UTC")!

    init() throws {
        store = try TimeStore.inMemory(time: time)
        deep = try store.addCategory(name: "Deep work", colorHex: "#0A84FF")
        learning = try store.addCategory(name: "Learning", colorHex: "#30D158")
        meetings = try store.addCategory(name: "Meetings", colorHex: "#FF9F0A")
    }

    private func makeViewModel(_ input: String = "") -> PaletteViewModel {
        let viewModel = PaletteViewModel(store: store, timeZone: utc) { used in "#NEXT\(used.count)" }
        viewModel.input = input
        return viewModel
    }

    @discardableResult
    private func addClosed(
        _ start: Date, _ end: Date, _ category: EntryCategory, _ title: String?
    ) throws -> TimeEntry {
        try store.addEntry(span: TimeSpan(start: start, end: end), category: category, title: title, notes: nil)
    }

    /// The mockup day: Reading (Learning) yesterday-ish, Team sync 13:00–14:00, nothing runs at 14:25.
    private func seedMockupDay() throws {
        try addClosed(at(9), at(10), learning, "Reading")
        try addClosed(at(13), at(14), meetings, "Team sync")
    }

    // MARK: Ghost chip and empty field

    @Test func ghostChipIsTheCategoryOfTheMostRecentEntry() throws {
        try seedMockupDay()
        let viewModel = makeViewModel()
        #expect(viewModel.chip == PaletteChip(category: "Meetings", isGhost: true))
    }

    @Test func firstLaunchGhostIsOtherOrTheFirstCategory() throws {
        let first = makeViewModel()
        #expect(first.chip == PaletteChip(category: "Deep work", isGhost: true))
        #expect(first.categoryNames == ["Deep work", "Learning", "Meetings"])
        #expect(first.categoryHexes["Learning"] == "#30D158")
        try store.addCategory(name: "Other", colorHex: "#888888")
        #expect(makeViewModel().chip == PaletteChip(category: "Other", isGhost: true))
    }

    @Test func emptyFieldListsRecentActivitiesAndReturnRestartsTheSelectedOne() async throws {
        try seedMockupDay()
        let viewModel = makeViewModel()
        await viewModel.refreshRecents()
        #expect(viewModel.items.map(\.draft.title) == ["Team sync", "Reading"])
        #expect(viewModel.items.allSatisfy { $0.kind == .recent })
        viewModel.moveDown()
        #expect(viewModel.selectedIndex == 1)
        #expect(viewModel.enter() == .started)
        let running = try #require(store.runningEntry())
        #expect(running.title == "Reading" && running.category === learning && running.start == at(14, 25))
    }

    @Test func emptyFieldBeforeRecentsLoadOffersTheLastEntry() throws {
        try seedMockupDay()
        #expect(makeViewModel().items.map(\.draft.title) == ["Team sync"])
    }

    @Test func emptyFieldWithNoHistoryHasNothingToStart() {
        let viewModel = makeViewModel()
        #expect(viewModel.items.isEmpty)
        #expect(viewModel.enter() == .nothing)
        #expect(store.runningEntry() == nil)
    }

    // MARK: One line start (OKR-1 Excellent)

    @Test func oneReturnStartsAKnownActivityWithShiftAndNoteInOneSave() throws {
        try seedMockupDay()
        let viewModel = makeViewModel("Reading -15m // ch. 4, state machines")
        #expect(viewModel.chip == PaletteChip(category: "Learning", isGhost: false))
        #expect(viewModel.actionText == "Start Reading · started 14:10 · 15m ago · with note")
        let revision = store.revision
        #expect(viewModel.enter() == .started)
        let running = try #require(store.runningEntry())
        #expect(running.title == "Reading" && running.category === learning)
        #expect(running.start == at(14, 10))
        #expect(running.notes == "ch. 4, state machines")
        #expect(store.revision == revision + 1)
        #expect(viewModel.input.isEmpty)
    }

    @Test func startTimeIsFixedWhenReturnIsPressed() throws {
        let viewModel = makeViewModel("Reading")
        time.current = at(14, 30)
        #expect(viewModel.enter() == .started)
        #expect(store.runningEntry()?.start == at(14, 30))
    }

    @Test func unknownTextStartsInTheGhostCategoryAndKeepsHashAsTitle() throws {
        try seedMockupDay()
        let viewModel = makeViewModel("Gardening plan #home")
        #expect(viewModel.items.map(\.kind) == [.start, .newCategory(colorHex: "#NEXT3")])
        #expect(viewModel.enter() == .started)
        let running = try #require(store.runningEntry())
        #expect(running.title == "Gardening plan #home" && running.category === meetings)
        #expect(store.categories().count == 3)
    }

    @Test func secondOptionCreatesTheNewCategoryWithTheNextColor() throws {
        let viewModel = makeViewModel("Gardening plan #home // soil")
        viewModel.moveDown()
        #expect(viewModel.enter() == .started)
        let running = try #require(store.runningEntry())
        #expect(running.category?.name == "Gardening" && running.category?.colorHex == "#NEXT3")
        #expect(running.title == "plan #home" && running.notes == "soil")
    }

    @Test func switchingClosesTheRunningEntryAtTheNewStart() throws {
        try store.startTimer(category: deep, title: "Spec", startedAt: at(14))
        #expect(makeViewModel("Reading -5m").enter() == .started)
        let entries = store.entries(from: at(13), to: at(15))
        #expect(entries.map(\.title) == ["Spec", "Reading"])
        #expect(entries[0].end == at(14, 20) && entries[1].end == nil)
    }

    @Test func returnTwiceOnOneInputCreatesOneEntry() throws {
        let viewModel = makeViewModel("Reading")
        let id = viewModel.startID
        #expect(viewModel.enter() == .started)
        // A late duplicate Return that still carries the same intent id returns the first entry.
        let again = try store.startTimer(id: id, category: deep, title: "Reading")
        #expect(store.entries(from: at(0), to: at(23)).count == 1)
        #expect(again.category === deep)
        #expect(viewModel.startID != id)
    }

    // MARK: Errors start nothing and keep the line

    @Test func tooLongShiftShowsTheErrorAndStartsNothing() throws {
        let viewModel = makeViewModel("Reading -15h")
        #expect(viewModel.issue == .shiftTooLong("-15h"))
        #expect(viewModel.actionText == "Shift too long: -15h. Use up to -12h, or log it in the Journal ⌃⌥J.")
        #expect(viewModel.enter() == .blocked(.shiftTooLong("-15h")))
        #expect(store.runningEntry() == nil)
        #expect(viewModel.input == "Reading -15h")
    }

    @Test func shiftIntoAFinishedEntryIsBlockedAndAltReturnStartsAtItsEnd() throws {
        try seedMockupDay()
        let viewModel = makeViewModel("Reading -40m")
        let issue = PaletteIssue.startsBeforePreviousEnd(start: at(13, 45), label: "Team sync", previousEnd: at(14))
        #expect(viewModel.issue == issue)
        #expect(viewModel.actionText == "Starts at 13:45, before Team sync ended (14:00). Earliest start: -25m.")
        #expect(viewModel.earliestHint == "⌥↩ start at 14:00")
        #expect(viewModel.enter() == .blocked(issue))
        #expect(store.runningEntry() == nil)
        #expect(viewModel.enterAtEarliest() == .started)
        #expect(store.runningEntry()?.start == at(14))
    }

    @Test func shiftBeforeTheRunningStartIsBlocked() throws {
        try store.startTimer(category: learning, title: "Reading", startedAt: at(14, 10))
        let viewModel = makeViewModel("Writing -20m")
        #expect(viewModel.issue == .startsBeforeRunning(label: "Reading", runningStart: at(14, 10)))
        #expect(viewModel.enter() != .started)
        #expect(viewModel.enterAtEarliest() == .started)
        #expect(store.runningEntry()?.start == at(14, 10))
    }

    @Test func altReturnWithoutAnIssueStartsAsTyped() throws {
        #expect(makeViewModel("Reading -5m").enterAtEarliest() == .started)
        #expect(store.runningEntry()?.start == at(14, 20))
    }

    @Test func failedSaveKeepsTheTextShowsTheErrorAndRetriesWithTheSameID() throws {
        let temp = try TempDirectory()
        let url = temp.url.appendingPathComponent("store.sqlite")
        do {
            let writable = TimeStore(container: try TimeStore.makeContainer(storeURL: url), time: time)
            try writable.addCategory(name: "Deep work", colorHex: "#111111")
        }
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV2.self),
            configurations: ModelConfiguration(url: url, allowsSave: false, cloudKitDatabase: .none)
        )
        let readOnly = TimeStore(container: container, time: time)
        let viewModel = PaletteViewModel(store: readOnly, timeZone: utc)
        viewModel.input = "Reading // keep me"
        let id = viewModel.startID
        guard case .failed = viewModel.enter() else { Issue.record("expected a failed save"); return }
        #expect(viewModel.input == "Reading // keep me")
        #expect(viewModel.issue == .saveFailed)
        #expect(viewModel.actionText == "Couldn't start. Your text is kept.")
        #expect(viewModel.startID == id)
        #expect(readOnly.runningEntry() == nil)
    }

    @Test func editingTheLineClearsASaveError() throws {
        let viewModel = makeViewModel("Reading -15h")
        viewModel.input = "Reading -15m"
        #expect(viewModel.issue == nil)
    }

    // MARK: Options, completion and selection

    @Test func typedPrefixListsMatchingRecentActivitiesAfterTheStartRow() async throws {
        try seedMockupDay()
        try addClosed(at(11), at(12), deep, "Reading list")
        let viewModel = makeViewModel()
        await viewModel.refreshRecents()
        viewModel.input = "rea"
        #expect(viewModel.items.map(\.kind) == [.start, .newCategory(colorHex: "#NEXT3"), .activity, .activity])
        #expect(viewModel.items.dropFirst(2).map(\.draft.title) == ["Reading list", "Reading"])
        viewModel.moveDown()
        viewModel.moveDown()
        viewModel.moveDown()
        #expect(viewModel.selectedIndex == 3)
        #expect(viewModel.enter() == .started)
        #expect(store.runningEntry()?.category === learning)
    }

    @Test func selectionStaysInsideTheList() {
        let viewModel = makeViewModel("Gardening")
        viewModel.moveUp()
        #expect(viewModel.selectedIndex == 0)
        for _ in 0..<5 { viewModel.moveDown() }
        #expect(viewModel.selectedIndex == 1)
        viewModel.input = "Gardening x"
        #expect(viewModel.selectedIndex == 0)
    }

    @Test func tabAcceptsTheCategoryCompletion() {
        let viewModel = makeViewModel("lea")
        #expect(viewModel.completionSuffix == "rning")
        viewModel.tab()
        #expect(viewModel.input == "Learning ")
        #expect(viewModel.chip == PaletteChip(category: "Learning", isGhost: false))
        #expect(viewModel.completionSuffix == nil)
    }

    @Test func tabFillsTheSelectedActivityWhenNothingCompletes() async throws {
        try addClosed(at(9), at(10), learning, "Reading")
        let viewModel = makeViewModel()
        await viewModel.refreshRecents()
        viewModel.input = "Rea"
        viewModel.moveDown()
        viewModel.moveDown()
        viewModel.tab()
        #expect(viewModel.input == "Reading")
    }

    @Test func resetClearsTheLineIssueAndSelection() {
        let viewModel = makeViewModel("Reading -15h")
        viewModel.reset()
        #expect(viewModel.input.isEmpty && viewModel.issue == nil)
        #expect(viewModel.actionText == nil)
    }

    @Test func defaultNewCategoryColorTakesTheFirstUnusedPaletteColor() {
        let used = ["#0a84ff", "#FF9F0A"]
        #expect(PaletteViewModel.defaultNewCategoryColor(used) == "#30D158")
        #expect(PaletteViewModel.defaultNewCategoryColor(PaletteViewModel.categoryColors) == "#0A84FF")
    }
}
