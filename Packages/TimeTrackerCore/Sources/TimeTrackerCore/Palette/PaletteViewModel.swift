import Foundation
import Observation
import SwiftData

/// One row of the option list. Every row starts something on Return.
public struct PaletteItem: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        /// The parsed line as typed (typed category, known activity or ghost category).
        case start
        /// The first word as a new category with this color.
        case newCategory(colorHex: String)
        /// A known activity whose name starts with the typed title.
        case activity
        /// Empty field: restart a recent activity as a new entry.
        case recent
    }

    public let kind: Kind
    public let draft: PaletteDraft

    public init(kind: Kind, draft: PaletteDraft) {
        self.kind = kind
        self.draft = draft
    }
}

/// The category chip in front of the field: dashed while it is only the default.
public struct PaletteChip: Equatable, Sendable {
    public let category: String
    public let isGhost: Bool

    public init(category: String, isGhost: Bool) {
        self.category = category
        self.isGhost = isGhost
    }
}

public enum PaletteOutcome: Equatable {
    case started
    case blocked(PaletteIssue)
    case failed(StoreError)
    case nothing
}

/// State and actions behind the palette window (E03a S2/S3). The view renders and forwards keys only.
@MainActor
@Observable
public final class PaletteViewModel {
    /// Colors Core hands to new categories; the App maps each to a category slot at render time (OQ-19).
    public nonisolated static let categoryColors = [
        "#0A84FF", "#30D158", "#FF9F0A", "#FF453A", "#BF5AF2", "#64D2FF", "#FFD60A", "#AC8E68"
    ]

    /// First palette color no category uses yet; cycles by count when all are taken.
    public nonisolated static func defaultNewCategoryColor(_ usedHexes: [String]) -> String {
        let used = Set(usedHexes.map { $0.uppercased() })
        return categoryColors.first { !used.contains($0) } ?? categoryColors[usedHexes.count % categoryColors.count]
    }

    public var input: String = "" {
        didSet {
            // SwiftUI's TextField re-assigns the same text on Return; that is not an edit.
            guard input != oldValue else { return }
            failure = nil
            startID = UUID()
            selectedIndex = nil
            reload()
        }
    }
    public private(set) var items: [PaletteItem] = []
    public private(set) var selectedIndex: Int?
    public private(set) var chip: PaletteChip?
    public private(set) var completionSuffix: String?
    /// Active category names in sort order and their stored hexes, fetched once per reload so the view
    /// does not query the store for every row it draws (OKR-2).
    public private(set) var categoryNames: [String] = []
    public private(set) var categoryHexes: [String: String] = [:]
    /// Caller id of the current intent: a retry of the same line cannot create a second entry (AD-10).
    public private(set) var startID = UUID()

    /// The error the action row shows: a failed save, or a rule the line breaks right now.
    public var issue: PaletteIssue? { failure ?? liveIssue }

    /// The action row: the error, or the parse of the selected option before Return.
    public var actionText: String? {
        if let issue { return PaletteText.message(for: issue, now: store.time.now(), timeZone: timeZone) }
        guard !PaletteGrammar.line(input).isBlank, let draft = selectedItem?.draft else { return nil }
        return PaletteText.summary(for: draft, now: store.time.now(), timeZone: timeZone)
    }

    public var earliestHint: String? {
        issue.flatMap { PaletteText.earliestHint(for: $0, timeZone: timeZone) }
    }

    public var selectedItem: PaletteItem? {
        guard let selectedIndex, items.indices.contains(selectedIndex) else { return nil }
        return items[selectedIndex]
    }

    private let store: TimeStore
    private let timeZone: TimeZone
    private let newCategoryColor: @MainActor ([String]) -> String
    private var failure: PaletteIssue?
    private var liveIssue: PaletteIssue?
    private var recents: [PaletteActivityRef] = []
    private var recentsRevision: UInt64?
    private var pendingRecentsRevision: UInt64?

    public init(
        store: TimeStore,
        timeZone: TimeZone = .current,
        newCategoryColor: @escaping @MainActor ([String]) -> String = PaletteViewModel.defaultNewCategoryColor
    ) {
        self.store = store
        self.timeZone = timeZone
        self.newCategoryColor = newCategoryColor
        reload()
    }

