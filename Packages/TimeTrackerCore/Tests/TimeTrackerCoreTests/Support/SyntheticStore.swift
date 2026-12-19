import Foundation
import SwiftData
@testable import TimeTrackerCore

/// SplitMix64: a tiny deterministic generator, so a seed always yields the same store (AD-19).
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }

    /// A value in `range`, derived from one `next()` call. `Int.random(in:using:)` is avoided on purpose: Swift may
    /// change its algorithm between versions, which would change every store built from a seed.
    mutating func int(in range: ClosedRange<Int>) -> Int {
        range.lowerBound + Int(next() % UInt64(range.upperBound - range.lowerBound + 1))
    }

    mutating func uuid() -> UUID {
        let high = next(), low = next()
        var bytes = (0..<8).map { UInt8(truncatingIfNeeded: high >> ($0 * 8)) }
            + (0..<8).map { UInt8(truncatingIfNeeded: low >> ($0 * 8)) }
        bytes[6] = (bytes[6] & 0x0F) | 0x40 // version 4
        bytes[8] = (bytes[8] & 0x3F) | 0x80 // RFC 4122 variant
        return NSUUID(uuidBytes: bytes) as UUID
    }
}

/// The 50k-entry synthetic store of AD-19 (E01A-REQ-14). Entries walk back from the injected "now": the newest
/// one is running, the rest are closed, with short gaps, spread over 8 categories and 400 titles (~8 years).
/// It writes the current models through one context in batches; it never calls `Date()` (INV-3).
@MainActor
enum SyntheticStore {
    static let defaultSeed: UInt64 = 0x5EED_2026
    static let perfEntryCount = 50_000
    /// 2026-12-01T00:00:00Z.
    static let referenceNow = Date(timeIntervalSince1970: 1_796_083_200)

    /// Read back from the saved store: entry count, newest and oldest entry UUID.
    struct Summary: Equatable {
        let count: Int
        let firstID: UUID
        let lastID: UUID
    }

    private static let categoryNames = [
        "Работа", "Deep work", "Meetings", "Учёба", "Личное", "Admin", "Sport", "Reading"
    ]
    private static let palette = [
        "#5B6B7A", "#4F7A5A", "#B5725A", "#8E6BA8", "#C49A3A", "#3F7FA3", "#A35151", "#6E6E73"
    ]
    private static let verbs = ["Review", "Write", "Plan", "Fix", "Call", "Read", "Design", "Ревью", "Созвон", "Учить"]

    @discardableResult
    static func build(count: Int, seed: UInt64, time: TimeProvider, into container: ModelContainer) throws -> Summary {
        precondition(count > 0, "a synthetic store needs at least one entry")
        var random = SeededGenerator(seed: seed)
        let context = ModelContext(container)
        context.autosaveEnabled = false

        let categories = categoryNames.enumerated().map { index, name in
            let category = EntryCategory(name: name, colorHex: palette[index], sortOrder: index)
            category.id = random.uuid()
            context.insert(category)
            return category
        }
        let titles = (0..<400).map { "\(verbs[$0 % verbs.count]) item \($0)" }

        let now = time.now()
        var cursor = now
        var activityIDs = SeededGenerator(seed: seed ^ 0x7EF4)
        var activities: [Int: [Int: Activity]] = [:]
        for index in 0..<count {
            let entry: TimeEntry
            if index == 0 {
                entry = TimeEntry(id: random.uuid(), start: now.addingTimeInterval(-20 * 60))
                cursor = entry.start
            } else {
                let gap = TimeInterval(random.int(in: 0...45) * 60)
                let duration = TimeInterval(random.int(in: 5...120) * 60)
                let end = cursor.addingTimeInterval(-gap)
                entry = TimeEntry(id: random.uuid(), start: end.addingTimeInterval(-duration), end: end)
                cursor = entry.start
            }
            let categoryIndex = random.int(in: 0...(categories.count - 1))
            let titleIndex = random.int(in: 0...(titles.count - 1))
            let category = categories[categoryIndex]
            let title = titles[titleIndex]
            let activity: Activity
            if let existing = activities[categoryIndex]?[titleIndex] {
                activity = existing
            } else {
                activity = Activity(name: title, category: category)
                activity.id = activityIDs.uuid()
                context.insert(activity)
                activities[categoryIndex, default: [:]][titleIndex] = activity
            }
            entry.category = category
            entry.title = title
            entry.activity = activity
            if random.int(in: 0...9) == 0 { entry.notes = "Synthetic note \(index)" }
            context.insert(entry)
            if index % 5_000 == 4_999 { try context.save() }
        }
        try context.save()
        return try summary(of: container)
    }

    static func summary(of container: ModelContainer) throws -> Summary {
        let context = ModelContext(container)
        var newest = FetchDescriptor<TimeEntry>(sortBy: [SortDescriptor(\.start, order: .reverse)])
        newest.fetchLimit = 1
        var oldest = FetchDescriptor<TimeEntry>(sortBy: [SortDescriptor(\.start)])
        oldest.fetchLimit = 1
        guard let first = try context.fetch(newest).first, let last = try context.fetch(oldest).first else {
            throw CocoaError(.coderValueNotFound)
        }
        return Summary(count: try context.fetchCount(FetchDescriptor<TimeEntry>()), firstID: first.id, lastID: last.id)
    }
}
