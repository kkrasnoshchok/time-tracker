import KeyboardShortcuts
import SwiftUI
import TimeTrackerCore

/// The `Settings` scene is the app's preferences window (⌘,), like a `/settings` route.
/// The page is a card of hotkey rows on the canvas. The recorder itself is a system control and
/// keeps its look on purpose; only its label, hint and error line use the design tokens.
struct SettingsView: View {
    let store: TimeStore
    @Binding var zoneIdentifier: String
    @Binding var theme: AppTheme
    /// Last export failure; cleared by the next export attempt.
    @State private var exportProblem: String?
    @State private var hotkeys = HotkeySettingsViewModel(
        palette: KeyboardShortcuts.getShortcut(for: .togglePalette)?.keyCombo,
        journal: KeyboardShortcuts.getShortcut(for: .openJournal)?.keyCombo,
        note: KeyboardShortcuts.getShortcut(for: .openNote)?.keyCombo
    )

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x4) {
            Text("Hotkeys")
                .typeRole(.title)
                .foregroundStyle(Color.textPrimary)
            VStack(alignment: .leading, spacing: Space.x4) {
                recorder("Open palette", name: .togglePalette, action: .palette, resetTitle: "Reset to ⌃⌥T")
                recorder("Open journal", name: .openJournal, action: .journal, resetTitle: "Reset to ⌃⌥J")
                recorder("Add note", name: .openNote, action: .note, resetTitle: "Reset to ⌃⌥N")
                Text("Click the field and press a new shortcut. The cross in the field removes the hotkey.")
                    .typeRole(.caption)
                    .foregroundStyle(Color.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
            Picker("Appearance", selection: $theme) {
                ForEach(AppTheme.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }
            Text("Reports")
                .typeRole(.title)
                .foregroundStyle(Color.textPrimary)
            ReportTimeZonePicker(identifier: $zoneIdentifier)
                .card()
            Text("Export")
                .typeRole(.title)
                .foregroundStyle(Color.textPrimary)
            VStack(alignment: .leading, spacing: Space.x4) {
                HStack(spacing: Space.x3) {
                    Button("All entries CSV…") {
                        exportProblem = ExportActions.exportCSV(allRows(), scope: "All entries")
                    }
                    .buttonStyle(.secondary)
                }
                Text("All entries, no filters.")
                    .typeRole(.caption)
                    .foregroundStyle(Color.textSecondary)
                if let exportProblem {
                    ErrorStrip(exportProblem)
                }
                StoreBackupControls()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
        .padding(Space.x5)
        .frame(width: 440)
        .background(Color.surfaceCanvas)
    }

    /// A fresh view model has no filter, so this exports every entry.
    private func allRows() -> [ExportRow] {
        JournalViewModel(store: store, calendar: ReportTimeZone.calendar(for: zoneIdentifier)).exportRows()
    }

    /// `LabeledContent` is a label on the left and a control on the right in one row,
    /// like `<label>` + `<input>` in a flex row. The label is ours (token font); the recorder is the system one.
    private func recorder(
        _ title: String, name: KeyboardShortcuts.Name, action: HotkeyAction, resetTitle: String
    ) -> some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            LabeledContent {
                KeyboardShortcuts.Recorder(for: name) { apply($0, to: action, name: name) }
            } label: {
                Text(title).typeRole(.body).foregroundStyle(Color.textPrimary)
            }
            if let error = hotkeys.error(for: action) {
                ErrorStrip(error)
            }
            Button(resetTitle) {
                KeyboardShortcuts.reset(name)
                apply(KeyboardShortcuts.getShortcut(for: name), to: action, name: name)
            }
            .buttonStyle(.secondary)
        }
    }

    /// The library saves the shortcut before calling us, so on rejection we put the old one back.
    private func apply(_ shortcut: KeyboardShortcuts.Shortcut?, to action: HotkeyAction, name: KeyboardShortcuts.Name) {
        let previous = hotkeys.shortcut(for: action)
        if !hotkeys.assign(shortcut?.keyCombo, to: action) {
            KeyboardShortcuts.setShortcut(previous.map(KeyboardShortcuts.Shortcut.init), for: name)
        }
    }
}
