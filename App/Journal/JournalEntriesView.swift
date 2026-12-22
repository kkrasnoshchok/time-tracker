import Combine
import SwiftUI
import TimeTrackerCore

struct JournalEntriesView: View {
    @Bindable var journal: JournalViewModel
    let model: AppModel
    let calendar: ReportCalendar
    @Binding var reportRange: Range<Date>?
    @Binding var searchRequest: UUID?
    var isActive = true
    @State private var selection: RowID?
    @State private var period: Period = .day
    @FocusState private var searchFocused: Bool
    @FocusState private var listFocused: Bool
    /// The one open composer; the editor lives here so its draft survives list re-renders.
    @State private var composer: Composer?
    /// Last export or delete failure; cleared by the next attempt (like `{error && <ErrorStrip/>}`).
    @State private var problem: String?
    private let refreshTimer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    private struct RowID: Hashable {
        let day: Date
        let item: JournalTimelineID
    }

    /// Where the composer is drawn: at the top for a new entry, under a gap, or in place of an entry row.
    private enum ComposerAnchor: Equatable {
        case top
        case gap(Range<Date>)
        case entry(day: Date)
    }

    private struct Composer {
        var anchor: ComposerAnchor
        var editor: EntryEditor
    }

    /// "Day" is the day strip's mode (⌃⌥J opens the Journal on today); the others are wider ranges.
    enum Period: String, CaseIterable, Identifiable {
        case day = "Day"
        case all = "All time"
        case today = "Today"
        case week = "7 days"
        case month = "30 days"
        case report = "From Stats"

        var id: String { rawValue }

        var days: Int? {
            switch self {
            case .day, .all, .report: nil
            case .today: 0
            case .week: 6
            case .month: 29
            }
        }
    }

