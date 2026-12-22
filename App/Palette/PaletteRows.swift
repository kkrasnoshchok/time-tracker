import SwiftUI
import TimeTrackerCore

/// The chip in front of the field: a typed category (solid, ring when armed), or the view model's chip,
/// dashed while it is only the default (E03A-REQ-10).
struct PaletteChipView: View {
    let typed: String?
    let chip: PaletteChip?
    let armed: Bool
    let hex: (String) -> String

    var body: some View {
        if let typed {
            CategoryToken(name: typed, storedHex: hex(typed))
                .overlay {
                    if armed {
                        Capsule().strokeBorder(Color.actionPrimary, lineWidth: 2)
                    }
                }
                .accessibilityLabel(armed ? "Category \(typed), press Delete again to edit" : "Category \(typed)")
        } else if let chip {
            if chip.isGhost {
                HStack(spacing: 6) { // 6 has no spacing token; the mockup token gap
                    CategoryDot(storedHex: hex(chip.category)).opacity(0.55)
                    Text(chip.category).typeRole(.caption).fontWeight(.medium).lineLimit(1)
                }
                    .foregroundStyle(Color.textSecondary)
                    .padding(.leading, Space.x2)
                    .padding(.trailing, Space.x3)
                    .frame(minHeight: 26)
                    .overlay(Capsule().strokeBorder(Color.borderGhost, style: StrokeStyle(lineWidth: 1, dash: [3, 3])))
                    .accessibilityLabel("Default category \(chip.category)")
            } else {
                CategoryToken(name: chip.category, storedHex: hex(chip.category))
                    .accessibilityLabel("Category \(chip.category)")
            }
        }
    }
}

/// Palette keys besides Return: ⌥↩, ↑↓, ⇥ and Esc. Like a `onKeyDown` switch in a React input.
struct PaletteKeys: ViewModifier {
    let viewModel: PaletteViewModel
    let onEarliest: () -> Void
    let onClose: () -> Void

    func body(content: Content) -> some View {
        content
            .onKeyPress(.return, phases: .down) { press in
                guard press.modifiers.contains(.option) else { return .ignored }
                onEarliest()
                return .handled
            }
            .onKeyPress(.downArrow) {
                viewModel.moveDown()
                return .handled
            }
            .onKeyPress(.upArrow) {
                viewModel.moveUp()
                return .handled
            }
            .onKeyPress(.tab) {
                viewModel.tab()
                return .handled
            }
            .onKeyPress(.escape) {
                onClose()
                return .handled
            }
    }
}

struct PaletteRunningRow: View {
    let entry: TimeEntry
    let elapsed: TimeInterval

    var body: some View {
        HStack(spacing: Space.x3) {
            Text("Running: \(entry.title ?? entry.category?.name ?? "")")
                .typeRole(.body)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
            Spacer(minLength: Space.x2)
            HStack(spacing: Space.x2) {
                CategoryDot(storedHex: entry.category?.colorHex ?? "")
                if entry.title != nil {
                    Text(entry.category?.name ?? "")
                        .lineLimit(1)
                }
            }
            Text(DurationFormat.clock(elapsed)).monospacedDigit()
        }
        .typeRole(.caption)
        .foregroundStyle(Color.textSecondary)
        .padding(.horizontal, Space.x4)
        .padding(.vertical, Space.x2)
        .frame(maxWidth: .infinity)
        .background(Color.surfaceInset)
        .accessibilityElement(children: .combine)
    }
}