    /// Back to a blank palette, e.g. when the window is shown again.
    public func reset() {
        failure = nil
        startID = UUID()
        selectedIndex = nil
        // Clearing the input reloads through `didSet`; reload only when it was already empty.
        // One reload per opening keeps `palette.open` to one newest-entry fetch (OKR-2).
        if input.isEmpty { reload() } else { input = "" }
    }

    /// Recomputes chip, options and the live issue; call when the store changed outside the palette.
    public func reload() {
        let all = store.categories()
        let categories = all.filter { !$0.isArchived }
        let names = categories.map(\.name)
        categoryNames = names
        categoryHexes = Dictionary(all.map { ($0.name, $0.colorHex) }, uniquingKeysWith: { first, _ in first })
        let line = PaletteGrammar.line(input)
        let last = store.lastEntry()
        let ghost = ghostCategory(among: names, last: last)
        completionSuffix = PaletteGrammar.completionSuffix(for: input, among: names)

        if line.isBlank {
            items = recentItems(last: last)
            chip = ghost.map { PaletteChip(category: $0, isGhost: true) }
        } else {
            let activities = activityRefs(for: line)
            let primary = PaletteResolver.primary(line, categories: names, activities: activities, ghost: ghost)
            var list: [PaletteItem] = primary.map { [PaletteItem(kind: .start, draft: $0)] } ?? []
            if let new = PaletteResolver.newCategory(line, categories: names, activities: activities) {
                let color = newCategoryColor(all.map(\.colorHex))
                list.append(PaletteItem(kind: .newCategory(colorHex: color), draft: new))
            }
            list += suggestions(for: line, primary: primary)
            items = list
            chip = (primary.map { PaletteChip(category: $0.category, isGhost: $0.chip == .ghost) })
                ?? ghost.map { PaletteChip(category: $0, isGhost: true) }
        }
        selectedIndex = items.isEmpty ? nil : min(selectedIndex ?? 0, items.count - 1)
        liveIssue = issue(for: line)
    }

    /// Reuses cached recents while opening and refreshes once the field has focus (AD-11).
    public func refreshRecents() async {
        let revision = store.revision
        guard recentsRevision != revision, pendingRecentsRevision != revision else { return }
        pendingRecentsRevision = revision
        defer {
            if pendingRecentsRevision == revision { pendingRecentsRevision = nil }
        }
        guard let result = try? await store.reader.recents(limit: 50, revision: revision),
              !Task.isCancelled, result.revision == store.revision else { return }
        recents = result.values.compactMap { snapshot in
            snapshot.category.map { PaletteActivityRef(name: snapshot.name, category: $0.name) }
        }
        recentsRevision = result.revision
        reload()
    }

    public func moveDown() {
        guard !items.isEmpty else { return }
        selectedIndex = min((selectedIndex ?? -1) + 1, items.count - 1)
    }

    public func moveUp() {
        guard !items.isEmpty else { return }
        selectedIndex = max((selectedIndex ?? 0) - 1, 0)
    }

    /// ⇥: accept the category completion, otherwise fill the selected activity's name.
    public func tab() {
        let names = store.categories().filter { !$0.isArchived }.map(\.name)
        if let completed = PaletteGrammar.completion(for: input, among: names) {
            input = completed
            return
        }
        let line = PaletteGrammar.line(input)
        guard let item = selectedItem, item.kind == .activity, let title = item.draft.title,
              line.shift == nil, line.tooLongShift == nil, line.note == nil else { return }
        input = title
    }

    /// ↩: start the selected option. The start time is fixed now, before anything else (R03).
    @discardableResult
    public func enter() -> PaletteOutcome {
        start(atEarliest: false)
    }

    /// ⌥↩: like ↩, but a start that clashes moves to the earliest free time.
    @discardableResult
    public func enterAtEarliest() -> PaletteOutcome {
        start(atEarliest: true)
    }

    // MARK: Private

    private func start(atEarliest: Bool) -> PaletteOutcome {
        guard let item = selectedItem else { return .nothing }
        let now = store.time.now()
        if let token = PaletteGrammar.line(input).tooLongShift { return .blocked(.shiftTooLong(token)) }
        var start = item.draft.shift.map { now.addingTimeInterval(-$0.seconds) } ?? now
        if let clash = timingIssue(start: start) {
            guard atEarliest, let earliest = clash.earliestStart else { return .blocked(clash) }
            start = earliest
        }
        do throws(StoreError) {
            try perform(item, startedAt: start)
        } catch {
            failure = .saveFailed
            return .failed(error)
        }
        startID = UUID()
        input = ""
        failure = nil
        reload()
        return .started
    }

