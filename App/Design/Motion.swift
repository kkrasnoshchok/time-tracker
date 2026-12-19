import SwiftUI

/// Motion tokens of DESIGN.md (E03A-REQ-05). Under Reduce Motion every token becomes an opacity-safe
/// short fade or no animation at all (E03A-REQ-06).
/// TS analogy: a `const motion = { fast: { ms: 140, easing: "cubic-bezier(.2,.8,.2,1)" }, ... }` map.
enum Motion: CaseIterable, Sendable {
    case fast, base, slow, spring, press, breathe

    /// Duration in seconds.
    var duration: Double {
        switch self {
        case .fast: 0.14
        case .base: 0.16
        case .slow: 0.18
        case .spring: 0.18
        case .press: 0.09
        case .breathe: 2.4
        }
    }

    /// The animation to use, or `nil` for none. Movement (spring, press scale, breathe) is dropped under
    /// Reduce Motion; the plain ease-out tokens stay, because they only drive opacity and color there.
    func animation(reduceMotion: Bool) -> Animation? {
        switch (self, reduceMotion) {
        case (.spring, true), (.press, true), (.breathe, true):
            nil
        case (.fast, _), (.base, _), (.slow, _):
            .timingCurve(0.2, 0.8, 0.2, 1, duration: duration)
        case (.spring, false):
            .snappy(duration: duration, extraBounce: 0.15)
        case (.press, false):
            .easeOut(duration: duration)
        case (.breathe, false):
            .easeInOut(duration: duration).repeatForever(autoreverses: true)
        }
    }

    /// Scale of a pressed button; 1 under Reduce Motion.
    static func pressScale(reduceMotion: Bool) -> Double {
        reduceMotion ? 1 : 0.97
    }
}

/// `.motion(.fast, value: x)`: the token's animation, gated on the Reduce Motion setting.
private struct MotionModifier<Value: Equatable>: ViewModifier {
    let token: Motion
    let value: Value
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.animation(token.animation(reduceMotion: reduceMotion), value: value)
    }
}

extension View {
    func motion<Value: Equatable>(_ token: Motion, value: Value) -> some View {
        modifier(MotionModifier(token: token, value: value))
    }
}