/// Options under the field; the selected one has the ↩ hint. Every row starts something.
struct PaletteOptionList: View {
    let items: [PaletteItem]
    let selectedIndex: Int?
    let hex: (String) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if PaletteText.isRecentList(items) {
                Text("Recent")
                    .typeRole(.micro)
                    .foregroundStyle(Color.textTertiary)
                    .padding(.horizontal, Space.x3)
                    .padding(.vertical, Space.x1)
            }
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                row(item, isSelected: index == selectedIndex)
            }
        }
        .padding(Space.x2)
    }

    private func row(_ item: PaletteItem, isSelected: Bool) -> some View {
        HStack(spacing: Space.x3) {
            swatch(for: item)
            Text(PaletteText.optionTitle(for: item))
                .typeRole(.bodyEmphasis)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
            Spacer(minLength: Space.x2)
            Text(Self.meta(for: item))
                .typeRole(.caption)
                .foregroundStyle(Color.textTertiary)
                .lineLimit(1)
            if isSelected {
                KeyHint(keys: "↩").foregroundStyle(Color.textSecondary)
            }
        }
        .padding(.horizontal, Space.x3)
        .frame(height: Space.suggestionRowHeight)
        .background(
            isSelected ? Color.surfaceSelected : Color.clear,
            in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        )
        // DESIGN.md palette-option: the selected option carries a 2 pt accent mark at its leading edge.
        .overlay(alignment: .leading) {
            if isSelected {
                Capsule().fill(Color.actionPrimary).frame(width: 2).padding(.vertical, Space.x2)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    @ViewBuilder
    private func swatch(for item: PaletteItem) -> some View {
        if case .newCategory(let colorHex) = item.kind {
            CategoryDot(storedHex: colorHex)
                .overlay(Circle().strokeBorder(Color.borderGhost, style: StrokeStyle(lineWidth: 1, dash: [2, 2])))
        } else {
            CategoryToken(name: item.draft.category, storedHex: hex(item.draft.category))
        }
    }

    static func meta(for item: PaletteItem) -> String {
        switch item.kind {
        case .start:
            switch item.draft.chip {
            case .ghost: "new activity in the default category"
            case .activity: "existing activity"
            case .typed, .new: "start now"
            }
        case .newCategory(let colorHex):
            "next free color: \(CategoryTone(storedHex: colorHex).displayName)"
                + (item.draft.title.map { " · title “\($0)”" } ?? "")
        case .activity: "existing activity"
        case .recent: "recent"
        }
    }
}

/// The parse of the selected option before Return, or the error that blocks it (E03A-REQ-19, -17, -21).
struct PaletteActionRow: View {
    let viewModel: PaletteViewModel
    let onEarliest: () -> Void

    var body: some View {
        if viewModel.issue != nil, let text = viewModel.actionText {
            ErrorStrip(
                text, isDanger: true,
                action: viewModel.earliestHint.map { hint in (label: hint, handler: onEarliest) }
            )
            .accessibilityLabel(text)
            .padding(.horizontal, Space.x2)
            .padding(.vertical, Space.x2)
        } else if let text = viewModel.actionText {
            HStack {
                Text(text)
                    .typeRole(.caption)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: Space.x2)
                Text("↩")
                    .typeRole(.micro)
                    .foregroundStyle(Color.textTertiary)
            }
            .padding(.horizontal, Space.x4)
            .padding(.vertical, Space.x2)
        }
    }
}

/// Always-visible short hints (EXPERIENCE.md, Syntax cheat sheet).
struct PaletteFooter: View {
    static let hints: [(String, LocalizedStringKey)] = [
        ("⇥", "category"), ("⌫", "edit chip"), ("//", "note"), ("-20m", "earlier"),
        ("↑↓", "select"), ("↩", "start"), ("⌥↩", "earliest")
    ]

    var body: some View {
        HStack(spacing: Space.x3) {
            ForEach(Self.hints, id: \.0) { key, label in
                HStack(spacing: Space.x1) {
                    KeyHint(keys: key).foregroundStyle(Color.textSecondary)
                    Text(label)
                }
            }
            Spacer(minLength: 0)
        }
        .typeRole(.caption)
        .foregroundStyle(Color.textTertiary)
        .padding(.horizontal, Space.x4)
        .padding(.vertical, Space.x2)
        .overlay(alignment: .top) { Rectangle().fill(Color.hairline).frame(height: 1) }
        .accessibilityElement(children: .combine)
    }
}
