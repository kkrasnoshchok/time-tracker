import Foundation
import Testing
@testable import TimeTrackerCore

@MainActor
struct JournalViewModelTests {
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
    private func add(
        _ start: Date, _ end: Date, _ category: EntryCategory? = nil, title: String? = nil
    ) throws -> TimeEntry {
        try store.addEntry(
            span: TimeSpan(start: start, end: end), category: category ?? work, title: title, notes: nil
        )
    }

    private func draft(
        _ start: Date, _ end: Date?, category: EntryCategory? = nil,
        title: String = "", notes: String = ""
    ) -> EntryDraft {
        EntryDraft(start: start, end: end, categoryID: (category ?? work).id, title: title, notes: notes)
    }

    // MARK: Loading

    @Test func startsEmpty() async {
        viewModel.reload()
        await viewModel.readEntries()
        #expect(viewModel.groups.isEmpty)
        #expect(viewModel.categories.map(\.name) == ["Работа", "Учёба"])
    }

    @Test func loadsEntriesGroupedNewestDayFirst() async throws {
        let earlier = try add(at(9).addingTimeInterval(-86_400), at(10).addingTimeInterval(-86_400))
        let today = try add(at(9), at(10))
        viewModel.reload()
        await viewModel.readEntries()
        #expect(viewModel.groups.map { $0.entries.map(\.id) } == [[today.id], [earlier.id]])
    }

    @Test func reloadPicksUpChangesMadeElsewhere() async throws {
        viewModel.reload()
        try add(at(9), at(10))
        viewModel.reload()
        await viewModel.readEntries()
        #expect(viewModel.groups.count == 1)
    }

    @Test func changingTheFilterReloads() async throws {
        let meeting = try add(at(9), at(10), work, title: "созвон")
        try add(at(11), at(12), study, title: "лекция")
        viewModel.filter = EntryFilter(category: work.id)
        await viewModel.readEntries()
        #expect(viewModel.groups.flatMap(\.entries).map(\.id) == [meeting.id])
        viewModel.filter = EntryFilter(text: "лекц")
        await viewModel.readEntries()
        #expect(viewModel.groups.flatMap(\.entries).count == 1)
        viewModel.filter = EntryFilter()
        await viewModel.readEntries()
        #expect(viewModel.groups.flatMap(\.entries).count == 2)
    }

