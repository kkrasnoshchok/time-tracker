import AppKit
import SwiftUI

/// Applies `PopoverSizing` to the `MenuBarExtra` window. The window is found through a view placed in
/// the content (`PopoverWindowProbe`), like a ref to a DOM node in React.
@MainActor
final class PopoverWindowFitter {
    weak var window: NSWindow?

    /// Call with the content's measured size whenever it changes.
    func fit(toContent content: CGSize) {
        guard let window, let frame = PopoverSizing.frame(forContent: content, currentFrame: window.frame) else {
            return
        }
        window.setFrame(frame, display: true)
    }
}

/// Invisible view that hands its host window to the fitter once it is attached.
struct PopoverWindowProbe: NSViewRepresentable {
    let fitter: PopoverWindowFitter

    final class Probe: NSView {
        weak var fitter: PopoverWindowFitter?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            fitter?.window = window
        }
    }

    func makeNSView(context: Context) -> Probe {
        let probe = Probe()
        probe.fitter = fitter
        return probe
    }

    func updateNSView(_ nsView: Probe, context: Context) {}
}
