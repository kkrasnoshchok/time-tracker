import Foundation
import SwiftData

extension TimeStore {
    @discardableResult
    public func addActivity(name: String, category: EntryCategory?) throws(StoreError) -> Activity {
        let compact = NameKey.compact(name)
        guard !compact.isEmpty else { throw .emptyName }
        guard try matchingActivity(name: compact, category: category) == nil else { throw .duplicateName }
        let activity = insertActivity(name: compact, category: category)
        try save()
        return activity
    }

    public func renameActivity(_ activity: Activity, to name: String) throws(StoreError) {
        let compact = NameKey.compact(name)
        guard !compact.isEmpty else { throw .emptyName }
        if let other = try matchingActivity(name: compact, category: activity.category), other.id != activity.id {
            throw .duplicateName
        }
        activity.name = compact
        try save()
    }

    func activityForStart(named name: String, category: EntryCategory) throws(StoreError) -> Activity {
        try matchingActivity(name: name, category: category)
            ?? insertActivity(name: NameKey.compact(name), category: category)
    }

    private func insertActivity(name: String, category: EntryCategory?) -> Activity {
        let activity = Activity(name: name, category: category)
        context.insert(activity)
        return activity
    }

    private func matchingActivity(name: String, category: EntryCategory?) throws(StoreError) -> Activity? {
        let key = NameKey.normalize(name)
        let categoryID = category?.id
        let descriptor = FetchDescriptor<Activity>(predicate: #Predicate { $0.category?.id == categoryID })
        do {
            return try context.fetch(descriptor).first { NameKey.normalize($0.name) == key }
        } catch {
            throw .saveFailed(String(describing: error))
        }
    }
}
