import SwiftUI
import TimeTrackerCore

/// "20m untracked" between two entries; "+ Log 20m" opens the shared composer prefilled with the gap.
/// The composer itself is drawn by the list right below this row.
struct JournalGapRow: View {
    let gap: Range<Date>
    let isComposing: Bool
    let isSelected: Bool
    let canLog: Bool
    let onLog: () -> Void

    var body: some View {
        let seconds = gap.upperBound.timeIntervalSince(gap.lowerBound)
        let duration = seconds < 60 ? "<1 min" : DurationFormat.short(seconds)
        HStack {
            Text("\(duration) untracked")
                .typeRole(.caption)
                .foregroundStyle(Color.textSecondary)
            Spacer()
            if !isComposing {
                Button("Log \(duration)", systemImage: "plus", action: onLog)
                    .buttonStyle(.secondary)
                    .disabled(!canLog)
            }
        }
        .padding(.horizontal, Space.x2)
        .background(isSelected ? Color.surfaceSelected : Color.clear,
                    in: RoundedRectangle(cornerRadius: Radius.row))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