    private func perform(_ item: PaletteItem, startedAt start: Date) throws(StoreError) {
        let draft = item.draft
        if case .newCategory(let colorHex) = item.kind {
            try store.startTimer(id: startID, newCategoryName: draft.category, colorHex: colorHex,
                                 title: draft.title, notes: draft.note, startedAt: start)
            return
        }
        guard let category = store.categories().first(where: { $0.name == draft.category }) else {
            throw .notFound
        }
        try store.startTimer(id: startID, category: category, title: draft.title, notes: draft.note,
                             startedAt: start)
    }

    private func issue(for line: PaletteLine) -> PaletteIssue? {
        if let token = line.tooLongShift { return .shiftTooLong(token) }
        guard let shift = line.shift, !line.words.isEmpty else { return nil }
        return timingIssue(start: store.time.now().addingTimeInterval(-shift.seconds))
    }

    private func timingIssue(start: Date) -> PaletteIssue? {
        let running = store.runningEntry()
        let runningRef = running.map { PaletteEntryRef(label: label(of: $0), start: $0.start, end: nil) }
        guard let span = try? TimeSpan(start: start, end: nil) else { return nil }
        let finished = store.conflicts(for: span, excluding: running).compactMap { entry in
            entry.end.map { PaletteEntryRef(label: label(of: entry), start: entry.start, end: $0) }
        }
        return PaletteTiming.issue(start: start, running: runningRef, finished: finished)
    }

    private func label(of entry: TimeEntry) -> String {
        entry.title ?? entry.category?.name ?? "the previous entry"
    }

    /// Default category: the most recent entry's, then "Other", then the first category.
    private func ghostCategory(among names: [String], last: TimeEntry?) -> String? {
        if let recent = last?.category, !recent.isArchived { return recent.name }
        return names.first { NameKey.normalize($0) == "other" } ?? names.first
    }

    private func recentItems(last: TimeEntry?) -> [PaletteItem] {
        if !recents.isEmpty {
            return recents.prefix(5).map {
                PaletteItem(kind: .recent, draft: PaletteDraft(category: $0.category, chip: .activity, title: $0.name))
            }
        }
        guard let last, let category = last.category, !category.isArchived else { return [] }
        return [PaletteItem(kind: .recent, draft: PaletteDraft(category: category.name, chip: .activity,
                                                              title: last.title))]
    }

    /// Recents first (most used), then any stored activity with exactly the typed name.
    private func activityRefs(for line: PaletteLine) -> [PaletteActivityRef] {
        let title = line.words.joined(separator: " ")
        guard PaletteResolver.knownActivity(title, among: recents) == nil else { return recents }
        let key = NameKey.normalize(title)
        let descriptor = FetchDescriptor<Activity>(predicate: #Predicate { !$0.isArchived })
        let stored = ((try? store.context.fetch(descriptor)) ?? []).compactMap { activity -> PaletteActivityRef? in
            guard NameKey.normalize(activity.name) == key, let category = activity.category,
                  !category.isArchived else { return nil }
            return PaletteActivityRef(name: activity.name, category: category.name)
        }
        return recents + stored
    }

    /// Known activities whose name starts with the typed title, limited to a typed category.
    private func suggestions(for line: PaletteLine, primary: PaletteDraft?) -> [PaletteItem] {
        let typedCategory = primary?.chip == .typed ? primary?.category : nil
        let typed = typedCategory == nil ? line.words.joined(separator: " ") : (primary?.title ?? "")
        let key = NameKey.normalize(typed)
        let exact = primary.flatMap { $0.chip == .activity ? $0.title.map(NameKey.normalize) : nil }
        let matches = recents.filter { ref in
            let name = NameKey.normalize(ref.name)
            return name.hasPrefix(key) && name != key && name != exact
                && (typedCategory == nil || ref.category == typedCategory)
        }
        return matches.prefix(5).map {
            PaletteItem(kind: .activity, draft: PaletteDraft(category: $0.category, chip: .activity, title: $0.name,
                                                             shift: line.shift, note: line.note))
        }
    }
}
