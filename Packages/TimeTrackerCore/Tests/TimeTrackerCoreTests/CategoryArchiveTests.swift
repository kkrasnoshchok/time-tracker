import Foundation
import Testing
@testable import TimeTrackerCore

/// "Category in use: archive only. Unused category: delete with the same undo toast" (EXPERIENCE.md),
/// and a composer without any category says what to do instead of "Entry not found".
@MainActor
struct CategoryArchiveTests {
    private let time = TestTimeProvider(at(20))
    private let store: TimeStore
    private let viewModel: JournalViewModel

    init() throws {
        store = try TimeStore.inMemory(time: time)
        viewModel = JournalViewModel(store: store, calendar: ReportCalendar(timeZone: .gmt))
    }

    @Test func aCategoryInUseCanOnlyBeArchived() throws {
        let used = try viewModel.addCategory(name: "Admin", colorHex: "#0A84FF")
        let unused = try viewModel.addCategory(name: "Garden", colorHex: "#30D158")
        try store.addEntry(span: TimeSpan(start: at(9), end: at(10)), category: used, title: "Inbox", notes: nil)
        #expect(viewModel.removal(for: used) == .archive)
        #expect(viewModel.removal(for: unused) == .delete)
        #expect(throws: StoreError.categoryHasEntries) { try viewModel.deleteUnusedCategory(used) }
        #expect(store.categories().contains { $0.id == used.id })
    }

    @Test func archiveHidesTheCategoryFromNewEntriesButKeepsItsEntriesAndCanBeRestored() throws {
        let admin = try viewModel.addCategory(name: "Admin", colorHex: "#0A84FF")
        let learning = try viewModel.addCategory(name: "Learning", colorHex: "#30D158")
        let entry = try store.addEntry(span: TimeSpan(start: at(9), end: at(10)), category: admin,
                                       title: "Inbox", notes: nil)
        try viewModel.setArchived(true, for: admin)
        #expect(admin.isArchived)
        #expect(entry.category?.id == admin.id)
        #expect(viewModel.categories.map(\.id) == [admin.id, learning.id], "the list still shows it")
        #expect(viewModel.selectableCategories(keeping: nil).map(\.id) == [learning.id])
        #expect(viewModel.selectableCategories(keeping: admin.id).map(\.id) == [admin.id, learning.id],
                "an entry already in the archived category keeps it selectable")
        #expect(viewModel.defaultCategoryID == learning.id)
        try viewModel.setArchived(false, for: admin)
        #expect(!admin.isArchived)
        #expect(viewModel.defaultCategoryID == admin.id)
    }

    @Test func aDraftWithoutAnyCategorySaysToAddOne() throws {
        #expect(viewModel.defaultCategoryID == nil)
        let editor = EntryEditor(draft: EntryDraft(start: at(9), end: at(10), categoryID: nil))
        guard case .invalid(let error) = viewModel.check(editor) else {
            Issue.record("expected an invalid check")
            return
        }
        #expect(error == .noCategory)
        #expect(error.message == "Add a category first: Categories ⌘3.")
        #expect(throws: StoreError.noCategory) { try viewModel.save(editor) }
    }

    @Test func aDraftWhoseCategoryWasDeletedSaysSo() throws {
        let gone = try viewModel.addCategory(name: "Gone", colorHex: "#0A84FF")
        let editor = EntryEditor(draft: EntryDraft(start: at(9), end: at(10), categoryID: gone.id))
        try viewModel.deleteUnusedCategory(gone)
        guard case .invalid(let error) = viewModel.check(editor) else {
            Issue.record("expected an invalid check")
            return
        }
        #expect(error == .categoryNotFound)
        #expect(error.message == "The category no longer exists. Pick another one.")
    }

    @Test func allArchivedMeansNoDefaultCategory() throws {
        let only = try viewModel.addCategory(name: "Admin", colorHex: "#0A84FF")
        try viewModel.setArchived(true, for: only)
        #expect(viewModel.defaultCategoryID == nil)
    }
}
