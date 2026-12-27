import Foundation

/// Wires the global hotkeys to the palette and Journal windows for the lifetime of the app.
@MainActor
final class AppCoordinator {
    let palette: PaletteController
    private let statusItem: StatusItemController
    private var hotkey: HotkeyService?

    init(model: AppModel) {
        palette = PaletteController(model: model)
        statusItem = StatusItemController(model: model, onTogglePalette: { [palette] in palette.toggle() })
        hotkey = HotkeyService(
            onTogglePalette: { [palette] in palette.toggle() },
            onOpenJournal: { AppRouter.shared.openJournal(onToday: true) },
            onOpenNote: { [statusItem] in statusItem.openNote() }
        )
        #if DEBUG
        if let runs = PerfHarness.paletteRuns() { PerfHarness.start(runs: runs, palette: palette) }
        #endif
    }
}
