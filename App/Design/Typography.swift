import SwiftUI

/// The eight text styles, each on one step of the confirmed scale 11 · 13 · 16 · 20 · 30 · 44 (E03A-REQ-02).
/// The role → step mapping is Sally's proposal in EXPERIENCE.md, Type role mapping (OQ-27, pending sign-off).
enum TypeRole: CaseIterable, Sendable {
    case timerDisplay, dayTotal, title, paletteInput, body, bodyEmphasis, caption, micro

    /// The only sizes a role may take.
    static let scale: [Double] = [11, 13, 16, 20, 30, 44]

    var size: Double {
        switch self {
        case .timerDisplay: 44
        case .dayTotal: 30
        case .paletteInput: 20
        case .title: 16
        case .body, .bodyEmphasis: 13
        case .caption, .micro: 11
        }
    }

    /// CSS-style numeric weight: 300 for the large light numerals, 600 for strong text (DESIGN.md typography).
    var weightValue: Int {
        switch self {
        case .timerDisplay, .dayTotal: 300
        case .title, .bodyEmphasis: 600
        case .micro: 500
        default: 400
        }
    }

    /// Letter spacing in em. Negative only for the two large numerals.
    var tracking: Double {
        switch self {
        case .timerDisplay: -0.035
        case .dayTotal: -0.035
        default: 0
        }
    }

    /// Unitless CSS-style line height multiplier.
    var lineHeight: Double {
        switch self {
        case .timerDisplay: 1.05
        case .dayTotal: 1.0
        case .title, .paletteInput: 1.3
        case .body, .bodyEmphasis: 1.4
        case .caption: 1.45
        case .micro: 1.2
        }
    }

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
            .font(.system(size: size, weight: role.fontWeight))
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
