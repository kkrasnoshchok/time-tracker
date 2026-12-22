/// Pure state rules shared by the button styles, so they can be unit-tested
/// without rendering. Like a plain function `resolve(state) => style` in TS.
/// Focus is not part of it: the system focus effect marks the focused control (see `ButtonShell`).
struct ButtonAppearance: Equatable, Sendable {
    let opacity: Double

    static func resolve(isEnabled: Bool, isPressed: Bool) -> ButtonAppearance {
        // Disabled wins over pressed.
        guard isEnabled else { return ButtonAppearance(opacity: 0.4) }
        return ButtonAppearance(opacity: isPressed ? 0.8 : 1)
    }
}
