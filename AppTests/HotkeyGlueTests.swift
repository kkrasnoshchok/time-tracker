import AppKit
import Carbon
import Foundation
import KeyboardShortcuts
import Testing
import TimeTrackerCore
@testable import TimeTracker

// MARK: - KeyCombo <-> KeyboardShortcuts.Shortcut

struct KeyComboMappingTests {
    @Test func paletteDefaultRoundTrips() {
        let shortcut = KeyboardShortcuts.Shortcut(.t, modifiers: [.control, .option])
        let combo = KeyCombo(keyCode: kVK_ANSI_T, modifiers: controlKey | optionKey)
        #expect(shortcut.keyCombo == combo)
        #expect(KeyboardShortcuts.Shortcut(combo) == shortcut)
    }

    @Test func journalDefaultRoundTrips() {
        let shortcut = KeyboardShortcuts.Shortcut(.j, modifiers: [.control, .option])
        let combo = KeyCombo(keyCode: kVK_ANSI_J, modifiers: controlKey | optionKey)
        #expect(shortcut.keyCombo == combo)
        #expect(KeyboardShortcuts.Shortcut(combo) == shortcut)
    }

    @Test(arguments: [
        (NSEvent.ModifierFlags.command, cmdKey),
        (.option, optionKey),
        (.control, controlKey),
        (.shift, shiftKey)
    ])
    func eachModifierRoundTrips(flag: NSEvent.ModifierFlags, carbon: Int) {
        let shortcut = KeyboardShortcuts.Shortcut(.k, modifiers: [flag])
        let combo = KeyCombo(keyCode: kVK_ANSI_K, modifiers: carbon)
        #expect(shortcut.keyCombo == combo)
        #expect(KeyboardShortcuts.Shortcut(combo) == shortcut)
        #expect(KeyboardShortcuts.Shortcut(combo).keyCombo == combo)
    }
}

// MARK: - Rollback through a fake seam

/// In-memory stand-in for the library's per-name storage; records every write.
@MainActor
final class FakeShortcutStorage: ShortcutStorage {
    var values: [String: KeyboardShortcuts.Shortcut] = [:]
    private(set) var writes: [(name: String, shortcut: KeyboardShortcuts.Shortcut?)] = []

    func shortcut(for name: KeyboardShortcuts.Name) -> KeyboardShortcuts.Shortcut? { values[name.rawValue] }

    func setShortcut(_ shortcut: KeyboardShortcuts.Shortcut?, for name: KeyboardShortcuts.Name) {
        values[name.rawValue] = shortcut
        writes.append((name.rawValue, shortcut))
    }
}

@MainActor
struct HotkeyAssignmentTests {
    private let palette = KeyboardShortcuts.Name("fakePalette")
    private let journal = KeyboardShortcuts.Name("fakeJournal")
    private let ctrlOptT = KeyboardShortcuts.Shortcut(.t, modifiers: [.control, .option])
    private let ctrlOptJ = KeyboardShortcuts.Shortcut(.j, modifiers: [.control, .option])
    private let ctrlOptK = KeyboardShortcuts.Shortcut(.k, modifiers: [.control, .option])

    private func makeAssignment(_ storage: FakeShortcutStorage) -> HotkeyAssignment {
        HotkeyAssignment(names: [.palette: palette, .journal: journal], storage: storage)
    }

    private func makeStorage() -> FakeShortcutStorage {
        let storage = FakeShortcutStorage()
        storage.values = [palette.rawValue: ctrlOptT, journal.rawValue: ctrlOptJ]
        return storage
    }

    @Test func acceptedShortcutIsKeptWithoutExtraWrites() {
        let storage = makeStorage()
        let assignment = makeAssignment(storage)
        storage.values[palette.rawValue] = ctrlOptK  // the recorder saved it
        assignment.didRecord(ctrlOptK, for: .palette)

        #expect(storage.values[palette.rawValue] == ctrlOptK)
        #expect(storage.writes.isEmpty)
        #expect(assignment.viewModel.shortcut(for: .palette) == ctrlOptK.keyCombo)
        #expect(assignment.viewModel.error(for: .palette) == nil)
    }

