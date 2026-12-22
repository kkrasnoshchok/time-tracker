import Foundation
import SwiftData

// Timer and entry operations. Every method validates first and mutates only if all checks pass.
extension TimeStore {
    // MARK: Timer

    public func runningEntry() -> TimeEntry? {
        var descriptor = FetchDescriptor<TimeEntry>(
            predicate: #Predicate { $0.end == nil },
            sortBy: [SortDescriptor(\.start, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }

    /// Starts or switches timers in one save. A retry with the same ID returns the original entry.
    @discardableResult
    public func startTimer(
        id: UUID = UUID(),
        category: EntryCategory,
        title: String?,
        notes: String? = nil,
        startedAt: Date? = nil,
        allowOverlap: Bool = false
    ) throws(StoreError) -> TimeEntry {
        if let existing = try entry(withID: id) { return existing }
        let (start, running) = try validateStart(startedAt, allowOverlap: allowOverlap)
        let title = cleaned(title)
        let activity: Activity?
        if let title {
            activity = try activityForStart(named: title, category: category)
        } else {
            activity = nil
        }
        return try finishStart(id: id, start: start, running: running, category: category,
                               activity: activity, title: title, notes: notes)
    }

    @discardableResult
    public func startTimer(
        id: UUID, activity: Activity, notes: String? = nil, startedAt: Date? = nil, allowOverlap: Bool = false
    ) throws(StoreError) -> TimeEntry {
        if let existing = try entry(withID: id) { return existing }
        let (start, running) = try validateStart(startedAt, allowOverlap: allowOverlap)
        return try finishStart(id: id, start: start, running: running, category: activity.category,
                               activity: activity, title: activity.name, notes: notes)
    }

    @discardableResult
    public func startTimer(
        id: UUID, newCategoryName: String, colorHex: String, title: String?, notes: String? = nil,
        startedAt: Date? = nil, allowOverlap: Bool = false
    ) throws(StoreError) -> TimeEntry {
        if let existing = try entry(withID: id) { return existing }
        let (start, running) = try validateStart(startedAt, allowOverlap: allowOverlap)
        let category = try makeCategory(name: newCategoryName, colorHex: colorHex)
        context.insert(category)
        let title = cleaned(title)
        let activity = title.map { name -> Activity in
            let draft = Activity(name: NameKey.compact(name), category: category)
            context.insert(draft)
            return draft
        }
        return try finishStart(id: id, start: start, running: running, category: category,
                               activity: activity, title: title, notes: notes)
    }

    private func validateStart(
        _ startedAt: Date?, allowOverlap: Bool
    ) throws(StoreError) -> (Date, TimeEntry?) {
        let now = time.now()
        let start = startedAt ?? now
        guard start <= now else { throw .startInFuture }

        let running = runningEntry()
        if let running, start < running.start { throw .endBeforeStart }
        if !allowOverlap {
            let clashes = conflicts(for: try makeSpan(start: start, end: nil), excluding: running)
            if !clashes.isEmpty { throw .overlap(clashes.map(\.id)) }
        }
        return (start, running)
    }

    private func finishStart(
        id: UUID, start: Date, running: TimeEntry?, category: EntryCategory?, activity: Activity?, title: String?,
        notes: String?
    ) throws(StoreError) -> TimeEntry {
        running?.end = start
        let entry = TimeEntry(
            id: id, start: start, category: category, activity: activity, title: title, notes: cleaned(notes)
        )
        context.insert(entry)
        try save()
        return entry
    }

    func entry(withID id: UUID) throws(StoreError) -> TimeEntry? {
        var descriptor = FetchDescriptor<TimeEntry>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        do {
            return try context.fetch(descriptor).first
        } catch {
            throw .saveFailed(String(describing: error))
        }
    }

    /// Stops the running timer at "now". If the clock went backwards, the end is clamped to the start.
    @discardableResult
    public func stopTimer() throws(StoreError) -> TimeEntry {
        guard let running = runningEntry() else { throw .noRunningTimer }
        running.end = max(time.now(), running.start)
        try save()
        return running
    }

    // MARK: Manual entries

    @discardableResult
    public func addEntry(
        id: UUID = UUID(),
        span: TimeSpan,
        category: EntryCategory,
        title: String?,
        notes: String?,
        allowOverlap: Bool = false
    ) throws(StoreError) -> TimeEntry {
        if let existing = try entry(withID: id) { return existing }
        guard span.end != nil else { throw .missingEnd }
        try validate(span, excluding: nil, allowOverlap: allowOverlap)
        let title = cleaned(title)
        let activity: Activity?
        if let title {
            activity = try activityForStart(named: title, category: category)
        } else {
            activity = nil
        }
        let entry = TimeEntry(
            id: id, start: span.start, end: span.end, category: category, activity: activity,
            title: title, notes: cleaned(notes)
        )
        context.insert(entry)
        try save()
        return entry
    }

    public func update(
        _ entry: TimeEntry,
        span: TimeSpan,
        category: EntryCategory?,
        title: String?,
        notes: String?,
        allowOverlap: Bool = false
    ) throws(StoreError) {
        if span.end == nil, let other = runningEntry(), other !== entry { throw .overlap([other.id]) }
        try validate(span, excluding: entry, allowOverlap: allowOverlap)
        entry.start = span.start
        entry.end = span.end
        entry.category = category
        if entry.activity?.category?.id != category?.id { entry.activity = nil }
        entry.title = cleaned(title)
        entry.notes = cleaned(notes)
        try save()
    }

    /// Edits only the description, e.g. while the timer is still running.
    public func setNotes(_ notes: String?, for entry: TimeEntry) throws(StoreError) {
        entry.notes = cleaned(notes)
        try save()
    }

    public func delete(_ entry: TimeEntry) throws(StoreError) {
        context.delete(entry)
        try save()
    }

    // MARK: Queries

    /// Entries that overlap `[from, to)`, oldest first. A running entry counts as lasting until now.
    public func conflicts(for span: TimeSpan, excluding: TimeEntry?) -> [TimeEntry] {
        let now = time.now()
        let upper = span.end ?? now
        let descriptor = FetchDescriptor<TimeEntry>(
            predicate: #Predicate { $0.start < upper },
            sortBy: [SortDescriptor(\.start)]
        )
        let candidates = (try? context.fetch(descriptor)) ?? []
        return candidates.filter { candidate in
            guard candidate !== excluding, let other = try? TimeSpan(start: candidate.start, end: candidate.end) else {
                return false
            }
            return span.overlaps(other, now: now)
        }
    }

    public func entries(from: Date, to: Date) -> [TimeEntry] {
        let farFuture = Date.distantFuture
        let descriptor = FetchDescriptor<TimeEntry>(
            predicate: #Predicate { $0.start < to && ($0.end ?? farFuture) > from },
            sortBy: [SortDescriptor(\.start)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    public func lastEntry() -> TimeEntry? {
        var descriptor = FetchDescriptor<TimeEntry>(sortBy: [SortDescriptor(\.start, order: .reverse)])
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }

    // MARK: Helpers

    func validateTiming(_ span: TimeSpan) throws(StoreError) {
        let now = time.now()
        guard span.start <= now else { throw .startInFuture }
        if let end = span.end, end > now { throw .endInFuture }
    }

    private func validate(_ span: TimeSpan, excluding entry: TimeEntry?, allowOverlap: Bool) throws(StoreError) {
        try validateTiming(span)
        if !allowOverlap {
            let clashes = conflicts(for: span, excluding: entry)
            if !clashes.isEmpty { throw .overlap(clashes.map(\.id)) }
        }
    }

    private func makeSpan(start: Date, end: Date?) throws(StoreError) -> TimeSpan {
        do {
            return try TimeSpan(start: start, end: end)
        } catch {
            throw .endBeforeStart
        }
    }

    private func cleaned(_ text: String?) -> String? {
        guard let trimmed = text?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}
