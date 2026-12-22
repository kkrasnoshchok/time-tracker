import SwiftUI
import TimeTrackerCore

/// The undo toast at bottom center: "Deleted “Inbox” 09:00–09:30 · Undo ⌘Z" for 6 s (J3).
///
/// It watches `journal.undo` (one level per window) like a `useEffect` on that value, and hides itself with a
/// cancellable `.task` timer. ⌘Z is bound only while the toast shows, so it does not take text undo away from
/// the composer and the search field the rest of the time.
struct UndoToastModifier: ViewModifier {
    let journal: JournalViewModel
    static let visibleSeconds = 6
    @State private var shown: JournalUndo?
    @State private var problem: StoreError?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                if let shown {
                    toast(shown)
                        .padding(.bottom, Space.x4)
                        .transition(.opacity)
                }
            }
            .animation(Motion.slow.animation(reduceMotion: reduceMotion), value: shown)
            .onChange(of: journal.undo) { _, undo in
                shown = undo
                problem = nil
            }
            .task(id: shown) {
                guard shown != nil else { return }
                try? await Task.sleep(for: .seconds(Self.visibleSeconds))
                if !Task.isCancelled { shown = nil }
            }
    }

    private func toast(_ undo: JournalUndo) -> some View {
        UndoToastView(
            message: problem.map(\.message) ?? undo.message(timeZone: journal.calendar.timeZone),
            isProblem: problem != nil,
            onUndo: perform
        )
    }

    private func perform() {
        do {
            try journal.undoLast()
            shown = nil
        } catch {
            problem = error
        }
    }
}

/// The toast itself, a pure view so it can be drawn without the timer.
struct UndoToastView: View {
    let message: String
    var isProblem = false
    let onUndo: () -> Void

    var body: some View {
        HStack(spacing: Space.x3) {
            Text(message)
                .typeRole(.body)
                .foregroundStyle(isProblem ? Color.danger : Color.textPrimary)
                .lineLimit(1)
            Button("Undo ⌘Z", action: onUndo)
                .buttonStyle(.secondary)
                .keyboardShortcut("z", modifiers: .command)
                .fixedSize()
        }
        .padding(.horizontal, Space.x3)
        .padding(.vertical, Space.x2)
        .background(Color.surfaceCard, in: RoundedRectangle(cornerRadius: Radius.row))
        .hairlineRing(RoundedRectangle(cornerRadius: Radius.row))
        .shadow(color: Color.textPrimary.opacity(0.18), radius: Space.x4, y: Space.x3)
        .accessibilityElement(children: .contain)
    }
}

extension View {
    func undoToast(journal: JournalViewModel) -> some View {
        modifier(UndoToastModifier(journal: journal))
    }
}
