import SwiftUI
import TimeTrackerCore

/// Mockup S1: the chart card carries the hero (total, comparison, progress) above the bars, with
/// a 290 pt "By category" column beside it. Table mode keeps the hero and swaps the bars for tables.
struct StatsBreakdown<Hero: View>: View {
    let comparison: StatsComparison
    let calendar: ReportCalendar
    let now: Date
    let showsTable: Bool
    let openJournal: (Range<Date>, UUID?) -> Void
    let onToggleTable: () -> Void
    @ViewBuilder let hero: () -> Hero

    private var hasData: Bool { comparison.selected.total > 0 || (showsTable && comparison.previous.total > 0) }

    var body: some View {
        if showsTable {
            VStack(alignment: .leading, spacing: Space.x4) {
                VStack(alignment: .leading, spacing: Space.x4) {
                    hero()
                    if hasData { tableToggle }
                }
                .card()
                if hasData {
                    categoryTable
                    dayTable
                }
            }
        } else {
            HStack(alignment: .top, spacing: Space.x6) {
                VStack(alignment: .leading, spacing: Space.x5) {
                    hero()
                    if hasData {
                        chart
                        tableToggle
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()
                if hasData {
                    categories.frame(width: 290)
                }
            }
        }
    }

    private var tableToggle: some View {
        HStack {
            Spacer()
            Button(action: onToggleTable) {
                HStack(spacing: Space.x2) {
                    Text(showsTable ? "Show as chart" : "Show as table")
                    KeyHint(keys: "T")
                }
            }
            .buttonStyle(.text)
        }
    }

    private var chart: some View {
        let days = comparison.selected.dailyTotals(calendar: calendar)
        let maximum = max(days.map(\.total).max() ?? 0, 60)
        let barHeight: CGFloat = 200
        return HStack(alignment: .bottom, spacing: Space.x3) {
            VStack(alignment: .trailing) {
                Text(DurationFormat.compact(maximum))
                Spacer()
                Text(DurationFormat.compact(maximum / 2))
                Spacer()
                Text("0")
            }
            .typeRole(.micro)
            .foregroundStyle(Color.textTertiary)
            .frame(height: barHeight)
            .padding(.bottom, 26)
            .accessibilityHidden(true)
            ForEach(days) { day in
                Button {
                    openJournal(day.range, nil)
                } label: {
                    VStack(spacing: Space.x2) {
                        bar(day, isFuture: day.id > now, maximum: maximum, height: barHeight)
                        Text(calendar.format(day.id, days.count > 7 ? "d" : "EEE"))
                            .typeRole(days.count > 7 ? .micro : .caption)
                            .fontWeight(.medium)
                            .foregroundStyle(day.range.contains(now) ? Color.accentText : Color.textTertiary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.row)
                .disabled(day.id > now)
                .accessibilityLabel(calendar.format(day.id, "EEEE, MMM d"))
                .accessibilityValue(DurationFormat.short(day.total))
                .help("\(calendar.format(day.id, "MMM d")) · \(DurationFormat.compact(day.total))")
            }
        }
    }

    /// Stacked segments with 2 pt gaps and a top-only radius; future days are a dashed outline.
    @ViewBuilder
    private func bar(_ day: StatsComparison.DailyTotal, isFuture: Bool, maximum: TimeInterval, height: CGFloat)
        -> some View {
        let top = UnevenRoundedRectangle(topLeadingRadius: 3, topTrailingRadius: 3, style: .continuous)
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            if isFuture {
                top.strokeBorder(Color.borderGhost, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .frame(height: height)
            } else {
                VStack(spacing: Space.x05) {
                    ForEach(day.categories) { category in
                        Rectangle()
                            .fill(color(category))
                            .frame(height: max(1, height * category.total / maximum))
                    }
                }
                .clipShape(top)
            }
            Rectangle().fill(Color.hairline).frame(height: 1)
        }
        .frame(height: height + 1)
    }

    private var categories: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("By category")
                .typeRole(.micro)
                .textCase(.uppercase)
                .foregroundStyle(Color.textTertiary)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, Space.x2)
            ForEach(comparison.selected.categoryTotals) { category in
                HStack(spacing: Space.x2) {
                    categoryButton(category)
                    Spacer(minLength: 0)
                    seconds(category.total)
                    Text((category.total / comparison.selected.total).formatted(.percent.precision(.fractionLength(0))))
                        .typeRole(.caption)
                        .foregroundStyle(Color.textTertiary)
                        .tabularFigures()
                        .frame(width: 40, alignment: .trailing)
                }
                .padding(.vertical, Space.x2)
                .overlay(alignment: .bottom) { Rectangle().fill(Color.hairline).frame(height: 1) }
            }
            Text("Click a category to open the Journal with this period and that filter.")
                .typeRole(.caption)
                .foregroundStyle(Color.textTertiary)
                .padding(.top, Space.x3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var categoryTable: some View {
        let selected = comparison.selected.categoryTotals
        let previous = comparison.previous.categoryTotals
        let rows = selected + previous.filter { row in !selected.contains { $0.id == row.id } }
        return Grid(alignment: .leading, horizontalSpacing: Space.x6, verticalSpacing: Space.x2) {
            GridRow {
                heading("Category")
                heading("Selected period")
                heading("Previous period")
                heading("Change")
            }
            ForEach(rows) { row in
                let current = selected.first { $0.id == row.id }?.total ?? 0
                let baseline = previous.first { $0.id == row.id }?.total ?? 0
                GridRow {
                    categoryButton(row)
                    seconds(current)
                    seconds(baseline)
                    seconds(abs(current - baseline), prefix: current < baseline ? "−" : current > baseline ? "+" : "")
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var dayTable: some View {
        Grid(alignment: .leading, horizontalSpacing: Space.x6, verticalSpacing: Space.x2) {
            GridRow {
                heading("Day")
                heading("Recorded")
            }
            ForEach(comparison.selected.dailyTotals(calendar: calendar)) { day in
                GridRow {
                    Button(calendar.format(day.id, "EEEE, MMM d")) { openJournal(day.range, nil) }
                        .buttonStyle(.text)
                        .disabled(day.id > now)
                    seconds(day.total)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func categoryButton(_ category: StatsComparison.CategoryTotal) -> some View {
        Button {
            if let id = category.id { openJournal(comparison.selected.range, id) }
        } label: {
            CategoryToken(name: category.category?.name ?? "Uncategorized",
                          storedHex: category.category?.colorHex ?? "")
        }
        .buttonStyle(.row)
        .accessibilityLabel(category.category?.name ?? "Uncategorized")
        .accessibilityIdentifier("stats-category-\(category.category?.name ?? "")")
        .disabled(category.id == nil)
    }

    private func color(_ category: StatsComparison.CategoryTotal) -> Color {
        let tone = category.category.map { CategoryTone(storedHex: $0.colorHex) } ?? .graphite
        return ColorToken.category(tone).color
    }

    private func heading(_ title: String) -> some View {
        Text(title)
            .typeRole(.micro)
            .textCase(.uppercase)
            .foregroundStyle(Color.textTertiary)
            .accessibilityAddTraits(.isHeader)
    }

    private func seconds(_ duration: TimeInterval, prefix: String = "") -> some View {
        Text(prefix + DurationFormat.compact(duration)).typeRole(.body).tabularFigures()
    }
}
