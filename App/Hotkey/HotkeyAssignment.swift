import KeyboardShortcuts
import TimeTrackerCore

/// The library's per-name shortcut storage, behind a protocol so tests can swap it
/// (like injecting a fake `fetch` into a hook).
@MainActor
protocol ShortcutStorage {
    func shortcut(for name: KeyboardShortcuts.Name) -> KeyboardShortcuts.Shortcut?
    func setShortcut(_ shortcut: KeyboardShortcuts.Shortcut?, for name: KeyboardShortcuts.Name)
}

/// The real storage: the library's public `getShortcut`/`setShortcut`.
struct LibraryShortcutStorage: ShortcutStorage {
    func shortcut(for name: KeyboardShortcuts.Name) -> KeyboardShortcuts.Shortcut? {
        KeyboardShortcuts.getShortcut(for: name)
    }

    func setShortcut(_ shortcut: KeyboardShortcuts.Shortcut?, for name: KeyboardShortcuts.Name) {
        KeyboardShortcuts.setShortcut(shortcut, for: name)
    }
}

/// Glue between the Settings recorders, the library and Core's duplicate rule.
/// Core (`HotkeySettingsViewModel`) decides; this class keeps the library in line with the decision.
@MainActor
final class HotkeyAssignment {
    let viewModel: HotkeySettingsViewModel
    private let names: [HotkeyAction: KeyboardShortcuts.Name]
    private let storage: any ShortcutStorage

    init(
        names: [HotkeyAction: KeyboardShortcuts.Name] = [
            .palette: .togglePalette, .journal: .openJournal, .note: .openNote
        ],
        storage: any ShortcutStorage = LibraryShortcutStorage()
    ) {
        self.names = names
        self.storage = storage
        viewModel = HotkeySettingsViewModel(
            palette: names[.palette].flatMap(storage.shortcut(for:))?.keyCombo,
            journal: names[.journal].flatMap(storage.shortcut(for:))?.keyCombo,
            note: names[.note].flatMap(storage.shortcut(for:))?.keyCombo
        )
    }

    /// Call after the library has already saved `shortcut` for `action` (the recorder does that first).
    /// A rejected shortcut is rolled back to the previous one.
    ///
    /// The library's `setShortcut` unregisters the name's old shortcut unconditionally, so the rollback
    /// also unregisters the combo the other action still holds, and that global hotkey goes dead.
    /// Setting the other action's shortcut again registers it again (public API only).
    func didRecord(_ shortcut: KeyboardShortcuts.Shortcut?, for action: HotkeyAction) {
        guard let name = names[action] else { return }
        let previous = viewModel.shortcut(for: action)
        guard !viewModel.assign(shortcut?.keyCombo, to: action) else { return }
        storage.setShortcut(previous.map(KeyboardShortcuts.Shortcut.init), for: name)
        for other in HotkeyAction.allCases where other != action {
            guard let otherName = names[other], let combo = viewModel.shortcut(for: other) else { continue }
            storage.setShortcut(KeyboardShortcuts.Shortcut(combo), for: otherName)
        }
    }

    /// The Reset button: put the default back, then run it through the same rule as a recorded shortcut.
    func reset(_ action: HotkeyAction, to defaultShortcut: KeyboardShortcuts.Shortcut?) {
        guard let name = names[action] else { return }
        storage.setShortcut(defaultShortcut, for: name)
        didRecord(storage.shortcut(for: name), for: action)
    }

    /// The ⊗ button of the recorder: remove the shortcut and run it through the same rule as a recorded one.
    func clear(_ action: HotkeyAction) {
        guard let name = names[action] else { return }
        storage.setShortcut(nil, for: name)
        didRecord(nil, for: action)
    }

    func reset(_ action: HotkeyAction) {
        reset(action, to: names[action]?.defaultShortcut)
    }
}
