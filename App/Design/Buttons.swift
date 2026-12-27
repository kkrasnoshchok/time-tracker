import SwiftUI

/// Which button look to draw (DESIGN.md button-primary, button-secondary, button-stop).
enum ButtonKind: CaseIterable, Sendable {
    /// Accent fill: the one main action of a surface.
    case primary
    /// Raised fill with a hairline-strong border: every other action.
    case secondary
    /// Accent text without chrome: inline links such as a category name in Stats.
    case text
    /// White on the live card: Stop.
    case live
    /// Translucent white on the live card: Switch.
    case liveSecondary

    var minHeight: CGFloat { self == .text ? 0 : Space.controlHeight }
    var cornerRadius: CGFloat { Radius.button }
}

/// The visual shell of a button. It reads `isEnabled` from the environment (like `useContext` in React);
/// a `ButtonStyle` itself only gets `isPressed`, so this small wrapper view does the environment read.
///
/// Focus (feedback 2026-12-20): the button draws no focus ring of its own. `\.isFocused` inside a style is
/// also true when only a focusable ancestor (the Journal list, the Stats screen) has focus, which lit a ring
/// on every button at once and moved it with the container. The system focus effect marks exactly the one
/// focused control, the same way for every button, and only while keyboard navigation is on.
struct ButtonShell<Label: View>: View {
    let kind: ButtonKind
    let isPressed: Bool
    let label: Label
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        ButtonShellBody(
            kind: kind,
            appearance: ButtonAppearance.resolve(isEnabled: isEnabled, isPressed: isPressed),
            label: label
        )
    }
}

/// Draws the control for a resolved appearance. Split out so the gallery can
/// force a state (pressed, disabled) that cannot be triggered in a preview.
struct ButtonShellBody<Label: View>: View {
    let kind: ButtonKind
    let appearance: ButtonAppearance
    let label: Label

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: kind.cornerRadius, style: .continuous)
    }

    var body: some View {
        label
            .typeRole(.control)
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .foregroundStyle(foreground)
            .padding(.horizontal, kind == .text ? 0 : Space.x3)
            .frame(minHeight: kind.minHeight)
            .background { fill }
            .opacity(appearance.opacity)
            .contentShape(.focusEffect, shape)
            .contentShape(shape)
    }

    private var foreground: Color {
        switch kind {
        case .primary: .onActionPrimary
        case .secondary: .textPrimary
        case .text: .accentText
        case .live: .liveStopInk
        case .liveSecondary: .liveInk
        }
    }

    @ViewBuilder private var fill: some View {
        switch kind {
        case .primary: shape.fill(Color.actionPrimary)
        case .secondary: shape.fill(Color.surfaceCard).overlay { shape.strokeBorder(Color.borderGhost, lineWidth: 1) }
        case .text: EmptyView()
        case .live: shape.fill(Color.liveInk)
        case .liveSecondary: shape.fill(Color.liveInk.opacity(0.12))
        }
    }
}

/// A `ButtonStyle` restyles any `Button`, like a styled component wrapping
/// `<button>` in React: behavior (keyboard, accessibility) stays native.
struct TTButtonStyle: ButtonStyle {
    let kind: ButtonKind

    func makeBody(configuration: Configuration) -> some View {
        ButtonShell(kind: kind, isPressed: configuration.isPressed, label: configuration.label)
    }
}

extension ButtonStyle where Self == TTButtonStyle {
    /// Usage: `Button("Start") { }.buttonStyle(.primary)`
    static var primary: TTButtonStyle { TTButtonStyle(kind: .primary) }
    static var secondary: TTButtonStyle { TTButtonStyle(kind: .secondary) }
    static var text: TTButtonStyle { TTButtonStyle(kind: .text) }
    static var live: TTButtonStyle { TTButtonStyle(kind: .live) }
    static var liveSecondary: TTButtonStyle { TTButtonStyle(kind: .liveSecondary) }
}

/// A whole list row as one button (popover resume rows, Stats bars and categories): no chrome of its own,
/// pressed and disabled states like every other action.
struct RowButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        RowButtonShell(isPressed: configuration.isPressed, label: configuration.label)
    }
}

private struct RowButtonShell<Label: View>: View {
    let isPressed: Bool
    let label: Label
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        label
            .opacity(ButtonAppearance.resolve(isEnabled: isEnabled, isPressed: isPressed).opacity)
            .contentShape(.focusEffect, RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
    }
}

extension ButtonStyle where Self == RowButtonStyle {
    static var row: RowButtonStyle { RowButtonStyle() }
}

/// One segment of a segmented control (Stats Day · Week · Month): the selected one raised, others quiet.
struct SegmentButtonStyle: ButtonStyle {
    let isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        SegmentShell(isOn: isOn, isPressed: configuration.isPressed, label: configuration.label)
    }
}

private struct SegmentShell<Label: View>: View {
    let isOn: Bool
    let isPressed: Bool
    let label: Label
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let appearance = ButtonAppearance.resolve(isEnabled: isEnabled, isPressed: isPressed)
        let shape = RoundedRectangle(cornerRadius: Radius.button - 2, style: .continuous)
        label
            .typeRole(.control)
            .foregroundStyle(isOn ? Color.textPrimary : Color.textSecondary)
            .padding(.horizontal, Space.x3)
            .frame(minHeight: Space.controlHeight - 4)
            .background {
                if isOn { shape.fill(Color.surfaceCard).hairlineRing(shape) }
            }
            .opacity(appearance.opacity)
            .contentShape(.focusEffect, shape)
            .contentShape(shape)
    }
}

/// A key hint next to a button label, e.g. `Stop ⌘.` (DESIGN.md kbd-hint).
struct KeyHint: View {
    let keys: String
    var onLive = false

    var body: some View {
        Text(keys)
            .typeRole(.micro)
            .padding(.horizontal, Space.x1)
            .frame(minWidth: 20, minHeight: 20)
            .overlay {
                RoundedRectangle(cornerRadius: Radius.kbd, style: .continuous)
                    .strokeBorder(onLive ? Color.liveInk.opacity(0.4) : Color.borderGhost, lineWidth: 1)
            }
            .opacity(onLive ? 0.9 : 1)
            .accessibilityHidden(true)
    }
}