    @Test func rejectedDuplicateRollsBackToThePreviousShortcut() {
        let storage = makeStorage()
        let assignment = makeAssignment(storage)
        storage.values[palette.rawValue] = ctrlOptJ  // the recorder saved the journal's shortcut
        assignment.didRecord(ctrlOptJ, for: .palette)

        #expect(storage.values[palette.rawValue] == ctrlOptT)
        #expect(assignment.viewModel.shortcut(for: .palette) == ctrlOptT.keyCombo)
        #expect(assignment.viewModel.error(for: .palette) == "This shortcut is already used by the journal.")
    }

    @Test func rollbackSetsTheOtherActionsShortcutAgainAfterwards() {
        let storage = makeStorage()
        let assignment = makeAssignment(storage)
        storage.values[palette.rawValue] = ctrlOptJ
        assignment.didRecord(ctrlOptJ, for: .palette)

        // The library's rollback unregisters ⌃⌥J; writing it again for the journal registers it again.
        let tail = storage.writes.map { "\($0.name)=\($0.shortcut.map { "\($0.keyCombo)" } ?? "nil")" }
        #expect(tail == ["fakePalette=\(ctrlOptT.keyCombo)", "fakeJournal=\(ctrlOptJ.keyCombo)"])
    }

    @Test func resetToADefaultTheOtherActionHoldsRollsBack() {
        let storage = makeStorage()
        // Palette currently ⌃⌥K; its default ⌃⌥J is held by the journal.
        storage.values[palette.rawValue] = ctrlOptK
        let assignment = makeAssignment(storage)
        assignment.reset(.palette, to: ctrlOptJ)

        #expect(storage.values[palette.rawValue] == ctrlOptK)
        #expect(storage.values[journal.rawValue] == ctrlOptJ)
        #expect(storage.writes.last?.name == journal.rawValue)
        #expect(assignment.viewModel.error(for: .palette) == "This shortcut is already used by the journal.")
    }

    @Test func clearedShortcutCanBeAssignedLater() {
        let storage = makeStorage()
        let assignment = makeAssignment(storage)
        storage.values[palette.rawValue] = nil
        assignment.didRecord(nil, for: .palette)
        storage.values[palette.rawValue] = ctrlOptK
        assignment.didRecord(ctrlOptK, for: .palette)

        #expect(storage.values[palette.rawValue] == ctrlOptK)
        #expect(assignment.viewModel.shortcut(for: .palette) == ctrlOptK.keyCombo)
    }
}

// MARK: - Real library + Carbon probe

/// Integration tests against the real KeyboardShortcuts library.
/// They run inside the app process, so they use test-only names and unusual F-key combos
/// (never the real `togglePalette`/`openJournal`) and remove their UserDefaults keys afterwards.
@MainActor
@Suite(.serialized)
struct HotkeyLibraryTests {
    private let nameA = KeyboardShortcuts.Name("timeTrackerTest.hotkeyA")
    private let nameB = KeyboardShortcuts.Name("timeTrackerTest.hotkeyB")
    private static let allMods: NSEvent.ModifierFlags = [.control, .option, .shift, .command]
    private let comboX = KeyboardShortcuts.Shortcut(.f17, modifiers: allMods)
    private let comboY = KeyboardShortcuts.Shortcut(.f18, modifiers: allMods)
    private let comboZ = KeyboardShortcuts.Shortcut(.f19, modifiers: allMods)

    private func makeAssignment() -> HotkeyAssignment {
        HotkeyAssignment(names: [.palette: nameA, .journal: nameB])
    }

