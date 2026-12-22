import Foundation
import SwiftData

public struct CategorySnapshot: Sendable, Equatable, Identifiable {
    public let id: UUID
    public let name: String
    public let colorHex: String
    public let symbolName: String
    public let isArchived: Bool

    init(_ category: EntryCategory) {
        id = category.id
        name = category.name
        colorHex = category.colorHex
        symbolName = category.symbolName
        isArchived = category.isArchived
    }
}

public struct ActivitySnapshot: Sendable, Equatable, Identifiable {
    public let id: UUID
    public let name: String
    public let category: CategorySnapshot?
    public let useCount: Int
    public let latestStart: Date
}

public struct EntrySnapshot: Sendable, Equatable, Identifiable {
    public let id: UUID
    public let start: Date
    public let end: Date?
    public let category: CategorySnapshot?
    public let activityID: UUID?
    public let title: String?
    public let notes: String?
    public let durationSeconds: Int

    init(_ entry: TimeEntry, now: Date) {
        id = entry.id
        start = entry.start
        end = entry.end
        category = entry.category.map(CategorySnapshot.init)
        activityID = entry.activity?.id
        title = entry.title
        notes = entry.notes
        durationSeconds = Int(max(0, (end ?? now).timeIntervalSince(start)))
    }
}

public struct StoreRead<Value: Sendable>: Sendable {
    public let revision: UInt64
    public let values: [Value]
}

/// A serialized background queue whose SwiftData contexts never leave the read operation.
public final class StoreReader: Sendable {
    private let queue = DispatchQueue(label: "dev.hesoyam.TimeTracker.reader", qos: .userInitiated)
    private let container: ModelContainer

    init(container: ModelContainer) {
        self.container = container
    }

    public func period(from: Date, to: Date, now: Date, revision: UInt64) async throws -> StoreRead<EntrySnapshot> {
        try await read { context in
            let descriptor = FetchDescriptor<TimeEntry>(
                predicate: #Predicate { $0.start < to && ($0.end ?? now) > from },
                sortBy: [SortDescriptor(\.start)]
            )
            let rows = try context.fetch(descriptor)
            return StoreRead(revision: revision, values: rows.map { EntrySnapshot($0, now: now) })
        }
    }

    func journal(
        filter: EntryFilter, calendar: ReportCalendar, now: Date, revision: UInt64
    ) async throws -> StoreRead<JournalDay> {
        guard let period = filter.period else { return StoreRead(revision: revision, values: []) }
        let from = period.lowerBound
        let to = period.upperBound
        return try await read { context in
            var descriptor = FetchDescriptor<TimeEntry>(predicate: #Predicate {
                $0.start < to && (($0.end ?? now) > from || $0.start >= from || ($0.end == nil && now == from))
            })
            descriptor.relationshipKeyPathsForPrefetching = [\.category]
            let entries = try context.fetch(descriptor)
                .map { EntrySnapshot($0, now: now) }
                .filter(filter.matchesDetails)
            let groups = JournalDay.group(
                entries, in: period, calendar: calendar, now: now, showGaps: !filter.hidesGaps
            )
            return StoreRead(revision: revision, values: groups)
        }
    }

    public func recents(limit: Int, revision: UInt64) async throws -> StoreRead<ActivitySnapshot> {
        try await read { context in
            var descriptor = FetchDescriptor<Activity>(predicate: #Predicate { !$0.isArchived })
            descriptor.relationshipKeyPathsForPrefetching = [\.entries, \.category]
            let ranked = Self.rank(try context.fetch(descriptor))
            return StoreRead(revision: revision, values: Array(ranked.prefix(max(0, limit))))
        }
    }

    func read<Value: Sendable>(_ operation: @escaping @Sendable (ModelContext) throws -> Value) async throws -> Value {
        try Task.checkCancellation()
        return try await withCheckedThrowingContinuation { continuation in
            queue.async { [container] in
                continuation.resume(with: Result { try operation(ModelContext(container)) })
            }
        }
    }

    private static func rank(_ activities: [Activity]) -> [ActivitySnapshot] {
        activities.compactMap { activity -> ActivitySnapshot? in
            let entries = activity.entries ?? []
            guard activity.category?.isArchived != true, let latest = entries.lazy.map(\.start).max() else {
                return nil
            }
            return ActivitySnapshot(
                id: activity.id, name: activity.name, category: activity.category.map(CategorySnapshot.init),
                useCount: entries.count, latestStart: latest
            )
        }.sorted { first, second in
            if first.useCount != second.useCount { return first.useCount > second.useCount }
            if first.latestStart != second.latestStart { return first.latestStart > second.latestStart }
            if first.name != second.name { return first.name < second.name }
            return first.id.uuidString < second.id.uuidString
        }
    }
}
