import Foundation
import SwiftData
@testable import TimeTrackerCore

/// Test-only, deterministic history. Never opens a user's store.
@MainActor
enum RealisticStore {
    static let defaultSeed: UInt64 = 0x5EED_2026

    struct Category: Sendable {
        let name: String
        let color: String
    }

    enum CategorySet: Sendable {
        case lifeAreas, projects

        var categories: [Category] {
            switch self {
            case .lifeAreas:
                [Category(name: "Работа", color: "#5B6B7A"), Category(name: "Учёба", color: "#4F7A5A"),
                 Category(name: "Личное", color: "#B5725A"), Category(name: "Спорт", color: "#3F7FA3")]
            case .projects:
                [Category(name: "Работа", color: "#5B6B7A"), Category(name: "Side projects", color: "#4F7A5A"),
                 Category(name: "Admin", color: "#B5725A"), Category(name: "Health", color: "#3F7FA3")]
            }
        }
    }

    struct Summary: Equatable {
        let count: Int
        let firstID: UUID
        let lastID: UUID
    }

    private static func makeCategories(_ set: CategorySet, random: inout SeededGenerator,
                                       context: ModelContext) -> ([EntryCategory], [Activity]) {
        let categories = set.categories.enumerated().map { index, item in
            let category = EntryCategory(name: item.name, colorHex: item.color, sortOrder: index)
            category.id = random.uuid()
            context.insert(category)
            return category
        }
        let activities = categories.map { category in
            let activity = Activity(name: category.name, category: category)
            activity.id = random.uuid()
            context.insert(activity)
            return activity
        }
        return (categories, activities)
    }

    static func build(months: Int, seed: UInt64, set: CategorySet, timeZone: TimeZone,
                      time: TimeProvider, into container: ModelContainer) throws -> Summary {
        precondition(months > 0)
        var random = SeededGenerator(seed: seed)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let now = time.now()
        guard let from = calendar.date(byAdding: .month, value: -months, to: now) else {
            throw CocoaError(.coderValueNotFound)
        }
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let (categories, activities) = makeCategories(set, random: &random, context: context)
        var day = calendar.startOfDay(for: from)
        let today = calendar.startOfDay(for: now)
        var count = 0
        var firstID: UUID?
        let titles = ["Deep work", "Planning", "Review", "Meeting", "Learning", "Admin", "Exercise"]
        while day < today {
            let weekday = calendar.component(.weekday, from: day)
            if weekday != 1, let start = calendar.date(bySettingHour: 8, minute: 30, second: 0, of: day) {
                var cursor = start
                let sessions = weekday == 7 ? 8 : 13
                for index in 0..<sessions {
                    let categoryIndex = index == 0 ? 0 : (index + random.int(in: 0...3)) % categories.count
                    let duration = TimeInterval(random.int(in: 25...45) * 60)
                    let end = cursor.addingTimeInterval(duration)
                    let entry = TimeEntry(id: random.uuid(), start: cursor, end: end)
                    entry.category = categories[categoryIndex]
                    entry.activity = activities[categoryIndex]
                    entry.title = titles[(index + random.int(in: 0...6)) % titles.count]
                    context.insert(entry)
                    if firstID == nil { firstID = entry.id }
                    count += 1
                    cursor = end.addingTimeInterval(TimeInterval(random.int(in: 2...12) * 60))
                }
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day), next > day else { break }
            day = next
        }
        let running = TimeEntry(id: random.uuid(), start: now.addingTimeInterval(-60))
        running.category = categories[0]
        running.activity = activities[0]
        running.title = "Planning"
        context.insert(running)
        count += 1
        try context.save()
        return Summary(count: count, firstID: firstID ?? running.id, lastID: running.id)
    }
}