    /// H1: rolling back a rejected duplicate (A := Y while B holds Y) must leave B's Y registered.
    @Test func rejectedDuplicateKeepsTheOtherHotkeyRegistered() {
        defer { cleanUp() }
        KeyboardShortcuts.setShortcut(comboX, for: nameA)
        KeyboardShortcuts.setShortcut(comboY, for: nameB)
        #expect(!CarbonProbe.isFree(comboY), "probe sanity: B holds Y")
        let assignment = makeAssignment()

        KeyboardShortcuts.setShortcut(comboY, for: nameA)  // what the recorder does before calling us
        assignment.didRecord(comboY, for: .palette)

        #expect(KeyboardShortcuts.getShortcut(for: nameA) == comboX)
        #expect(KeyboardShortcuts.getShortcut(for: nameB) == comboY)
        #expect(!CarbonProbe.isFree(comboX), "A's restored X is registered")
        #expect(!CarbonProbe.isFree(comboY), "B's Y must still be registered after the rollback")
        #expect(assignment.viewModel.error(for: .palette) == "This shortcut is already used by the journal.")
    }

    /// Reset of A to a default that B holds behaves like a rejected duplicate.
    @Test func resetToTakenDefaultKeepsTheOtherHotkeyRegistered() {
        defer { cleanUp() }
        KeyboardShortcuts.setShortcut(comboX, for: nameA)
        KeyboardShortcuts.setShortcut(comboY, for: nameB)
        let assignment = makeAssignment()

        assignment.reset(.palette, to: comboY)

        #expect(KeyboardShortcuts.getShortcut(for: nameA) == comboX)
        #expect(!CarbonProbe.isFree(comboX))
        #expect(!CarbonProbe.isFree(comboY), "B's Y must still be registered after the Reset rollback")
    }

    @Test func clearedShortcutRegistersALaterOneWithoutRestart() {
        defer { cleanUp() }
        KeyboardShortcuts.setShortcut(comboX, for: nameA)
        KeyboardShortcuts.setShortcut(comboY, for: nameB)
        let assignment = makeAssignment()

        KeyboardShortcuts.setShortcut(nil, for: nameA)
        assignment.didRecord(nil, for: .palette)
        #expect(CarbonProbe.isFree(comboX), "cleared X is released")

        KeyboardShortcuts.setShortcut(comboZ, for: nameA)
        assignment.didRecord(comboZ, for: .palette)
        #expect(KeyboardShortcuts.getShortcut(for: nameA) == comboZ)
        #expect(!CarbonProbe.isFree(comboZ))
        #expect(!CarbonProbe.isFree(comboY))
    }

    private func cleanUp() {
        for name in [nameA, nameB] {
            KeyboardShortcuts.setShortcut(nil, for: name)
            UserDefaults.standard.removeObject(forKey: "KeyboardShortcuts_\(name.rawValue)")
        }
    }
}

/// Asks Carbon directly whether a combo is free in this process: registering it succeeds only
/// when nobody (here: the library) holds it. The probe unregisters its own registration at once.
@MainActor
enum CarbonProbe {
    static func isFree(_ shortcut: KeyboardShortcuts.Shortcut) -> Bool {
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(shortcut.carbonKeyCode),
            UInt32(shortcut.carbonModifiers),
            EventHotKeyID(signature: 0x5454_5052, id: 1),  // "TTPR"
            GetEventDispatcherTarget(),
            0,
            &ref
        )
        guard status == noErr, let ref else { return false }
        UnregisterEventHotKey(ref)
        return true
    }
}

// MARK: - Clear button

struct HotkeyRecorderLayoutTests {
    @Test func clearZoneIsTheTrailingStripOfTheRecorder() {
        let zone = HotkeyRecorderLayout.clearZone(in: CGRect(x: 0, y: 0, width: 130, height: 24))
        #expect(zone == CGRect(x: 102, y: 0, width: 28, height: 24))
    }

