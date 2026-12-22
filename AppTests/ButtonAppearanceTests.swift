import Testing
@testable import TimeTracker

struct ButtonAppearanceTests {
    @Test(arguments: [
        // (isEnabled, isPressed, opacity)
        (true, false, 1.0),
        (true, true, 0.8),
        (false, false, 0.4),
        (false, true, 0.4)
    ])
    func resolvesStateRules(isEnabled: Bool, isPressed: Bool, opacity: Double) {
        #expect(ButtonAppearance.resolve(isEnabled: isEnabled, isPressed: isPressed).opacity == opacity)
    }

    @Test(arguments: ButtonKind.allCases)
    func everyKindUsesTheControlHeightAndRadius(kind: ButtonKind) {
        #expect(kind.minHeight == (kind == .text ? 0 : Space.controlHeight))
        #expect(kind.cornerRadius == Radius.button)
    }
}
