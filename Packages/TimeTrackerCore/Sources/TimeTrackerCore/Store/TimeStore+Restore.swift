import Foundation
import SwiftData

/// Undo support: put an entry or a category back exactly as it was, with the same UUID.
extension TimeStore {
    /// Re-creates `record`, or (with `after`) reverts the fields a save changed on the existing entry.
    /// Overlaps are refused, except with entries in `allowing` (a historical overlap that already existed).
    func restore(_ record: EntryRecord, after: EntryRecord?, allowing: Set<UUID>) throws(StoreError) {
        let existing = try entry(withID: record.id)
        let target = if let existing, let after {
            EntryRecord.reverting(EntryRecord(existing), from: after, to: record)
        } else {
            record
        }
        let category = try target.categoryID.map { id throws(StoreError) in
            guard let found = categories().first(where: { $0.id == id }) else { throw .categoryNotFound }
            return found
        }
        let span: TimeSpan
        do {
            span = try TimeSpan(start: target.start, end: target.end)
        } catch {
            throw .endBeforeStart
        }
        if span.end == nil, let other = runningEntry(), other.id != record.id { throw .overlap([other.id]) }
        let clashes = conflicts(for: span, excluding: existing).map(\.id).filter { !allowing.contains($0) }
        if !clashes.isEmpty { throw .overlap(clashes) }

        let activity = target.activityID.flatMap(activity(withID:)).flatMap { activity in
            activity.category?.id == category?.id ? activity : nil
        }
        let entry = existing ?? TimeEntry(id: record.id, start: span.start)
        if existing == nil { context.insert(entry) }
        entry.start = span.start
        entry.end = span.end
        entry.category = category
        entry.activity = activity
        entry.title = target.title
        entry.notes = target.notes
        try save()
    }

    func restoreCategory(_ record: CategoryRecord) throws(StoreError) {
        let existing = categories()
        guard !existing.contains(where: { $0.id == record.id }) else { return }
        let key = NameKey.normalize(record.name)
        if existing.contains(where: { NameKey.normalize($0.name) == key }) { throw .duplicateName }
        let category = EntryCategory(name: record.name, colorHex: record.colorHex, sortOrder: record.sortOrder)
        category.id = record.id
        category.symbolName = record.symbolName
        category.isArchived = record.isArchived
        context.insert(category)
        try save()
    }

    public func setArchived(_ archived: Bool, for category: EntryCategory) throws(StoreError) {
        category.isArchived = archived
        try save()
    }

    private func activity(withID id: UUID) -> Activity? {
        var descriptor = FetchDescriptor<Activity>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }
}