    @Test func clearZoneKeepsTheRecordersOrigin() {
        let zone = HotkeyRecorderLayout.clearZone(in: CGRect(x: 10, y: 4, width: 200, height: 30))
        #expect(zone == CGRect(x: 182, y: 4, width: 28, height: 30))
    }

    @Test func clearZoneNeverExceedsANarrowRecorder() {
        let zone = HotkeyRecorderLayout.clearZone(in: CGRect(x: 0, y: 0, width: 20, height: 24))
        #expect(zone == CGRect(x: 0, y: 0, width: 20, height: 24))
    }

    private let bounds = CGRect(x: 0, y: 0, width: 130, height: 24)
    private let middle = CGPoint(x: 60, y: 12)
    private let overCross = CGPoint(x: 120, y: 12)

    @Test func clickOnTheCrossClearsASetShortcut() {
        #expect(HotkeyRecorderLayout.click(at: overCross, in: bounds, hasShortcut: true, isRecording: false) == .clear)
        #expect(HotkeyRecorderLayout.click(at: overCross, in: bounds, hasShortcut: true, isRecording: true) == .clear)
    }

    @Test func clickOnTheCrossZoneWithoutAShortcutStartsRecording() {
        #expect(HotkeyRecorderLayout.click(at: overCross, in: bounds, hasShortcut: false, isRecording: false) == .focus)
    }

    @Test func clickOnTheFieldStartsRecordingWithOrWithoutAShortcut() {
        #expect(HotkeyRecorderLayout.click(at: middle, in: bounds, hasShortcut: true, isRecording: false) == .focus)
        #expect(HotkeyRecorderLayout.click(at: middle, in: bounds, hasShortcut: false, isRecording: false) == .focus)
    }

    @Test func clickOnTheFieldWhileRecordingKeepsRecording() {
        #expect(HotkeyRecorderLayout.click(at: middle, in: bounds, hasShortcut: true, isRecording: true) == .ignore)
    }

    @Test func clickOutsideTheFieldIsIgnored() {
        let outside = CGPoint(x: 200, y: 12)
        #expect(HotkeyRecorderLayout.click(at: outside, in: bounds, hasShortcut: true, isRecording: false) == .ignore)
    }
}

@MainActor
struct HotkeyClearTests {
    private let palette = KeyboardShortcuts.Name("fakePaletteClear")
    private let journal = KeyboardShortcuts.Name("fakeJournalClear")
    private let ctrlOptT = KeyboardShortcuts.Shortcut(.t, modifiers: [.control, .option])
    private let ctrlOptJ = KeyboardShortcuts.Shortcut(.j, modifiers: [.control, .option])

    @Test func clearRemovesTheShortcutAndLeavesTheOtherActionAlone() {
        let storage = FakeShortcutStorage()
        storage.values = [palette.rawValue: ctrlOptT, journal.rawValue: ctrlOptJ]
        let assignment = HotkeyAssignment(names: [.palette: palette, .journal: journal], storage: storage)

        assignment.clear(.palette)

        #expect(storage.values[palette.rawValue] == nil)
        #expect(storage.values[journal.rawValue] == ctrlOptJ)
        #expect(assignment.viewModel.shortcut(for: .palette) == nil)
        #expect(assignment.viewModel.shortcut(for: .journal) == ctrlOptJ.keyCombo)
        #expect(assignment.viewModel.error(for: .palette) == nil)
    }

    @Test func clearedComboCanGoToTheOtherActionAfterwards() {
        let storage = FakeShortcutStorage()
        storage.values = [palette.rawValue: ctrlOptT, journal.rawValue: ctrlOptJ]
        let assignment = HotkeyAssignment(names: [.palette: palette, .journal: journal], storage: storage)

        assignment.clear(.palette)
        storage.values[journal.rawValue] = ctrlOptT  // the recorder saves T for the journal
        assignment.didRecord(ctrlOptT, for: .journal)

        #expect(storage.values[journal.rawValue] == ctrlOptT)
        #expect(assignment.viewModel.error(for: .journal) == nil)
    }
}
