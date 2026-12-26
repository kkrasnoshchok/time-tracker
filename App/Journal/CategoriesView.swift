import SwiftUI
import TimeTrackerCore

struct CategoriesView: View {
    let journal: JournalViewModel
    let model: AppModel
    let calendar: ReportCalendar
    @State private var selection: Selection?
    @State private var usage: [UUID: [TimeInterval]]?
    @State private var problem: StoreError?

    private enum Selection: Hashable {
        case category(UUID)
        case new
    }

    private struct UsageRequest: Hashable {
        let month: Range<Date>?
        let timeZone: TimeZone
        let revision: UInt64
        let runningMinute: Int?
    }

    init(journal: JournalViewModel, model: AppModel, calendar: ReportCalendar) {
        self.journal = journal
        self.model = model
        self.calendar = calendar
        _selection = State(initialValue: journal.categories.first.map { .category($0.id) } ?? .new)
    }

    var body: some View {
        let request = UsageRequest(
            month: calendar.range(for: .month, containing: model.now),
            timeZone: calendar.timeZone,
            revision: model.store.revision,
            runningMinute: model.running.map { _ in Int(model.now.timeIntervalSince1970 / 60) }
        )
        VStack(alignment: .leading, spacing: Space.x4) {
            HStack {
                Text("Categories").typeRole(.display).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("New category", systemImage: "plus") {
                    selection = .new
                    problem = nil
                }
                .buttonStyle(.primary)
                .disabled(selection == .new)
            }
            HStack(alignment: .top, spacing: Space.x5) {
                categoryList
                editor.frame(width: 350)
            }
            if let problem { ErrorStrip(EntryProblem.message(problem)) }
        }
        .padding(Space.x5)
        .foregroundStyle(Color.textPrimary)
        .background(Color.surfaceCanvas)
        .task(id: request) { await loadUsage(request) }
    }

    private var categoryList: some View {
        VStack(spacing: Space.x2) {
            HStack {
                Text("Category")
                Spacer()
                Text("This month")
            }
            .typeRole(.micro)
            .foregroundStyle(Color.textSecondary)
            .padding(.horizontal, Space.x2)
            List(selection: $selection) {
                ForEach(journal.categories) { category in
                    CategoryListRow(category: category, daily: usage.map { $0[category.id] ?? [] })
                        .tag(Selection.category(category.id))
                        .listRowBackground(Color.clear)
                }
                .onMove(perform: move)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .overlay {
                if journal.categories.isEmpty {
                    Text("No categories yet.").typeRole(.body).foregroundStyle(Color.textSecondary)
                }
            }
        }
        .card()
    }

    @ViewBuilder private var editor: some View {
        switch selection {
        case .category(let id):
            if let category = journal.categories.first(where: { $0.id == id }) {
                CategoryEditor(
                    category: category, initialColor: category.colorHex,
                    journal: journal, onSaved: { _ in }, onDeleted: { selection = nil }, onCancel: { selection = nil }
                )
                .id(id)
            }
        case .new:
            let tone = CategoryTone.nextFree(usedStoredHexes: journal.categories.map(\.colorHex))
            CategoryEditor(
                category: nil, initialColor: tone.hex, journal: journal,
                onSaved: { selection = .category($0.id) }, onDeleted: {}, onCancel: { selection = nil }
            )
        case nil:
            Text("Select a category to edit it.")
                .typeRole(.body)
                .foregroundStyle(Color.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
        }
    }

    private func move(from source: IndexSet, to destination: Int) {
        var ordered = journal.categories
        ordered.move(fromOffsets: source, toOffset: destination)
        do {
            try journal.reorderCategories(ordered)
            problem = nil
        } catch {
            problem = error
        }
    }

    private func loadUsage(_ request: UsageRequest) async {
        let now = model.now
        guard let month = request.month else { return }
        guard month.lowerBound < now else { usage = [:]; return }
        let store = model.store
        guard let result = try? await store.reader.period(
            from: month.lowerBound, to: now, now: now, revision: request.revision
        ), !Task.isCancelled, store.revision == request.revision else { return }
        let days = (0..<31).compactMap { calendar.dayStart(-$0, relativeTo: month.lowerBound) }
            .filter { $0 <= now && month.contains($0) }
        let indices = Dictionary(uniqueKeysWithValues: days.enumerated().map { ($0.element, $0.offset) })
        let empty = Array(repeating: TimeInterval.zero, count: days.count)
        var totals: [UUID: [TimeInterval]] = [:]
        for day in DayProjection.project(result.values, in: month, calendar: calendar, now: now) {
            guard let index = indices[day.day.lowerBound] else { continue }
            for contribution in day.contributions {
                guard let id = contribution.entry.category?.id else { continue }
                totals[id, default: empty][index] += contribution.duration
            }
        }
        usage = totals
    }
}

private struct CategoryListRow: View {
    let category: EntryCategory
    let daily: [TimeInterval]?

    var body: some View {
        let tone = CategoryTone(storedHex: category.colorHex)
        let color = ColorToken.category(tone).color
        HStack(spacing: Space.x3) {
            Image(systemName: category.symbolName)
                .foregroundStyle(color)
                .frame(width: Space.x8, height: Space.x8)
                .background(color.opacity(0.15), in: RoundedRectangle(cornerRadius: Radius.row))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Space.x1) {
                Text(category.name).typeRole(.bodyEmphasis).lineLimit(1).help(category.name)
                Text(tone.displayName).typeRole(.caption).foregroundStyle(Color.textSecondary)
            }
            if category.isArchived { Badge("Archived") }
            Spacer(minLength: Space.x2)
            sparkline(color: color)
                .frame(width: 88, height: Space.x6)
                .accessibilityHidden(true)
            Text(daily.map { DurationFormat.compact($0.reduce(0, +)) } ?? "–")
                .typeRole(.caption)
                .tabularFigures()
                .frame(width: 76, alignment: .trailing)
            Image(systemName: "chevron.right")
                .typeRole(.micro)
                .foregroundStyle(Color.textTertiary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, Space.x1)
        .frame(minHeight: Space.rowHeight)
    }

    private func sparkline(color: Color) -> some View {
        let values = daily ?? []
        let peak = values.max() ?? 0
        return GeometryReader { proxy in
            if peak > 0 {
                HStack(alignment: .bottom, spacing: Space.x05) {
                    ForEach(values.indices, id: \.self) { index in
                        let value = values[index]
                        RoundedRectangle(cornerRadius: 1)
                            .fill(value > 0 ? color : Color.hairline)
                            .frame(height: max(1, proxy.size.height * value / peak))
                    }
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
            } else {
                Rectangle().fill(Color.hairline)
                    .frame(height: 1)
                    .frame(maxHeight: .infinity, alignment: .bottom)
            }
        }
    }
}
