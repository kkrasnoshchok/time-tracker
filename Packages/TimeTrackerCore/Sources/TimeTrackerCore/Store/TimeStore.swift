import Foundation
import SwiftData

/// The only door to persisted data. UI and view models talk to this, never to SwiftData directly.
@MainActor
public final class TimeStore {
    let container: ModelContainer
    var storeLease: StoreLease?
    public let time: TimeProvider
    public private(set) var revision: UInt64 = 0
    public private(set) lazy var reader = StoreReader(container: container)

    var context: ModelContext { container.mainContext }

    public init(container: ModelContainer, time: TimeProvider) {
        self.container = container
        self.time = time
        container.mainContext.autosaveEnabled = false
    }

    /// `storeURL == nil` gives an in-memory store (tests); a URL gives a persistent file.
    public static func makeContainer(storeURL: URL?) throws -> ModelContainer {
        let configuration = storeURL.map { ModelConfiguration(url: $0, cloudKitDatabase: .none) }
            ?? ModelConfiguration(isStoredInMemoryOnly: true)
        return try ModelContainer(
            for: Schema(versionedSchema: SchemaV2.self),
            configurations: configuration
        )
    }

    public static func inMemory(time: TimeProvider) throws -> TimeStore {
        TimeStore(container: try makeContainer(storeURL: nil), time: time)
    }

    // MARK: Categories

    public func categories() -> [EntryCategory] {
        let descriptor = FetchDescriptor<EntryCategory>(sortBy: [SortDescriptor(\.sortOrder)])
        return (try? context.fetch(descriptor)) ?? []
    }

    @discardableResult
    public func addCategory(
        name: String, colorHex: String, symbolName: String = "circle.fill"
    ) throws(StoreError) -> EntryCategory {
        let category = try makeCategory(name: name, colorHex: colorHex)
        category.symbolName = symbolName
        context.insert(category)
        try save()
        return category
    }

    public func renameCategory(_ category: EntryCategory, to name: String) throws(StoreError) {
        category.name = try validatedName(name, excluding: category)
        try save()
    }

    public func setColor(_ colorHex: String, for category: EntryCategory) throws(StoreError) {
        category.colorHex = colorHex
        try save()
    }

    public func updateCategory(
        _ category: EntryCategory, name: String, colorHex: String, symbolName: String
    ) throws(StoreError) {
        category.name = try validatedName(name, excluding: category)
        category.colorHex = colorHex
        category.symbolName = symbolName
        try save()
    }

    /// Gives categories the order of `ordered`; categories left out keep their relative order after them.
    public func reorderCategories(_ ordered: [EntryCategory]) throws(StoreError) {
        let listed = Set(ordered.map(\.id))
        let rest = categories().filter { !listed.contains($0.id) }
        for (index, category) in (ordered + rest).enumerated() {
            category.sortOrder = index
        }
        try save()
    }

    /// Deletes a category. If it still has entries, they must be moved to another category first.
    public func deleteCategory(
        _ category: EntryCategory,
        movingEntriesTo destination: EntryCategory?
    ) throws(StoreError) {
        let entries = entries(in: category)
        if !entries.isEmpty {
            guard let destination, destination !== category else { throw .categoryHasEntries }
            for entry in entries {
                entry.category = destination
                entry.activity = nil
            }
        }
        context.delete(category)
        try save()
    }

    func entries(in category: EntryCategory) -> [TimeEntry] {
        let id = category.id
        let descriptor = FetchDescriptor<TimeEntry>(predicate: #Predicate { $0.category?.id == id })
        return (try? context.fetch(descriptor)) ?? []
    }

    func entryCount(in category: EntryCategory) -> Int {
        entries(in: category).count
    }

    // MARK: Helpers

    func save() throws(StoreError) {
        do {
            try context.save()
            revision &+= 1
        } catch {
            context.rollback()
            throw .saveFailed(String(describing: error))
        }
    }

    func makeCategory(name: String, colorHex: String) throws(StoreError) -> EntryCategory {
        let cleaned = try validatedName(name, excluding: nil)
        let nextOrder = (categories().map(\.sortOrder).max() ?? -1) + 1
        return EntryCategory(name: cleaned, colorHex: colorHex, sortOrder: nextOrder)
    }

    private func validatedName(_ name: String, excluding: EntryCategory?) throws(StoreError) -> String {
        let cleaned = NameKey.compact(name)
        guard !cleaned.isEmpty else { throw .emptyName }
        let key = NameKey.normalize(cleaned)
        let taken = categories().contains { $0 !== excluding && NameKey.normalize($0.name) == key }
        if taken { throw .duplicateName }
        return cleaned
    }
}
