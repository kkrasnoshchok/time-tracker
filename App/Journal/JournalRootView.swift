import SwiftUI
import TimeTrackerCore

struct JournalRootView: View {
    let model: AppModel
    let zoneIdentifier: String
    @State private var systemTimeZone = TimeZone.current
    @State private var journal: JournalViewModel
    @State private var stats: StatsViewModel
    @State private var tab: Section = .entries
    @State private var reportRange: Range<Date>?
    @State private var searchRequest: UUID?

    fileprivate enum Section { case entries, stats, categories }

    init(model: AppModel, zoneIdentifier: String) {
        self.model = model
        self.zoneIdentifier = zoneIdentifier
        let calendar = ReportTimeZone.calendar(for: zoneIdentifier)
        _journal = State(initialValue: JournalViewModel(store: model.store, calendar: calendar))
        _stats = State(initialValue: StatsViewModel(store: model.store, calendar: calendar))
        #if DEBUG
        if PerfHarness.statsRuns != nil { _tab = State(initialValue: .stats) }
        #endif
    }

    var body: some View {
        let calendar = ReportTimeZone.calendar(for: zoneIdentifier, system: systemTimeZone)
        TabView(selection: $tab) {
            Tab("Entries", systemImage: "list.bullet", value: Section.entries) {
                JournalEntriesView(
                    journal: journal, model: model, calendar: calendar,
                    reportRange: $reportRange, searchRequest: $searchRequest, isActive: tab == .entries
                )
            }
            Tab("Stats", systemImage: "chart.bar", value: Section.stats) {
                StatsView(stats: stats, model: model) { range, category in
                    reportRange = range
                    journal.showReport(range, category: category, calendar: calendar)
                    tab = .entries
                }
            }
            Tab("Categories", systemImage: "tag", value: Section.categories) {
                CategoriesView(journal: journal, model: model, calendar: calendar)
            }
        }
        .focusedSceneValue(\.journalTab, $tab)
        .focusedSceneValue(\.journalSearch, $searchRequest)
        .frame(minWidth: 900, minHeight: 560)
        .undoToast(journal: journal)
        .onChange(of: calendar.timeZone, initial: true) { stats.setCalendar(calendar) }
        .onReceive(NotificationCenter.default.publisher(for: AppRouter.journalToday)) { _ in
            tab = .entries
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)) { _ in
            systemTimeZone = .current
        }
    }
}

extension FocusedValues {
    @Entry fileprivate var journalTab: Binding<JournalRootView.Section>?
    @Entry fileprivate var journalSearch: Binding<UUID?>?
}

struct JournalTabCommands: Commands {
    @FocusedValue(\.journalTab) private var tab
    @FocusedValue(\.journalSearch) private var search

    var body: some Commands {
        CommandGroup(after: .toolbar) {
            Button("Entries") { tab?.wrappedValue = .entries }.keyboardShortcut("1").disabled(tab == nil)
            Button("Stats") { tab?.wrappedValue = .stats }.keyboardShortcut("2").disabled(tab == nil)
            Button("Categories") { tab?.wrappedValue = .categories }.keyboardShortcut("3").disabled(tab == nil)
            Button("Search Entries") { search?.wrappedValue = UUID() }
                .keyboardShortcut("f")
                .disabled(tab?.wrappedValue != .entries)
        }
    }
}
