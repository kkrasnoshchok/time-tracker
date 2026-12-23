import KeyboardShortcuts
import SwiftUI
import TimeTrackerCore

struct MenuBarContent: View {
    let model: AppModel
    let onTogglePalette: () -> Void
    @State private var fitter = PopoverWindowFitter()

    var body: some View {
        VStack(alignment: .leading, spacing: Space.x3) {
            if let entry = model.running {
                // `.id` is like React's `key`: a new entry remounts the view, so `notes` state resets.
                RunningTimerView(model: model, entry: entry)
                    .id(entry.persistentModelID)
            } else {
                idle
            }
            if let message = model.errorMessage {
                ErrorStrip(message)
            }
            Divider()
            shortcutRow("Палитра", name: .togglePalette)
            shortcutRow("Журнал", name: .openJournal)
            HStack(spacing: Space.x2) {
                Button("Палитра") { onTogglePalette() }
                    .buttonStyle(.ghost).lineLimit(1).fixedSize()
                Button("Журнал") { AppRouter.shared.openJournal() }
                    .buttonStyle(.ghost).lineLimit(1).fixedSize()
                Spacer()
                Button("Выйти") { NSApp.terminate(nil) }
                    .buttonStyle(.ghost).lineLimit(1).fixedSize()
            }
        }
        .padding(Space.x4)
        .frame(width: 340)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color.surfaceCanvas)
        // The `MenuBarExtra` window never shrinks by itself, so we resize it to the content.
        .background(PopoverWindowProbe(fitter: fitter))
        .onGeometryChange(for: CGSize.self) { $0.size } action: { fitter.fit(toContent: $0) }
    }

    private var idle: some View {
        VStack(alignment: .leading, spacing: Space.x1) {
            Text(PopoverText.idleTitle)
                .typeRole(.bodyEmphasis)
                .foregroundStyle(Color.textPrimary)
            Text(PopoverText.idleHint(paletteShortcut: HotkeyService.shortcutDescription(for: .togglePalette)))
                .typeRole(.caption)
                .foregroundStyle(Color.textSecondary)
        }
    }

    private func shortcutRow(_ title: String, name: KeyboardShortcuts.Name) -> some View {
        HStack {
            Text("\(title): \(HotkeyService.shortcutDescription(for: name) ?? "не задан")")
                .typeRole(.caption)
                .foregroundStyle(Color.textSecondary)
            Spacer()
            Button("Изменить…") { AppRouter.shared.openSettings() }
                .buttonStyle(.ghost).lineLimit(1).fixedSize()
        }
    }
}
