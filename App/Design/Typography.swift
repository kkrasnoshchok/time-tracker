import SwiftUI

/// The nine text styles on the enlarged scale 12 · 13 · 15 · 18 · 22 · 30 · 44 (author feedback 2026-12-20:
/// the 11 · 13 · 16 · 20 scale read too small everywhere; body is back to v1's 15). See DESIGN.md, Typography.
enum TypeRole: CaseIterable, Sendable {
    case timerDisplay, dayTotal, display, title, paletteInput, body, bodyEmphasis, control, caption, micro

    /// The only sizes a role may take.
    static let scale: [Double] = [12, 13, 15, 18, 22, 30, 44]

    var size: Double {
        switch self {
        case .timerDisplay: 44
        case .dayTotal, .display: 30
        case .paletteInput: 22
        case .title: 18
        case .body, .bodyEmphasis, .control: 15
        case .caption: 13
        case .micro: 12
        }
    }

    /// CSS-style numeric weight: 300 for the large light numerals, 600 for strong text (DESIGN.md typography).
    var weightValue: Int {
        switch self {
        case .timerDisplay, .dayTotal: 300
        case .title, .bodyEmphasis, .display: 600
        case .micro, .control: 500
        default: 400
        }
    }

    /// Letter spacing in em. Negative only for the two large numerals.
    var tracking: Double {
        switch self {
        case .timerDisplay: -0.035
        case .dayTotal: -0.035
        case .display: -0.025
        default: 0
        }
    }

    /// Unitless CSS-style line height multiplier.
    var lineHeight: Double {
        switch self {
        case .timerDisplay, .display: 1.05
        case .dayTotal: 1.0
        case .title, .paletteInput: 1.3
        case .body, .bodyEmphasis: 1.4
        case .caption: 1.45
        case .micro, .control: 1.2
        }
    }

    /// Type set A: New York only for screen headlines (dates), SF Pro everywhere else.
    var isSerif: Bool { self == .display }

    var fontWeight: Font.Weight {
        switch weightValue {
        case 300: .light
        case 500: .medium
        case 600: .semibold
        default: .regular
        }
    }
}

/// A `ViewModifier` is a reusable wrapper around a view, like a higher-order
/// component in React. `@ScaledMetric` is a number that grows with the user's
/// Dynamic Type setting, like a `rem` value that follows browser font size.
struct TypeRoleModifier: ViewModifier {
    let role: TypeRole
    @ScaledMetric(relativeTo: .body) private var scale: Double = 1

    func body(content: Content) -> some View {
        let size = role.size * scale
        content
            .font(.system(size: size, weight: role.fontWeight, design: role.isSerif ? .serif : .default))
            .tracking(size * role.tracking)
            // SwiftUI has no line-height; this approximates it.
            .lineSpacing(size * (role.lineHeight - 1))
    }
}

extension View {
    /// Applies a design-system text style, e.g. `Text("x").typeRole(.body)`.
    func typeRole(_ role: TypeRole) -> some View {
        modifier(TypeRoleModifier(role: role))
    }

    /// Fixed-width digits so a ticking timer does not jitter.
    func tabularFigures() -> some View {
        monospacedDigit()
    }
}
