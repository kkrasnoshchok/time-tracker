import SwiftUI
import TimeTrackerCore

/// The 268 pt column beside the timeline: total (Light), stacked category bar, rows with %,
/// and the day's facts (J1). Renders from a Core `DaySummary` only.
struct DaySummaryCard: View {
    let summary: DaySummary
    let timeZone: TimeZone
    static let width: CGFloat = 268

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            Text(summary.heading.uppercased())
                .typeRole(.micro)
                .foregroundStyle(Color.textSecondary)
            Text(DurationFormat.short(summary.total))
                .typeRole(.dayTotal)
                .foregroundStyle(Color.textPrimary)
                .tabularFigures()
                .lineLimit(1)
            stack
            VStack(spacing: Space.x2) {
                ForEach(summary.rows) { row in
                    HStack(spacing: Space.x2) {
                        CategoryDot(storedHex: row.colorHex ?? "")
                        Text(row.name).typeRole(.body).foregroundStyle(Color.textPrimary).lineLimit(1)
                        Spacer(minLength: Space.x2)
                        Text(DurationFormat.short(row.seconds))
                            .typeRole(.body).foregroundStyle(Color.textSecondary).tabularFigures()
                        Text("\(row.percent)%")
                            .typeRole(.caption).foregroundStyle(Color.textSecondary).tabularFigures()
                            .frame(minWidth: Space.x8, alignment: .trailing)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            VStack(alignment: .leading, spacing: Space.x1) {
                ForEach(summary.facts(timeZone: timeZone), id: \.self) { fact in
                    Text(fact).typeRole(.caption).foregroundStyle(Color.textSecondary)
                }
            }
        }
        .frame(width: Self.width, alignment: .leading)
        .card()
    }

    private var stack: some View {
        GeometryReader { proxy in
            let total = max(summary.total, 1)
            HStack(spacing: Space.x1 / 2) {
                ForEach(summary.rows) { row in
                    Rectangle()
                        .fill(ColorToken.category(CategoryTone(storedHex: row.colorHex ?? "")).color)
                        .frame(width: max(0, proxy.size.width * row.seconds / total - Space.x1 / 2))
                }
            }
        }
        .frame(height: Space.x2)
        .clipShape(Capsule())
        .accessibilityHidden(true)
    }
}
