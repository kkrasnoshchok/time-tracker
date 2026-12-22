import SwiftUI
import TimeTrackerCore

/// The running entry in the popover (mockups M1/M2): live card with category, start, title, timer,
/// Stop ⌘. and Switch ⌃⌥T, then the always-visible note field.
struct RunningTimerView: View {
    let model: AppModel
    let entry: TimeEntry
    let noteRequest: UUID?
    let timeZone: TimeZone
    let onSwitch: () -> Void
    // `@State` with an initial value from props, like `useState(props.notes)`:
    // the initializer runs once, later prop changes do not reset it.
    @State private var notes: String
    @FocusState private var notesFocused: Bool

    init(model: AppModel, entry: TimeEntry, noteRequest: UUID?, timeZone: TimeZone, onSwitch: @escaping () -> Void) {
        self.model = model
        self.entry = entry
        self.noteRequest = noteRequest
        self.timeZone = timeZone
        self.onSwitch = onSwitch
        _notes = State(initialValue: entry.notes ?? "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x2) {
            LiveCard(model: model, entry: entry, timeZone: timeZone, onSwitch: onSwitch)
            notesEditor
            // ⌘. with focus in the note first leaves the field, the second press stops (OQ-25).
            Button("Stop timer") {
                if notesFocused { notesFocused = false } else { model.stopTimer() }
            }
            .keyboardShortcut(".", modifiers: .command)
            .frame(width: 0, height: 0)
            .opacity(0)
            .accessibilityHidden(true)
        }
    }

    /// Notes use the input field look (`InputFieldShell`) around a multiline `TextEditor`.
    /// `onChange` runs a side effect when `notes` changes, like `useEffect(..., [notes])`.
    private var notesEditor: some View {
        VStack(alignment: .leading, spacing: Space.x1) {
            InputFieldShell(
                isFocused: notesFocused,
                content: TextEditor(text: $notes)
                    .typeRole(.body)
                    .scrollContentBackground(.hidden)
                    .focused($notesFocused)
                    .accessibilityLabel("Note")
                    .frame(minHeight: 64, maxHeight: 64)
                    .onChange(of: notes) { _, newValue in
                        model.setNotes(newValue, for: entry)
                    }
            )
            .overlay(alignment: .topLeading) {
                if notes.isEmpty {
                    Text(PopoverText.notePlaceholder)
                        .typeRole(.body)
                        .foregroundStyle(Color.textTertiary)
                        .padding(.horizontal, Space.x3 + 5)
                        .padding(.top, Space.x2 + 1)
                        .allowsHitTesting(false)
                }
            }
            Text(PopoverText.noteMeta)
                .typeRole(.caption)
                .foregroundStyle(Color.textTertiary)
                .padding(.horizontal, Space.x1)
        }
        .defaultFocus($notesFocused, noteRequest != nil, priority: .userInitiated)
        .task(id: noteRequest) {
            guard noteRequest != nil else { return }
            notesFocused = false
            await Task.yield()
            if !Task.isCancelled { notesFocused = true }
        }
    }
}

/// The one saturated surface (DESIGN.md live-card): blue gradient with a corner glow, white ink.
private struct LiveCard: View {
    let model: AppModel
    let entry: TimeEntry
    let timeZone: TimeZone
    let onSwitch: () -> Void

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 11, style: .continuous) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space.x2) {
                LiveToken(name: PopoverText.categoryName(entry.category?.name),
                          storedHex: entry.category?.colorHex ?? "")
                Spacer(minLength: Space.x2)
                Text(PopoverText.since(entry.start, timeZone: timeZone))
                    .typeRole(.caption)
                    .opacity(0.85)
                    .tabularFigures()
            }
            Text(entry.title ?? PopoverText.categoryName(entry.category?.name))
                .typeRole(.title)
                .lineLimit(2)
                .padding(.top, Space.x3)
                .padding(.bottom, Space.x1)
            timer
            HStack(spacing: Space.x2) {
                Button(action: model.stopTimer) {
                    HStack(spacing: Space.x2) { Text("Stop"); KeyHint(keys: "⌘.") }
                }
                .buttonStyle(.live)
                .accessibilityLabel("Stop")
                Button(action: onSwitch) {
                    HStack(spacing: Space.x2) { Text("Switch"); KeyHint(keys: "⌃⌥T", onLive: true) }
                }
                .buttonStyle(.liveSecondary)
                .accessibilityLabel("Switch")
            }
            .padding(.top, Space.x3)
        }
        .padding(Space.x3)
        .foregroundStyle(Color.liveInk)
        .background {
            ZStack {
                LinearGradient(colors: [.liveB, .liveA], startPoint: .topLeading, endPoint: .bottomTrailing)
                RadialGradient(colors: [Color.liveC.opacity(0.7), .clear], center: .topTrailing,
                               startRadius: 0, endRadius: 220)
            }
            .clipShape(shape)
        }
    }

    /// Elapsed `h:mm` in the Light 44 pt numerals with the seconds at half size and 55% opacity,
    /// plus the «long» note once the timer has run 8 hours or more.
    private var timer: some View {
        let parts = DurationFormat.live(model.elapsed)
        let note = PopoverText.longNote(start: entry.start, now: model.now)
        return HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text(parts.hoursMinutes).typeRole(.timerDisplay)
            Text(parts.seconds).typeRole(.paletteInput).opacity(0.55)
            if let note {
                Text(note).typeRole(.caption).opacity(0.85).padding(.leading, Space.x2)
            }
        }
        .tabularFigures()
        .lineLimit(1)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(PopoverText.elapsedAccessibilityLabel(elapsed: model.elapsed, isLong: note != nil))
    }
}

/// Category token on the live card: translucent white pill, category dot, white text.
private struct LiveToken: View {
    let name: String
    let storedHex: String

    var body: some View {
        HStack(spacing: Space.x2) {
            CategoryDot(storedHex: storedHex)
            Text(name).typeRole(.caption).lineLimit(1)
        }
        .padding(.leading, Space.x1)
        .padding(.trailing, Space.x3)
        .padding(.vertical, Space.x1)
        .background(Color.liveInk.opacity(0.15), in: Capsule())
        .accessibilityLabel("Category \(name)")
    }
}
