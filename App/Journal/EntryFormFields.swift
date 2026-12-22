import SwiftUI
import TimeTrackerCore

/// The compact composer fields (DESIGN.md → Manual entry composer):
/// row 1 category token + title, row 2 day · start–end in field-mono with the live duration,
/// then presets 15m / 30m / 1h / Whole gap and the note.
///
/// The parent owns `editor`; `$editor` is a two-way `Binding`, i.e. `value` + `onChange` in one.
/// Every time rule (presets, ±5/±15 min, typed "HH:mm") lives in Core's `EntryEditor`.
struct EntryFormFields: View {
    @Binding var editor: EntryEditor
    let categories: [EntryCategory]
    let calendar: ReportCalendar
    let now: Date
    /// Like `useState` + `onFocus`/`onBlur` for one field: lets the notes shell draw its focus border.
    @FocusState private var notesFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            HStack(spacing: Space.x2) {
                categoryMenu
                InputField("Title", text: $editor.draft.title)
            }
            timeRow
            presets
            notesEditor
        }
    }

    private var selected: EntryCategory? {
        categories.first { $0.id == editor.draft.categoryID }
    }

    /// The token opens the category list, like the palette's chip (`←` or a click).
    private var categoryMenu: some View {
        Menu {
            ForEach(categories) { category in
                Button(category.name) { editor.draft.categoryID = category.id }
            }
        } label: {
            CategoryToken(name: selected?.name ?? "No category", storedHex: selected?.colorHex ?? "")
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel("Category, \(selected?.name ?? "none")")
    }

    private var timeRow: some View {
        HStack(spacing: Space.x2) {
            DatePicker(
                "Day",
                selection: Binding(get: { editor.draft.start }, set: { editor.move(toDay: $0, calendar: calendar) }),
                displayedComponents: .date
            )
            .datePickerStyle(.field)
            .labelsHidden()
            .fixedSize()
            ComposerTimeField(editor: $editor, field: .start, calendar: calendar)
            Text("–").typeRole(.body).foregroundStyle(Color.textSecondary)
            if editor.draft.end == nil {
                Text("now").typeRole(.body).fontWeight(.medium).monospaced().foregroundStyle(Color.textSecondary)
            } else {
                ComposerTimeField(editor: $editor, field: .end, calendar: calendar)
            }
            Text(hint)
                .typeRole(.caption)
                .foregroundStyle(Color.textSecondary)
                .lineLimit(1)
        }
    }

    /// "1 h 15 min · was 14:00 · ↑↓ ±5 min · ⇧ ±15" (J2).
    private var hint: String {
        var parts = [editor.durationLabel(now: now)]
        if let was = editor.wasLabel(calendar: calendar) { parts.append(was) }
        if editor.draft.end != nil { parts.append("↑↓ ±5 min · ⇧ ±15") }
        return parts.joined(separator: " · ")
    }

    private var presets: some View {
        HStack(spacing: Space.x2) {
            ForEach(EntryEditor.Preset.all, id: \.self) { preset in
                Button(preset.label) { editor.apply(preset) }
                    .buttonStyle(.secondary)
                    .disabled(!editor.canApply(preset))
            }
        }
    }

    private var notesEditor: some View {
        InputFieldShell(
            isFocused: notesFocused,
            content: TextEditor(text: $editor.draft.notes)
                .focused($notesFocused)
                .scrollContentBackground(.hidden)
                .frame(minHeight: Space.x10 + Space.x4, maxHeight: Space.x10 * 3)
                .accessibilityLabel("Note")
        )
        .onAppear { if editor.focus == .note { notesFocused = true } }
    }
}

/// One "HH:mm" time field in field-mono: ↑↓ move it ±5 min, ⇧↑↓ ±15 min; typed text applies on
/// Return or when focus leaves, and malformed text snaps back to the saved value.
struct ComposerTimeField: View {
    @Binding var editor: EntryEditor
    let field: EntryEditor.TimeField
    let calendar: ReportCalendar
    @State private var text = ""
    @State private var keyMonitor: Any?
    @FocusState private var focused: Bool

    var body: some View {
        let clock = editor.clockText(field, calendar: calendar)
        TextField(field == .start ? "Start" : "End", text: $text)
            .textFieldStyle(.plain)
            .typeRole(.body)
            .fontWeight(.medium)
            .monospaced()
            .multilineTextAlignment(.center)
            .frame(width: Space.x10 + Space.x2)
            .padding(.vertical, Space.x1)
            .background(Color.surfaceInput, in: RoundedRectangle(cornerRadius: Radius.input))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.input)
                    .strokeBorder(InputAppearance.borderToken(isFocused: focused).color, lineWidth: 1)
            }
            .focused($focused)
            .onSubmit(commit)
            .onChange(of: text) {
                if focused, text.count == 5, text != clock { _ = editor.setTime(field, text: text, calendar: calendar) }
            }
            .onChange(of: focused) {
                if focused { monitorArrows() } else {
                    stopMonitoringArrows()
                    commit()
                }
            }
            .onDisappear { stopMonitoringArrows() }
            .onChange(of: clock, initial: true) { _, value in text = value }
            .accessibilityLabel(field == .start ? "Start time" : "End time")
            .accessibilityValue(clock)
    }

    // The AppKit field editor handles arrow keys before SwiftUI receives onKeyPress.
    private func monitorArrows() {
        stopMonitoringArrows()
        guard let window = NSApp.keyWindow else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak window] event in
            let key = event.specialKey
            let modifiers = event.modifierFlags
            guard let window, event.window === window, key == .upArrow || key == .downArrow,
                  modifiers.isDisjoint(with: [.command, .control, .option]) else { return event }
            MainActor.assumeIsolated {
                commit()
                let minutes = EntryEditor.nudgeMinutes(shift: modifiers.contains(.shift))
                editor.nudge(field, by: key == .upArrow ? minutes : -minutes)
            }
            return nil
        }
    }

    private func stopMonitoringArrows() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    private func commit() {
        if text != editor.clockText(field, calendar: calendar), !editor.setTime(field, text: text, calendar: calendar) {
            text = editor.clockText(field, calendar: calendar)
        }
    }
}
