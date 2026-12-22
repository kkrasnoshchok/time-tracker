import Carbon
import Foundation
import TimeTrackerCore
import XCTest

@MainActor
final class JournalUITests: XCTestCase {
    private struct Clock: TimeProvider {
        let date = Date(timeIntervalSince1970: 1_797_422_400)
        func now() -> Date { date }
    }

    func testEditNoteAndFindItWithCommandF() throws {
        let app = try launch()
        let row = app.descendants(matching: .any)["entry-Review"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.click()
        let note = app.textViews["Note"]
        XCTAssertTrue(note.waitForExistence(timeout: 3))
        note.click()
        app.typeKey("1", modifierFlags: [])
        XCTAssertEqual(note.value as? String, "1")
        app.typeKey(XCUIKeyboardKey.return.rawValue, modifierFlags: .command)
        XCTAssertTrue(row.waitForExistence(timeout: 3))

        pressLetter("f", keyCode: kVK_ANSI_F, modifiers: .command, in: app)
        let search = app.textFields["journal-search"]
        XCTAssertTrue(search.waitForExistence(timeout: 3))
        app.typeKey("1", modifierFlags: [])
        XCTAssertEqual(search.value as? String, "1")
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        app.typeKey("1", modifierFlags: [])
        XCTAssertTrue(app.buttons["Clear search"].waitForExistence(timeout: 3))
    }

    func testStatsTableOpensTheFilteredJournal() throws {
        let app = try launch()
        XCTAssertTrue(app.descendants(matching: .any)["entry-Review"].waitForExistence(timeout: 10))
        app.typeKey("2", modifierFlags: .command)
        let toggle = app.buttons["Show table"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        capture(app, named: "Stats chart")
        toggle.click()
        XCTAssertTrue(app.buttons["Show chart"].waitForExistence(timeout: 3))
        capture(app, named: "Stats table")
        let category = app.descendants(matching: .any)["stats-category-Work"]
        XCTAssertTrue(category.waitForExistence(timeout: 3))
        category.click()
        XCTAssertTrue(app.descendants(matching: .any)["entry-Review"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.descendants(matching: .any)["entry-Other activity"].exists)
    }

    func testStatsDayOpensEntriesWithDayStripAndToday() throws {
        let app = try launch()
        let todayEntry = app.descendants(matching: .any)["entry-Review"]
        XCTAssertTrue(todayEntry.waitForExistence(timeout: 10))
        app.typeKey("2", modifierFlags: .command)
        let pastDay = app.buttons["Monday, Dec 14"]
        XCTAssertTrue(pastDay.waitForExistence(timeout: 5))
        pastDay.click()
        XCTAssertTrue(app.staticTexts["Monday, Dec 14"].waitForExistence(timeout: 5))
        let tuesday = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Tue 15,")).firstMatch
        XCTAssertTrue(tuesday.waitForExistence(timeout: 5))
        capture(app, named: "Entries opened from a Stats day")
        tuesday.click()
        XCTAssertTrue(app.staticTexts["Tuesday, Dec 15"].waitForExistence(timeout: 5))
        app.buttons["Today"].click()
        XCTAssertTrue(todayEntry.waitForExistence(timeout: 5))
        capture(app, named: "Entries back on today")
    }

    func testTodayKeyReturnsFromPastDayAndTypesInSearch() throws {
        let app = try launch()
        let todayEntry = app.descendants(matching: .any)["entry-Review"]
        XCTAssertTrue(todayEntry.waitForExistence(timeout: 10))
        let pastDay = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Tue 15,")).firstMatch
        XCTAssertTrue(pastDay.waitForExistence(timeout: 5))
        pastDay.click()
        let pastHeadline = app.staticTexts["Tuesday, Dec 15"]
        XCTAssertTrue(pastHeadline.waitForExistence(timeout: 5))

        let key = keyForLetter("t", keyCode: kVK_ANSI_T)
        capture(app, named: "Entries before T")
        app.typeKey(key, modifierFlags: [])
        XCTAssertTrue(todayEntry.waitForExistence(timeout: 5))
        capture(app, named: "Entries after T")

        pastDay.click()
        XCTAssertTrue(pastHeadline.waitForExistence(timeout: 5))
        pressLetter("f", keyCode: kVK_ANSI_F, modifiers: .command, in: app)
        let search = app.textFields["journal-search"]
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.click()
        app.typeKey(key, modifierFlags: [])
        XCTAssertEqual(search.value as? String, key)
        XCTAssertTrue(pastHeadline.exists)
        capture(app, named: "Entries after typing in search")
    }

    func testCategoryEditorSavesNameColorAndIcon() throws {
        let app = try launch()
        XCTAssertTrue(app.descendants(matching: .any)["entry-Review"].waitForExistence(timeout: 10))
        app.typeKey("3", modifierFlags: .command)

        let field = app.textFields["Name"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, "Work")
        capture(app, named: "Category editor before changes")
        field.click()
        pressLetter("a", keyCode: kVK_ANSI_A, modifiers: .command, in: app)
        app.typeText("2026")
        app.buttons["Lilac"].click()
        app.buttons["Book"].click()
        app.typeKey(XCUIKeyboardKey.return.rawValue, modifierFlags: .command)
        XCTAssertTrue(app.staticTexts["2026"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Lilac, selected"].exists)
        capture(app, named: "Category editor after save")
    }

    func testTimeFieldArrowAndUndoDelete() throws {
        let app = try launch()
        let row = app.descendants(matching: .any)["entry-Review"]
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.click()
        let field = app.textFields["End time"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        let value = try XCTUnwrap(field.value as? String)
        field.click()
        app.typeKey(XCUIKeyboardKey.upArrow.rawValue, modifierFlags: [])
        let changed = NSPredicate(format: "value != %@", value)
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: changed, object: field)], timeout: 3),
                       .completed)
        app.typeKey(XCUIKeyboardKey.return.rawValue, modifierFlags: .command)
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.click()
        app.buttons["Delete"].click()
        let undo = app.buttons["Undo ⌘Z"]
        XCTAssertTrue(undo.waitForExistence(timeout: 3))
        pressLetter("z", keyCode: kVK_ANSI_Z, modifiers: .command, in: app)
        XCTAssertTrue(row.waitForExistence(timeout: 3))
    }

    func testLogGapWithPresetFromKeyboardSelection() throws {
        let app = try launch()
        XCTAssertTrue(app.descendants(matching: .any)["entry-Review"].waitForExistence(timeout: 10))
        app.typeKey(XCUIKeyboardKey.downArrow.rawValue, modifierFlags: [])
        app.typeKey(XCUIKeyboardKey.downArrow.rawValue, modifierFlags: [])
        app.typeKey(XCUIKeyboardKey.return.rawValue, modifierFlags: [])
        let preset = app.buttons["15m"]
        XCTAssertTrue(preset.waitForExistence(timeout: 3))
        preset.click()
        app.typeKey(XCUIKeyboardKey.return.rawValue, modifierFlags: .command)
        let entry = app.descendants(matching: .any)["entry-"]
        XCTAssertTrue(entry.waitForExistence(timeout: 3))
        XCTAssertTrue(entry.label.contains("15 min"))
    }

    private func pressLetter(
        _ letter: String, keyCode: Int, modifiers: XCUIElement.KeyModifierFlags, in app: XCUIApplication
    ) {
        app.typeKey(keyForLetter(letter, keyCode: keyCode), modifierFlags: modifiers)
    }

    private func keyForLetter(_ letter: String, keyCode: Int) -> String {
        // XCTest maps the requested character through the user's current keyboard layout.
        // For a non-Latin layout, request the character that maps to the shortcut's physical key.
        let source = TISCopyCurrentKeyboardLayoutInputSource().takeRetainedValue()
        guard let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else {
            return letter
        }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue()
        guard let bytes = CFDataGetBytePtr(data) else {
            return letter
        }
        let layout = UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self)
        var state: UInt32 = 0
        var length = 0
        var units = [UniChar](repeating: 0, count: 8)
        let status = UCKeyTranslate(layout, UInt16(keyCode), UInt16(kUCKeyActionDown), 0,
                                    UInt32(LMGetKbdType()), 0, &state, units.count, &length, &units)
        let mapped = String(decoding: units.prefix(length), as: UTF16.self)
        return status == noErr && !mapped.isEmpty && !mapped.utf8.allSatisfy { $0 < 128 } ? mapped : letter
    }

    private func capture(_ app: XCUIApplication, named name: String) {
        let attachment = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    private func launch() throws -> XCUIApplication {
        continueAfterFailure = false
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
        let url = folder.appendingPathComponent("store.sqlite")
        try seed(url)
        let app = XCUIApplication()
        app.launchArguments = [
            "-TTStorePath", url.path, "-TTUITestNow", String(Clock().date.timeIntervalSince1970),
            "-reportTimeZoneIdentifier", "UTC"
        ]
        app.launch()
        addTeardownBlock { @MainActor in
            app.terminate()
            try FileManager.default.removeItem(at: folder)
        }
        return app
    }

    private func seed(_ url: URL) throws {
        let time = Clock()
        let now = time.now()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? .current
        let start = calendar.startOfDay(for: now)
        let width = now.timeIntervalSince(start) / 5
        let store = TimeStore(container: try TimeStore.makeContainer(storeURL: url), time: time)
        let work = try store.addCategory(name: "Work", colorHex: "#4F86C3")
        let study = try store.addCategory(name: "Study", colorHex: "#6A9148")
        try store.addEntry(
            span: TimeSpan(start: start, end: start.addingTimeInterval(width)),
            category: work, title: "Review", notes: nil
        )
        try store.addEntry(
            span: TimeSpan(start: start.addingTimeInterval(2 * width), end: start.addingTimeInterval(3 * width)),
            category: study, title: "Other activity", notes: nil
        )
    }
}
