import Foundation

/// The fields of an entry, enough to put it back with the same UUID (undo).
struct EntryRecord: Equatable, Sendable {
    var id: UUID
    var start: Date
    var end: Date?
    var categoryID: UUID?
    var activityID: UUID?
    var title: String?
    var notes: String?

    init(_ entry: TimeEntry) {
        id = entry.id
        start = entry.start
        end = entry.end
        categoryID = entry.category?.id
        activityID = entry.activity?.id
        title = entry.title
        notes = entry.notes
    }

    /// `before` where `current` still holds the value of `after`; fields changed since keep `current`.
    static func reverting(_ current: Self, from after: Self, to before: Self) -> Self {
        var result = current
        func revert<Value: Equatable>(_ field: WritableKeyPath<Self, Value>) {
            if current[keyPath: field] == after[keyPath: field] { result[keyPath: field] = before[keyPath: field] }
        }
        revert(\.start)
        revert(\.end)
        revert(\.categoryID)
        revert(\.activityID)
        revert(\.title)
        revert(\.notes)
        return result
    }
}

struct CategoryRecord: Equatable, Sendable {
    let id: UUID
    let name: String
    let colorHex: String
    let sortOrder: Int
    let symbolName: String
    let isArchived: Bool

    init(_ category: EntryCategory) {
        id = category.id
        name = category.name
        colorHex = category.colorHex
        sortOrder = category.sortOrder
        symbolName = category.symbolName
        isArchived = category.isArchived
    }
}

/// One level of Journal undo: the last delete or composer save (EXPERIENCE.md → Undo and overlap).
public struct JournalUndo: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case deleteEntry
        case save
        case deleteCategory
    }

    enum Action: Equatable, Sendable {
        /// Re-insert a deleted entry. `allowing` are entries it already overlapped when it was deleted.
        case recreate(EntryRecord, allowing: Set<UUID>)
        /// Put back the fields a save changed.
        case revert(before: EntryRecord, after: EntryRecord, allowing: Set<UUID>)
        /// Remove an entry the composer created.
        case remove(UUID)
        case recreateCategory(CategoryRecord)
    }

    public let kind: Kind
    let action: Action
    /// The local day the action happened on; the undo clears when the day changes.
    let day: Date
    private let name: String
    private let start: Date?
    private let end: Date?

    init(kind: Kind, action: Action, day: Date, name: String, start: Date? = nil, end: Date? = nil) {
        self.kind = kind
        self.action = action
        self.day = day
        self.name = name
        self.start = start
        self.end = end
    }

    /// Toast text before "· Undo ⌘Z": "Deleted “Inbox” 09:00–09:30".
    public func message(timeZone: TimeZone) -> String {
        let verb = switch kind {
        case .deleteEntry: "Deleted"
        case .save: "Saved"
        case .deleteCategory: "Deleted category"
        }
        guard let start else { return "\(verb) “\(name)”" }
        let until = end.map { EntryConflict.clock($0, timeZone) } ?? "now"
        return "\(verb) “\(name)” \(EntryConflict.clock(start, timeZone))–\(until)"
    }

    static func entryName(_ entry: TimeEntry) -> String {
        entry.title ?? entry.category?.name ?? "Untitled"
    }
}
