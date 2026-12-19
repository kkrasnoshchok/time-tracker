import Combine
import SwiftUI
import TimeTrackerCore

struct JournalEntriesView: View {
    @Bindable var journal: JournalViewModel
    let model: AppModel
    @State private var selection: UUID?
    @State private var period: Period = .all
    @State private var showingAddSheet = false
    /// Last export failure; cleared by the next export attempt (like `{error && <ErrorStrip/>}`).
    @State private var exportProblem: String?
    private let refreshTimer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    enum Period: String, CaseIterable, Identifiable {
        case all = "All time"
        case today = "Today"
        case week = "7 days"
        case month = "30 days"

        var id: String { rawValue }

        var days: Int? {
            switch self {
            case .all: nil
            case .today: 0
            case .week: 6
            case .month: 29
            }
        }
    }

    private static let detailWidth: CGFloat = 400

    private var selectedEntry: TimeEntry? {
        guard let selection, journal.groups.contains(where: { $0.entries.contains { $0.id == selection } })
        else { return nil }
        return journal.editableEntry(id: selection)
    }

    var body: some View {
        // Fixed-width detail pane: the list takes the rest, so its width depends
        // only on the window, never on what the detail pane contains.
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                entryList.frame(minWidth: 400, maxWidth: .infinity, maxHeight: .infinity)
                Divider()
                detail.frame(width: Self.detailWidth).frame(maxHeight: .infinity)
            }
            if let exportProblem {
                ErrorStrip(exportProblem).padding(Space.x3)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .searchable(text: $journal.filter.text, prompt: "Search titles and notes")
        .toolbar { toolbarContent }
        .sheet(isPresented: $showingAddSheet) {
            AddEntrySheet(journal: journal, now: model.now) { selection = $0.id }
        }
        .onChange(of: period) { applyPeriod() }
        .onChange(of: model.running?.id) { journal.reload() }
        .onReceive(refreshTimer) { _ in journal.reload() }
        .task(id: journal.readRequest) { await journal.readEntries() }
    }

    /// Selection is drawn and handled by us, not by `List(selection:)`: the native
    /// macOS highlight is the system blue and cannot be restyled. A tap sets
    /// `selection`, the arrow keys move it, and each row paints its own state
    /// (like a controlled component in React instead of a native <select>).
    private var entryList: some View {
        ScrollViewReader { proxy in
            List {
                ForEach(journal.groups, id: \.day) { group in
                    Section {
                        ForEach(group.entries) { entry in
                            EntryRow(entry: entry, now: model.now, isSelected: selection == entry.id)
                                .id(entry.id)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .onTapGesture { selection = entry.id }
                        }
                    } header: {
                        DayHeader(group: group, now: model.now)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .focusable()
            .focusEffectDisabled()
            .onKeyPress(.upArrow) { moveSelection(by: -1, proxy: proxy) }
            .onKeyPress(.downArrow) { moveSelection(by: 1, proxy: proxy) }
            .overlay {
                if let error = journal.readError {
                    ErrorStrip(error)
                } else if journal.isLoading && journal.groups.isEmpty {
                    ProgressView()
                } else if journal.groups.isEmpty {
                    Text(journal.filter == EntryFilter() ? "No entries yet." : "No entries match.")
                        .typeRole(.body)
                        .foregroundStyle(Color.textSecondary)
                }
            }
        }
    }

    @ViewBuilder
    private var detail: some View {
        if let entry = selectedEntry {
            EntryDetailView(journal: journal, entry: entry) { selection = nil }
                .id(entry.id)
        } else {
            ContentUnavailableView("Select an entry", systemImage: "square.and.pencil")
        }
    }

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            Picker("Period", selection: $period) {
                ForEach(Period.allCases) { Text($0.rawValue).tag($0) }
            }
            Picker("Category", selection: $journal.filter.category) {
                Text("All categories").tag(UUID?.none)
                ForEach(journal.categories) { Text($0.name).tag(UUID?.some($0.id)) }
            }
            Menu("Export", systemImage: "square.and.arrow.up") {
                Button("CSV…") { exportProblem = ExportActions.exportCSV(journal.exportRows()) }
            }
            Button("Add entry", systemImage: "plus") { showingAddSheet = true }
        }
    }

    /// Arrow keys: move through all entries in on-screen order (days flattened).
    private func moveSelection(by step: Int, proxy: ScrollViewProxy) -> KeyPress.Result {
        let ids = journal.groups.flatMap(\.entries).map(\.id)
        guard let next = JournalSelection.next(from: selection, in: ids, step: step) else { return .ignored }
        selection = next
        proxy.scrollTo(next)
        return .handled
    }

    private func applyPeriod() {
        guard let days = period.days else {
            journal.filter.from = nil
            journal.filter.to = nil
            return
        }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: model.now)
        journal.filter.from = calendar.date(byAdding: .day, value: -days, to: today)
        journal.filter.to = nil
    }
}
