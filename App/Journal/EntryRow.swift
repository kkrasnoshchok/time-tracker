import SwiftUI
import TimeTrackerCore

/// One journal row: a single 44px line. Like a small function component that
/// renders a single day’s contribution.
struct EntryRow: View {
    let row: JournalDay.Row
    let now: Date
    let timeZone: TimeZone
    let isSelected: Bool
    /// Set when the entry has no note: hover or selection shows "+ Add note" (D3).
    var onAddNote: (() -> Void)?
    @State private var isHovered = false

    private var model: EntryRowModel { EntryRowModel(row: row, now: now) }
    private var isRunning: Bool { model.isRunning }

    var body: some View {
        HStack(spacing: Space.x3) {
            Text(model.start.formatted(Date.FormatStyle(timeZone: timeZone).hour().minute()))
                .typeRole(.caption)
                .foregroundStyle(secondaryText)
                .tabularFigures()
                .lineLimit(1)
                .fixedSize()
            Text(model.displayTitle)
                .typeRole(.body)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
            if let onAddNote, isHovered || isSelected {
                Button("Add note", systemImage: "plus", action: onAddNote)
                    .buttonStyle(.secondary)
                    .fixedSize()
            }
            Spacer(minLength: Space.x2)
            HStack(spacing: Space.x2) {
                CategoryDot(storedHex: row.entry.category?.colorHex ?? "")
                Text(model.displayCategory)
                    .typeRole(.body)
                    .foregroundStyle(secondaryText)
                    .lineLimit(1)
            }
            HStack(spacing: Space.x2) {
                if model.isLong {
                    Text(EntryRowText.longNote)
                        .typeRole(.caption)
                        .foregroundStyle(secondaryText)
                        .lineLimit(1)
                        .fixedSize()
                }
                Text(DurationFormat.short(model.duration))
                    .typeRole(isRunning ? .bodyEmphasis : .body)
                    .foregroundStyle(isRunning ? Color.textPrimary : secondaryText)
                    .tabularFigures()
                    .lineLimit(1)
                    .fixedSize()
            }
        }
        .padding(.horizontal, Space.x2)
        .frame(height: Space.rowHeight)
        .background(
            rowFill,
            in: RoundedRectangle(cornerRadius: Radius.row)
        )
        .contentShape(Rectangle())
        .onHover { isHovered = $0 }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityLabel(model.accessibilityLabel)
        .accessibilityActions {
            if let onAddNote { Button("Add note", action: onAddNote) }
        }
    }

    /// `text-secondary` is 3.83:1 on `surface-selected` (below AA), so a selected row uses `text-primary`.
    private var secondaryText: Color {
        isSelected && !isRunning ? Color.textPrimary : Color.textSecondary
    }

    /// Running: inset (warm gray). Selected: a cool lavender-gray fill. Never the system blue.
    private var rowFill: Color {
        if isRunning { return Color.surfaceInset }
        return isSelected ? Color.surfaceSelected : Color.clear
    }
}
