import Foundation
import SwiftData

@MainActor
enum ActivityBackfill {
    private struct Key: Hashable {
        let categoryID: UUID?
        let name: String
    }

    static func run(in context: ModelContext) throws {
        var activities: [Key: SchemaV2.Activity] = [:]
        for activity in try context.fetch(FetchDescriptor<SchemaV2.Activity>()) {
            let key = Key(categoryID: activity.category?.id, name: NameKey.normalize(activity.name))
            guard activities.updateValue(activity, forKey: key) == nil else {
                throw UpgradeError.duplicateActivity
            }
        }

        let entries = try context.fetch(FetchDescriptor<SchemaV2.TimeEntry>()).sorted {
            if $0.start != $1.start { return $0.start < $1.start }
            return $0.id.uuidString < $1.id.uuidString
        }
        for entry in entries where entry.activity == nil {
            guard let title = entry.title else { continue }
            let key = Key(categoryID: entry.category?.id, name: NameKey.normalize(title))
            guard !key.name.isEmpty else { continue }
            if let activity = activities[key] {
                entry.activity = activity
            } else {
                let activity = SchemaV2.Activity(name: NameKey.compact(title), category: entry.category)
                context.insert(activity)
                activities[key] = activity
                entry.activity = activity
            }
        }
        if context.hasChanges { try context.save() }
    }
}
