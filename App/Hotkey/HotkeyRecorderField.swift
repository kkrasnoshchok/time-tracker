import AppKit
import KeyboardShortcuts
import SwiftUI

/// The library's recorder, with every click handled by a transparent view on top of it.
///
/// Two macOS 26 problems with clicks that reach the recorder (an `NSSearchField`) itself:
/// - The field's click gesture recognizer can call `NSWindow.endEditing(for:)` right after the click has
///   focused the field. The library takes that as "recording finished" and drops its key monitor, so the
///   field looks focused but types the keys as text. Seen only on a field that already shows a shortcut.
/// - While recording, the library's monitor swallows every mouse-up inside the field, and the system ⊗
///   button fires on mouse-up, so a click on it only focused the field.
///
/// `ClickCatcher` takes the mouse-down instead: it starts recording with `makeFirstResponder`, which
/// involves no gesture, or clears the shortcut. `HotkeyRecorderLayout.click` decides which.
struct HotkeyRecorderField: NSViewRepresentable {
    let name: KeyboardShortcuts.Name
    let onChange: (KeyboardShortcuts.Shortcut?) -> Void
    let onClear: () -> Void

    func makeNSView(context: Context) -> Container {
        Container(name: name, onChange: onChange, onClear: onClear)
    }

    func updateNSView(_ nsView: Container, context: Context) {
        nsView.onClear = onClear
    }

    /// Recorder plus the click catcher on top, laid out like one control.
    final class Container: NSView {
        var onClear: () -> Void
        private let name: KeyboardShortcuts.Name
        private let recorder: KeyboardShortcuts.RecorderCocoa
        private let catcher = ClickCatcher()

        init(name: KeyboardShortcuts.Name, onChange: @escaping (KeyboardShortcuts.Shortcut?) -> Void,
             onClear: @escaping () -> Void) {
            self.name = name
            self.onClear = onClear
            recorder = KeyboardShortcuts.RecorderCocoa(for: name, onChange: onChange)
            recorder.setAccessibilityIdentifier("hotkeyRecorder.\(name.rawValue)")
            super.init(frame: .zero)
            catcher.onMouseDown = { [weak self] point in self?.handleClick(at: point) }
            addSubview(recorder)
            addSubview(catcher)
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override var intrinsicContentSize: NSSize { recorder.intrinsicContentSize }

        override func layout() {
            super.layout()
            recorder.frame = bounds
            catcher.frame = bounds
        }

        private func handleClick(at point: CGPoint) {
            let click = HotkeyRecorderLayout.click(
                at: point,
                in: catcher.bounds,
                hasShortcut: KeyboardShortcuts.getShortcut(for: name) != nil,
                isRecording: recorder.currentEditor() != nil
            )
            switch click {
            case .clear: onClear()
            case .focus: window?.makeFirstResponder(recorder)
            case .ignore: break
            }
        }
    }

    /// Transparent view that takes every mouse-down over the recorder.
    final class ClickCatcher: NSView {
        var onMouseDown: (CGPoint) -> Void = { _ in }

        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

        override func mouseDown(with event: NSEvent) {
            onMouseDown(convert(event.locationInWindow, from: nil))
        }
    }
}
