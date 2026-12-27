import SwiftUI
import TimeTrackerCore

/// Seven day buttons of the selected week with a 4 pt per-category mini bar (DESIGN.md → Journal).
/// Today has an accent dot; future days are disabled at 38%. A pure function of `strip`, like a
/// presentational React component that gets `onSelect` as a prop.
struct DayStripView: View {
    let strip: DayStrip
    let onSelect: (Date) -> Void

    var body: some View {
        HStack(spacing: Space.x2) {
            ForEach(strip.days) { day in
                Button { onSelect(day.day) } label: { label(day) }
                    .buttonStyle(.plain)
                    .disabled(day.isFuture)
                    .opacity(day.isFuture ? 0.38 : 1)
                    .accessibilityLabel(accessibilityLabel(day))
                    .accessibilityAddTraits(day.isSelected ? .isSelected : [])
            }
        }
    }

    private func label(_ day: DayStrip.Day) -> some View {
        VStack(spacing: Space.x1) {
            HStack(spacing: Space.x1) {
                Text(day.weekday).typeRole(.micro).foregroundStyle(Color.textSecondary)
                if day.isToday {
                    Circle().fill(Color.accentText).frame(width: Space.x1, height: Space.x1)
                }
            }
            Text(day.number)
                .typeRole(.title)
                .foregroundStyle(day.isSelected ? Color.accentText : Color.textPrimary)
                .tabularFigures()
            bar(day)
        }
        .padding(.vertical, Space.x2)
        .padding(.horizontal, Space.x2)
        .frame(maxWidth: .infinity)
        .background(day.isSelected ? Color.surfaceCard : Color.clear, in: RoundedRectangle(cornerRadius: Radius.row))
        .contentShape(Rectangle())
    }

    /// Width is relative to the busiest day of the week; segments keep the day's order of first use.
    private func bar(_ day: DayStrip.Day) -> some View {
        GeometryReader { proxy in
            let scale = strip.longestDay > 0 ? proxy.size.width / strip.longestDay : 0
            HStack(spacing: Space.x1 / 2) {
                ForEach(Array(day.segments.enumerated()), id: \.offset) { _, segment in
                    Capsule()
                        .fill(ColorToken.category(CategoryTone(storedHex: segment.colorHex ?? "")).color)
                        .frame(width: max(0, segment.seconds * scale - Space.x1 / 2))
                }
                Spacer(minLength: 0)
            }
        }
        .frame(height: Space.x1)
        .background(Color.surfaceInset, in: Capsule())
        .accessibilityHidden(true)
    }

    private func accessibilityLabel(_ day: DayStrip.Day) -> String {
        let total = day.total > 0 ? DurationFormat.short(day.total) : "nothing logged"
        return "\(day.weekday) \(day.number), \(total)"
    }
}
