import AppKit
import SwiftUI

/// A floating, Spotlight-style window. It can take keyboard focus without activating the app,
/// so the app you were working in stays frontmost and gets focus back when the panel closes.
final class PalettePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    /// Called when the panel stops being the key window (click elsewhere, app switch).
    var onResignKey: (() -> Void)?

    override func resignKey() {
        super.resignKey()
        onResignKey?()
    }

    init<Content: View>(rootView: Content) {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 680, height: 560),
            styleMask: [.borderless, .nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .floating
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        // Reduce Motion: no show/hide fade or zoom, whatever the system setting is.
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        // An NSHostingView installed directly as window content can resize the panel during layout.
        // The container owns the frame; SwiftUI can lay out its changing rows inside it.
        let container = NSView(frame: NSRect(origin: .zero, size: frame.size))
        let host = NSHostingView(rootView: rootView)
        host.sizingOptions = []
        host.frame = container.bounds
        host.autoresizingMask = [.width, .height]
        container.addSubview(host)
        contentView = container
    }

    /// Puts the panel in the upper third of the screen that currently holds the mouse.
    func centerOnActiveScreen() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        let origin = NSPoint(x: area.midX - frame.width / 2, y: area.maxY - frame.height - area.height * 0.18)
        setFrameOrigin(origin)
    }
}
