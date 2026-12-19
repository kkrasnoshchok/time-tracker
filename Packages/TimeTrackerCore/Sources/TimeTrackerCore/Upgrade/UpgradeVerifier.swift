import Foundation
import SwiftData

struct UpgradeRecords {
    struct Category: Equatable {
        let id: UUID
        let name: String
        let colorHex: String
        let sortOrder: Int
    }

    struct Entry: Equatable {
        let id: UUID
        let start: Date
        let end: Date?
        let categoryID: UUID?
        let title: String?
        let notes: String?
    }

    let categories: [Category]
    let entries: [Entry]

    static func v1(_ context: ModelContext) throws -> Self {
        let categories = try context.fetch(FetchDescriptor<SchemaV1.EntryCategory>())
        let entries = try context.fetch(FetchDescriptor<SchemaV1.TimeEntry>())
        return Self(
            categories: categories.map { Category(id: $0.id, name: $0.name, colorHex: $0.colorHex,
                                                  sortOrder: $0.sortOrder) },
            entries: entries.map { Entry(id: $0.id, start: $0.start, end: $0.end, categoryID: $0.category?.id,
                                         title: $0.title, notes: $0.notes) }
        )
    }

    static func v2(_ context: ModelContext) throws -> Self {
        let categories = try context.fetch(FetchDescriptor<SchemaV2.EntryCategory>())
        let entries = try context.fetch(FetchDescriptor<SchemaV2.TimeEntry>())
        return Self(
            categories: categories.map { Category(id: $0.id, name: $0.name, colorHex: $0.colorHex,
                                                  sortOrder: $0.sortOrder) },
            entries: entries.map { Entry(id: $0.id, start: $0.start, end: $0.end, categoryID: $0.category?.id,
                                         title: $0.title, notes: $0.notes) }
        )
    }
}

struct UpgradeDiff: Equatable, Sendable {
    var countDiffs = 0
    var uuidDiffs: Set<UUID> = []
    var fieldDiffs: Set<UUID> = []
    var linkDiffs: Set<UUID> = []

    var isEmpty: Bool { countDiffs == 0 && uuidDiffs.isEmpty && fieldDiffs.isEmpty && linkDiffs.isEmpty }
}

enum UpgradeVerifier {
    static func compare(_ before: UpgradeRecords, _ after: UpgradeRecords) -> UpgradeDiff {
        var diff = UpgradeDiff()
        if before.entries.count != after.entries.count { diff.countDiffs += 1 }
        if before.categories.count != after.categories.count { diff.countDiffs += 1 }
        let oldCategories = Dictionary(grouping: before.categories, by: \.id)
        let newCategories = Dictionary(grouping: after.categories, by: \.id)
        diff.uuidDiffs = Set(oldCategories.keys).symmetricDifference(newCategories.keys)
        let sharedCategories = Set(oldCategories.keys).intersection(newCategories.keys)
        for id in sharedCategories where oldCategories[id] != newCategories[id] {
            diff.fieldDiffs.insert(id)
        }

        let oldEntries = Dictionary(grouping: before.entries, by: \.id)
        let newEntries = Dictionary(grouping: after.entries, by: \.id)
        diff.uuidDiffs.formUnion(Set(oldEntries.keys).symmetricDifference(newEntries.keys))
        for id in Set(oldEntries.keys).intersection(newEntries.keys) {
            guard let old = oldEntries[id], let new = newEntries[id], old.count == 1, new.count == 1,
                  let first = old.first, let second = new.first else {
                diff.uuidDiffs.insert(id)
                continue
            }
            if first.categoryID != second.categoryID { diff.linkDiffs.insert(id) }
            if first.start != second.start || first.end != second.end
                || first.title != second.title || first.notes != second.notes {
                diff.fieldDiffs.insert(id)
            }
        }
        return diff
    }
}
