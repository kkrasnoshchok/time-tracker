import XCTest

/// End-to-end checks of the hotkey recorder in Settings, with real clicks and key presses
/// (like Playwright for a macOS app). They launch `TimeTrackerUITestHost`: own bundle id,
/// in-memory store, default hotkeys, Settings open on launch (`UITestMode`).
final class HotkeyRecorderUITests: XCTestCase {
    private let combo: XCUIElement.KeyModifierFlags = [.control, .option, .shift]
    /// Function keys only: XCUITest maps letters through the current keyboard layout, and on a Cyrillic
    /// layout it sends nothing for "a". F14 and F15 are left out: macOS uses them for display brightness,
    /// and the recorder rejects a shortcut taken by the system.
    private let keys: [(key: XCUIKeyboardKey, title: String)] = [
        (.F13, "F13"), (.F16, "F16"), (.F17, "F17"), (.F18, "F18"), (.F19, "F19")
    ]

    override func setUp() {
        continueAfterFailure = false
    }

    /// Regression: on macOS 26 a click on a recorder that already shows a shortcut could end the
    /// recording right away, so the next key press was typed as text instead of recorded.
    @MainActor
    func testEveryClickRecordsTheNextShortcut() {
        let app = launch()
        let field = paletteField(in: app)
        expectValue("⌃⌥T", in: field, "default palette hotkey")

        // Ten attempts in a row on a field that already shows a shortcut, the case that used to fail.
        for attempt in 0..<10 {
            let key = keys[attempt % keys.count]
            field.click()
            app.typeKey(key.key.rawValue, modifierFlags: combo)
            expectValue("⌃⌥⇧\(key.title)", in: field, "attempt \(attempt + 1) with \(key.title)")
        }
    }

    /// Regression: the ⊗ fires on mouse-up, which the focused recorder swallows, so it only focused the field.
    @MainActor
    func testCrossClearsTheShortcutAndTheFieldRecordsAgain() {
        let app = launch()
        let field = paletteField(in: app)
        expectValue("⌃⌥T", in: field, "default palette hotkey")

        cross(of: field).click()
        expectValue("", in: field, "cross on an idle field")

        field.click()
        app.typeKey(XCUIKeyboardKey.F13.rawValue, modifierFlags: combo)
        expectValue("⌃⌥⇧F13", in: field, "record after clear")

        field.click()
        cross(of: field).click()
        expectValue("", in: field, "cross while recording")
    }

    // MARK: - Helpers

    @MainActor
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTesting", "-uiTestingOpenSettings"]
        app.launch()
        addTeardownBlock { @MainActor in app.terminate() }
        return app
    }

    /// The first recorder in Settings is "Открыть палитру".
    @MainActor
    private func paletteField(in app: XCUIApplication) -> XCUIElement {
        let field = app.searchFields.element(boundBy: 0)
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Settings with the hotkey recorder did not open")
        return field
    }

    /// The ⊗ sits at the trailing edge of the field.
    @MainActor
    private func cross(of field: XCUIElement) -> XCUICoordinate {
        field.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0.5)).withOffset(CGVector(dx: -12, dy: 0))
    }

    @MainActor
    private func expectValue(_ expected: String, in field: XCUIElement, _ step: String) {
        let predicate = NSPredicate(format: "value == %@", expected)
        let result = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: predicate, object: field)], timeout: 3)
        XCTAssertEqual(result, .completed, "\(step): expected '\(expected)', field shows '\(field.value ?? "nil")'")
    }
}
