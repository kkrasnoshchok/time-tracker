import SwiftUI
import TimeTrackerCore

/// Day name and date on the left, the day's total «в фокусе» on the right.
/// A plain function component: it renders from `group` and `now` only.
struct DayHeader: View {
    let group: JournalDay
    let now: Date
    let calendar: ReportCalendar

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .typeRole(.bodyEmphasis)
                    .foregroundStyle(Color.textPrimary)
                Text(group.day.formatted(dateStyle.day().month(.wide)))
                    .typeRole(.caption)
                    .foregroundStyle(Color.textSecondary)
            }
            Spacer(minLength: Space.x2)
            VStack(alignment: .trailing, spacing: 0) {
                Text(DurationFormat.short(group.liveTotal(at: now)))
                    .typeRole(.dayTotal)
                    .foregroundStyle(Color.textPrimary)
                    .tabularFigures()
                    .lineLimit(1)
                Text("in focus")
                    .typeRole(.caption)
                    .foregroundStyle(Color.textSecondary)
            }
        }
        .padding(.vertical, Space.x2)
        .accessibilityElement(children: .combine)
    }

    private var dateStyle: Date.FormatStyle { Date.FormatStyle(timeZone: calendar.timeZone) }

    private var title: String {
        if group.day == calendar.dayStart(0, relativeTo: now) { return "Today" }
        if group.day == calendar.dayStart(1, relativeTo: now) { return "Yesterday" }
        return group.day.formatted(dateStyle.weekday(.wide))
    }
}
