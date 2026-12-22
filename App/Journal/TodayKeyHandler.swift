import Carbon
import SwiftUI

/// The Today key belongs to Entries even after focus leaves its list.
struct TodayKeyHandler: NSViewRepresentable {
    let action: (() -> Void)?

    func makeNSView(context: Context) -> MonitorView { MonitorView() }

    func updateNSView(_ view: MonitorView, context: Context) { view.action = action }

    final class MonitorView: NSView {
        var action: (() -> Void)?
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            stopMonitoring()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard event.modifierFlags.isDisjoint(with: [.command, .control, .option]),
                      let letter = event.charactersIgnoringModifiers, !letter.isEmpty else { return event }
                // In a non-Latin layout, the same physical key produces a different letter.
                let isNonASCII = letter.utf8.contains { $0 >= 128 }
                guard letter.lowercased() == "t" || (isNonASCII && event.keyCode == kVK_ANSI_T) else { return event }

                let eventWindow = event.window
                let handled = MainActor.assumeIsolated {
                    guard let self, let window = self.window, window === eventWindow,
                          let action = self.action, !(window.firstResponder is NSTextView) else { return false }
                    action()
                    return true
                }
                return handled ? nil : event
            }
        }

        func stopMonitoring() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }
    }

    static func dismantleNSView(_ view: MonitorView, coordinator: ()) {
        view.stopMonitoring()
    }
}