    var body: some View {
        // The inline composer replaces v1's side panel; in day mode the summary card sits on the right (J1).
        VStack(alignment: .leading, spacing: Space.x3) {
            if searchRequest != nil { searchField }
            JournalHeader(
                journal: journal,
                isToday: journal.selectedDay == calendar.dayStart(0, relativeTo: model.now),
                onSelect: selectDay,
                onToday: { selectDay(model.now) }
            )
            HStack(alignment: .top, spacing: Space.x6) {
                entryList.frame(minWidth: 400, maxWidth: .infinity, maxHeight: .infinity)
                if let summary = journal.summary(at: model.now) {
                    DaySummaryCard(summary: summary, timeZone: journal.calendar.timeZone)
                        .padding(.top, Space.x2)
                }
            }
            if let problem {
                ErrorStrip(problem).padding(.horizontal, Space.x3)
            }
        }
        .padding(.top, Space.x3)
        .padding(.horizontal, Space.x6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { TodayKeyHandler(action: isActive ? { selectDay(model.now) } : nil).accessibilityHidden(true) }
        .toolbar { toolbarContent }
        .environment(\.calendar, Calendar(identifier: .gregorian))
        .environment(\.timeZone, calendar.timeZone)
        .onChange(of: calendar.timeZone, initial: true) {
            if reportRange != nil, journal.calendar.timeZone == calendar.timeZone {
                period = .report
            } else {
                if period == .report { period = .day }
                applyPeriod()
            }
        }
        .onChange(of: reportRange) {
            if reportRange != nil { period = .report }
        }
        .onChange(of: period) { applyPeriod() }
        .onChange(of: calendar.dayStart(0, relativeTo: model.now)) {
            journal.discardUndoIfDayChanged()
            applyPeriod()
        }
        .onChange(of: journal.groups) { keepSelectionAfterRegrouping() }
        .onReceive(NotificationCenter.default.publisher(for: AppRouter.journalToday)) { _ in
            selectDay(model.now)
        }
        .onChange(of: model.running?.id) { journal.reload() }
        .onReceive(refreshTimer) { _ in journal.reload() }
        .task(id: journal.readRequest) { await journal.readEntries() }
    }

    /// Each row paints the shared selection in the journal's colors.
    private var entryList: some View {
        ScrollViewReader { proxy in
            List {
                if let composer, isAtTop(composer) {
                    composerView.listRowSeparator(.hidden)
                }
                ForEach(journal.groups, id: \.day) { group in
                    Section {
                        ForEach(timelineRows(in: group)) { item in
                            timelineRow(item, day: group.day)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        }
                    } header: {
                        DayHeader(group: group, now: model.now, calendar: journal.calendar)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .focusable()
            .focused($listFocused)
            .defaultFocus($listFocused, true)
            .focusEffectDisabled()
            .onKeyPress(.upArrow) { moveSelection(by: -1, proxy: proxy) }
            .onKeyPress(.downArrow) { moveSelection(by: 1, proxy: proxy) }
            .onKeyPress(.return) { openSelection() }
            .onKeyPress(KeyEquivalent("n")) { openNew() }
            .onKeyPress(.leftArrow) { moveDay(by: -1) }
            .onKeyPress(.rightArrow) { moveDay(by: 1) }
            .onKeyPress(.delete) { deleteSelection() }
            .overlay {
                if let error = journal.readError {
                    ErrorStrip(error)
                } else if journal.isLoading && journal.groups.isEmpty {
                    ProgressView()
                } else if journal.groups.isEmpty && composer == nil {
                    JournalEmptyState(journal: journal)
                }
            }
        }
    }

    private func timelineRows(in group: JournalDay) -> [JournalTimelineRow] {
        let entries = group.entries.map(JournalTimelineRow.entry)
        guard showsGaps, !group.gaps.isEmpty else { return entries }
        return (entries + group.gaps.map(JournalTimelineRow.gap)).sorted { $0.start > $1.start }
    }

    @ViewBuilder
    private func timelineRow(_ item: JournalTimelineRow, day: Date) -> some View {
        let id = RowID(day: day, item: item.id)
        switch item {
        case .entry(let row):
            if let composer, composer.editor.id == row.id, composerDay(composer) == day {
                composerView.id(id)
            } else {
                EntryRow(
                    row: row, now: model.now, timeZone: journal.calendar.timeZone, isSelected: selection == id,
                    onAddNote: row.needsNote ? { open(row.id, day: day, focus: .note) } : nil
                )
                .id(id)
                .accessibilityIdentifier("entry-\(row.entry.title ?? "")")
                .accessibilityAction { open(row.id, day: day) }
                .onTapGesture { open(row.id, day: day) }
            }
        case .gap(let gap):
            let isComposing = composer?.anchor == .gap(gap)
            VStack(alignment: .leading, spacing: Space.x2) {
                JournalGapRow(gap: gap, isComposing: isComposing, isSelected: selection == id,
                              canLog: composer == nil) { openGap(gap) }
                if isComposing { composerView }
            }
            .id(id)
        }
    }

    /// The open composer, bound to `composer.editor` so the draft is kept across re-renders.
    @ViewBuilder
    private var composerView: some View {
        if let current = composer {
            EntryComposer(
                editor: Binding(
                    get: { composer?.editor ?? current.editor },
                    set: { composer?.editor = $0 }
                ),
                journal: journal,
                now: model.now,
                onClose: closeComposer
            )
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }

    // MARK: Composer

    /// The day row that hosts an entry composer: the clicked half while it is shown, else another half.
    private func composerDay(_ composer: Composer) -> Date? {
        guard case .entry(let day) = composer.anchor else { return nil }
        return journal.groups.day(containing: composer.editor.id, preferring: day)
    }

    /// A new entry, or an anchor that is no longer on screen (filtered out, gap filled elsewhere):
    /// the composer moves to the top instead of closing, so the draft is never lost.
    private func isAtTop(_ composer: Composer) -> Bool {
        switch composer.anchor {
        case .top: true
        case .gap(let gap): !timelineGaps.contains(gap)
        case .entry: composerDay(composer) == nil
        }
    }

    private var showsGaps: Bool { !journal.filter.hidesGaps }

    private var timelineGaps: Set<Range<Date>> {
        showsGaps ? Set(journal.groups.flatMap(\.gaps)) : []
    }

    /// Opens the composer bound to the entry's UUID. While another draft is open, only the same
    /// entry can take it over (the other half of a midnight entry), so no draft is dropped.
    private func open(_ id: UUID, day: Date, focus: EntryEditor.Focus = .title) {
        selection = RowID(day: day, item: .entry(id))
        if let composer, composer.editor.id == id {
            self.composer?.anchor = .entry(day: day)
            return
        }
        guard composer == nil, let editor = journal.editor(for: id, focus: focus) else { return }
        composer = Composer(anchor: .entry(day: day), editor: editor)
    }

    private func openGap(_ gap: Range<Date>) {
        guard composer == nil else { return }
        let draft = EntryDraft(start: gap.lowerBound, end: gap.upperBound, categoryID: journal.defaultCategoryID)
        composer = Composer(anchor: .gap(gap), editor: EntryEditor(draft: draft, gap: gap))
    }

    private func openNew() -> KeyPress.Result {
        guard composer == nil else { return .ignored }
        composer = Composer(anchor: .top, editor: journal.newEntryEditor(now: model.now))
        return .handled
    }

    private func openSelection() -> KeyPress.Result {
        guard let selection, composer == nil else { return .ignored }
        switch selection.item {
        case .entry(let id): open(id, day: selection.day)
        case .gap(let range): openGap(range)
        }
        return .handled
    }

    private func closeComposer(_ saved: TimeEntry?) {
        composer = nil
        if let saved {
            selection = journal.calendar.dayStart(0, relativeTo: saved.start)
                .map { RowID(day: $0, item: .entry(saved.id)) }
        } else if case .entry(let id) = selection?.item, journal.editableEntry(id: id) == nil {
            self.selection = nil
        }
        listFocused = true
    }
}

private extension JournalEntriesView {
    var searchField: some View {
        HStack(spacing: Space.x2) {
            Image(systemName: "magnifyingglass").accessibilityHidden(true)
            TextField("Search titles and notes", text: Binding(get: { journal.filter.text }, set: journal.setSearch))
                .textFieldStyle(.plain)
                .focused($searchFocused)
                .accessibilityIdentifier("journal-search")
            Button("Close search", systemImage: "xmark") { closeSearch() }
                .labelStyle(.iconOnly)
                .buttonStyle(.plain)
        }
        .typeRole(.body)
        .padding(Space.x2)
        .background(Color.surfaceInput, in: RoundedRectangle(cornerRadius: Radius.input))
        .defaultFocus($searchFocused, true, priority: .userInitiated)
        .task(id: searchRequest) {
            searchFocused = false
            await Task.yield()
            if !Task.isCancelled { searchFocused = true }
        }
        .onExitCommand { closeSearch() }
    }

    func closeSearch() {
        searchRequest = nil
        journal.setSearch("")
    }

    @ToolbarContentBuilder
    var toolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            Picker("Period", selection: $period) {
                ForEach(Period.allCases.filter { $0 != .report }) { Text($0.rawValue).tag($0) }
                if let reportRange {
                    let start = calendar.format(reportRange.lowerBound, "MMM d")
                    let end = calendar.format(reportRange.upperBound.addingTimeInterval(-1), "MMM d")
                    Text(start == end ? start : "\(start) – \(end)").tag(Period.report)
                }
            }
            Picker("Category", selection: $journal.filter.category) {
                Text("All categories").tag(UUID?.none)
                ForEach(journal.categories) { Text($0.name).tag(UUID?.some($0.id)) }
            }
            Menu("Export", systemImage: "square.and.arrow.up") {
                Button("Current filter CSV…") {
                    problem = ExportActions.exportCSV(journal.exportRows(), scope: "Current filter")
                }
                Button("All entries CSV…") {
                    problem = ExportActions.exportCSV(journal.exportRows(matching: EntryFilter()), scope: "All entries")
                }
            }
            Button("Search entries", systemImage: "magnifyingglass") { searchRequest = UUID() }
            Button("Add entry", systemImage: "plus") { _ = openNew() }
                .disabled(composer != nil)
        }
    }

    func selectDay(_ day: Date) {
        reportRange = nil
        period = .day
        journal.showDay(day, calendar: calendar)
    }

    func applyPeriod() {
        guard period != .report else { return }
        reportRange = nil
        if period == .day {
            journal.showDay(journal.selectedDay ?? model.now, calendar: calendar)
        } else {
            journal.updatePeriod(daysBefore: period.days, calendar: calendar)
        }
    }
}

/// Day keys and ⌫ (EXPERIENCE.md → Keyboard map): kept out of the main body to stay readable.
extension JournalEntriesView {
    /// ←/→ in day mode; a future day is refused by Core, so the key falls through.
    fileprivate func moveDay(by step: Int) -> KeyPress.Result {
        guard composer == nil, journal.moveDay(by: step) else { return .ignored }
        reportRange = nil
        period = .day
        return .handled
    }

    /// ⌫ deletes the selected entry without asking; the toast offers ⌘Z.
    fileprivate func deleteSelection() -> KeyPress.Result {
        guard composer == nil, case .entry(let id) = selection?.item, let entry = journal.editableEntry(id: id) else {
            return .ignored
        }
        do {
            try journal.delete(entry)
            self.selection = nil
            problem = nil
        } catch {
            problem = error.message
        }
        return .handled
    }

    /// Arrow keys: move through all entries in on-screen order (days flattened).
    fileprivate func moveSelection(by step: Int, proxy: ScrollViewProxy) -> KeyPress.Result {
        let rows = journal.groups.flatMap { group in
            timelineRows(in: group).map { RowID(day: group.day, item: $0.id) }
        }
        guard let next = JournalSelection.next(from: selection, in: rows, step: step) else { return .ignored }
        selection = next
        proxy.scrollTo(next)
        return .handled
    }

    fileprivate func keepSelectionAfterRegrouping() {
        guard let selection else { return }
        let days = journal.groups.filter { group in timelineRows(in: group).contains { $0.id == selection.item } }
        if !days.contains(where: { $0.day == selection.day }), let day = days.first {
            self.selection = RowID(day: day.day, item: selection.item)
        }
    }
}
