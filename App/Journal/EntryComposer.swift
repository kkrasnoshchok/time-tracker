import SwiftUI
import TimeTrackerCore

/// The inline composer shared by "Add entry", editing a row, "+ Add note" and "+ Log" on a gap (E04).
///
/// The parent owns the editor through a `Binding`, so the draft survives when the list re-renders or the
/// composer moves to the other half of a midnight entry (like lifting form state up in React). The check
/// is derived on every render: the overlap warning and the disabled ⌘↩ follow the typed range.
/// Delete never asks: the window's undo toast offers ⌘Z instead (EXPERIENCE.md → Undo and overlap).
struct EntryComposer: View {
    @Binding var editor: EntryEditor
    let journal: JournalViewModel
    let now: Date
    let onClose: (TimeEntry?) -> Void
    @State private var problem: StoreError?

    var body: some View {
        let check = journal.check(editor)
        VStack(alignment: .leading, spacing: Space.x3) {
            EntryFormFields(
                editor: $editor,
                categories: journal.selectableCategories(keeping: editor.savedCategoryID),
                calendar: journal.calendar,
                now: now
            )
            status(check)
            if let problem {
                ErrorStrip(EntryProblem.message(problem), isDanger: true)
            }
            HStack(spacing: Space.x2) {
                Text("Draft is kept until you save or press Esc")
                    .typeRole(.caption)
                    .foregroundStyle(Color.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: Space.x2)
                if !editor.isNew {
                    Button("Delete", role: .destructive, action: delete)
                        .buttonStyle(.secondary)
                }
                Button("Cancel esc", role: .cancel) { onClose(nil) }
                    .buttonStyle(.secondary)
                    .keyboardShortcut(.cancelAction)
                Button("Save ⌘↩", action: save)
                    .buttonStyle(.primary)
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(!check.canSave)
            }
        }
        .padding(Space.x3)
        .background(Color.surfaceCard, in: RoundedRectangle(cornerRadius: Radius.card))
        .hairlineRing(RoundedRectangle(cornerRadius: Radius.card))
        .padding(.vertical, Space.x1)
        .onChange(of: editor.draft) { problem = nil }
    }

    /// The named overlap with "Trim to …", or why the draft cannot be saved.
    @ViewBuilder
    private func status(_ check: EntryEditorCheck) -> some View {
        let zone = journal.calendar.timeZone
        switch check {
        case .valid:
            EmptyView()
        case .invalid(let error):
            ErrorStrip(EntryProblem.message(error))
        case .overlap(let conflict, let allowsSave):
            ErrorStrip(
                conflict.message(timeZone: zone),
                isDanger: !allowsSave,
                action: conflict.trim.flatMap { window in
                    conflict.trimLabel(timeZone: zone).map { label in
                        (label: label, handler: { editor.trim(to: window) })
                    }
                }
            )
        }
    }

    private func save() {
        do {
            onClose(try journal.save(editor))
        } catch {
            problem = error
        }
    }

    private func delete() {
        guard let entry = journal.editableEntry(id: editor.id) else {
            problem = .notFound
            return
        }
        do {
            try journal.delete(entry)
            onClose(nil)
        } catch {
            problem = error
        }
    }
}