    @Test func journalClipsAnOvernightEntryAndAgreesWithStats() async throws {
        let midnight = at(0)
        let crossing = try add(midnight.addingTimeInterval(-1800), at(0, 30), title: "Overnight")
        try store.addEntry(
            span: TimeSpan(start: at(0, 15), end: at(0, 45)),
            category: work, title: "Overlap", notes: nil, allowOverlap: true
        )
        viewModel.reload()
        await viewModel.readEntries()
        #expect(viewModel.groups.map(\.total) == [3600, 1800])
        #expect(viewModel.groups.allSatisfy { $0.entries.contains { $0.id == crossing.id } })
        #expect(viewModel.editableEntry(id: crossing.id) === crossing)

        viewModel.filter = EntryFilter(from: midnight, to: midnight.addingTimeInterval(86_400))
        await viewModel.readEntries()
        let stats = try #require(try await store.reader.stats(
            for: .day, containing: midnight, calendar: ReportCalendar(timeZone: .gmt),
            now: time.current, revision: store.revision
        ))
        #expect(viewModel.groups.map(\.total) == [3600])
        #expect(viewModel.groups.first?.total == stats.selected.total)
        #expect(viewModel.exportRows().map(\.title) == ["Overnight", "Overlap"])
    }

    @Test func runningJournalTotalStopsGrowingAtMidnight() async throws {
        let today = at(0)
        time.current = today
        let running = try store.startTimer(category: work, title: "Live")
        viewModel.reload()
        await viewModel.readEntries()
        let day = try #require(viewModel.groups.first)
        #expect(day.entries.map(\.id) == [running.id])
        #expect(day.total == 0)
        #expect(day.liveTotal(at: today.addingTimeInterval(90_000)) == 86_400)
    }

    @Test func runningEntryAppearsOnTheNewDayAtMidnight() async throws {
        let midnight = at(0)
        time.current = midnight.addingTimeInterval(-60)
        let entry = try store.startTimer(category: work, title: "Live")
        time.current = midnight
        viewModel.filter = EntryFilter(from: midnight)
        await viewModel.readEntries()
        let row = try #require(viewModel.groups.first?.entries.first)
        #expect(row.id == entry.id)
        #expect(row.interval.isEmpty)
        #expect(row.duration(at: midnight.addingTimeInterval(30)) == 30)
    }

    // MARK: Drafts

    @Test func draftFromEntryCopiesEveryField() throws {
        let entry = try store.addEntry(
            span: TimeSpan(start: at(9), end: at(10)), category: study, title: "лекция",
            notes: "заметки"
        )
        let draft = EntryDraft(entry: entry)
        #expect(draft == EntryDraft(
            start: at(9), end: at(10), categoryID: study.id, title: "лекция", notes: "заметки"
        ))
    }

    @Test func blankDraftCoversTheLastHourEndingNow() {
        let blank = EntryDraft.blank(now: at(15, 30), categoryID: work.id)
        #expect(blank.start == at(14, 30) && blank.end == at(15, 30))
        #expect(blank.categoryID == work.id && blank.title.isEmpty && blank.notes.isEmpty)
    }

    // MARK: Saving

    @Test func savingANewDraftAddsTheEntry() async throws {
        let input = draft(at(9), at(10), title: "созвон", notes: "детали")
        let entry = try viewModel.save(input, to: nil)
        #expect(entry.title == "созвон" && entry.notes == "детали")
        await viewModel.readEntries()
        #expect(viewModel.groups.flatMap(\.entries).map(\.id) == [entry.id])
    }

    @Test func savingWithUnknownCategoryThrowsCategoryNotFound() async {
        let unknown = EntryDraft(start: at(9), end: at(10), categoryID: UUID(), title: "", notes: "")
        #expect(throws: StoreError.categoryNotFound) {
            try viewModel.save(unknown, to: nil)
        }
        await viewModel.readEntries()
        #expect(viewModel.groups.isEmpty)
    }

    @Test func savingWithoutCategoryAsksForOne() {
        let none = EntryDraft(start: at(9), end: at(10), categoryID: nil, title: "", notes: "")
        #expect(throws: StoreError.noCategory) {
            try viewModel.save(none, to: nil)
        }
    }

    @Test func overlapThrowsUnlessAllowed() async throws {
        let existing = try add(at(9), at(10))
        #expect(throws: StoreError.overlap([existing.id])) {
            try viewModel.save(draft(at(9, 30), at(10, 30)), to: nil)
        }
        try viewModel.save(draft(at(9, 30), at(10, 30)), to: nil, allowOverlap: true)
        await viewModel.readEntries()
        #expect(viewModel.groups.flatMap(\.entries).count == 2)
    }

    @Test func savingAnExistingEntryUpdatesItInPlace() throws {
        let entry = try add(at(9), at(10), work, title: "старое")
        let id = entry.id
        let saved = try viewModel.save(draft(at(9, 15), at(10, 15), category: study, title: "новое"), to: entry)
        #expect(saved === entry && entry.id == id)
        #expect(entry.start == at(9, 15) && entry.category === study && entry.title == "новое")
    }

    @Test func editingTheRunningEntryKeepsItRunning() throws {
        time.current = at(10)
        let running = try store.startTimer(category: work, title: nil)
        time.current = at(11)
        try viewModel.save(draft(at(9, 30), nil, title: "поздно запустил"), to: running)
        #expect(running.end == nil && running.start == at(9, 30) && running.title == "поздно запустил")
        #expect(store.runningEntry() === running)
    }

    @Test func failedUpdateLeavesTheEntryUntouched() throws {
        let entry = try add(at(9), at(10))
        #expect(throws: StoreError.startInFuture) {
            try viewModel.save(draft(at(21), at(22)), to: entry)
        }
        #expect(entry.start == at(9))
    }

    @Test func deleteRemovesAndReloads() async throws {
        let entry = try add(at(9), at(10))
        viewModel.reload()
        try viewModel.delete(entry)
        await viewModel.readEntries()
        #expect(viewModel.groups.isEmpty)
    }

    // MARK: Export, categories

    @Test func exportRowsFollowTheFilter() throws {
        try add(at(9), at(10), work, title: "работа")
        try add(at(11), at(12), study, title: "учёба")
        viewModel.filter = EntryFilter(category: study.id)
        let rows = viewModel.exportRows()
        #expect(rows.map(\.title) == ["учёба"])
        #expect(rows.first?.durationSeconds == 3600)
    }

    @Test func exportRowsAreOldestFirst() throws {
        try add(at(11), at(12), title: "позже")
        try add(at(9), at(10), title: "раньше")
        viewModel.reload()
        #expect(viewModel.exportRows().map(\.title) == ["раньше", "позже"])
    }

    @Test func deletingACategoryWithEntriesMovesThemAndReloads() async throws {
        try add(at(9), at(10), work)
        viewModel.reload()
        try viewModel.deleteCategory(work, movingEntriesTo: study)
        #expect(viewModel.categories.map(\.name) == ["Учёба"])
        await viewModel.readEntries()
        #expect(viewModel.groups.flatMap(\.entries).first?.entry.category?.id == study.id)
    }

    // MARK: Edge cases found via coverage

    @Test func savingWithEndBeforeStartThrows() async {
        #expect(throws: StoreError.endBeforeStart) {
            try viewModel.save(draft(at(10), at(9)), to: nil)
        }
        await viewModel.readEntries()
        #expect(viewModel.groups.isEmpty)
    }

    @Test func draftFromEntryWithoutOptionalFieldsUsesEmptyValues() {
        let bare = TimeEntry(start: at(9), end: at(10))
        store.context.insert(bare)
        let draft = EntryDraft(entry: bare)
        #expect(draft == EntryDraft(start: at(9), end: at(10), categoryID: nil, title: "", notes: ""))
    }

    @Test func addingACategoryShowsUpImmediately() throws {
        try viewModel.addCategory(name: "Спорт", colorHex: "#FF453A")
        #expect(viewModel.categories.map(\.name) == ["Работа", "Учёба", "Спорт"])
    }

    @Test func renamingACategoryShowsUpImmediately() throws {
        try viewModel.renameCategory(work, to: "Дело")
        #expect(viewModel.categories.map(\.name) == ["Дело", "Учёба"])
    }

    @Test func recoloringACategoryShowsUpImmediately() throws {
        try viewModel.setColor("#ABCDEF", for: study)
        #expect(viewModel.categories.map(\.colorHex) == ["#0A84FF", "#ABCDEF"])
    }

    @Test func reorderingCategoriesShowsUpImmediately() throws {
        try viewModel.reorderCategories([study, work])
        #expect(viewModel.categories.map(\.name) == ["Учёба", "Работа"])
    }
}
