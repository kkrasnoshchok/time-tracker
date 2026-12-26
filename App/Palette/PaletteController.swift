import AppKit
import Observation
import SwiftUI
import TimeTrackerCore

@MainActor
@Observable
final class PalettePresentation {
    var isVisible = false
}

/// Owns the palette window and its view model; the hotkey and the menu bar both call `toggle()`.
@MainActor
final class PaletteController {
    private let viewModel: PaletteViewModel
    private let presentation = PalettePresentation()
    private var panel: PalettePanel?

    init(model: AppModel) {
        // A new category from the palette takes the first free category slot (E03A-REQ-20, OQ-19).
        let viewModel = PaletteViewModel(store: model.store) { CategoryTone.nextFree(usedStoredHexes: $0).hex }
        self.viewModel = viewModel
        let view = PaletteView(viewModel: viewModel, model: model, presentation: presentation) { [weak self] in
            self?.hide()
        }
        self.panel = PalettePanel(rootView: view)
        self.panel?.onResignKey = { [weak self] in self?.hide() }
    }

    func toggle() {
        if panel?.isVisible == true { hide() } else { show() }
    }

    func show() {
        PerfSignposts.beginPaletteOpen()
        viewModel.reset()
        panel?.centerOnActiveScreen()
        panel?.makeKeyAndOrderFront(nil)
        presentation.isVisible = panel?.isVisible == true
        Task { @MainActor [weak panel] in
            guard let panel, panel.isKeyWindow,
                  (panel.firstResponder as? NSTextView)?.isFieldEditor == true else { return }
            // Reopening a key panel can reuse its field editor without emitting a focus change.
            PerfSignposts.endPaletteOpen()
        }
    }

    func hide() {
        presentation.isVisible = false
        panel?.orderOut(nil)
    }
}
