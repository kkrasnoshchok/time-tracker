import CoreGraphics

/// Geometry and click handling of the shortcut recorder, kept pure so it can be tested.
enum HotkeyRecorderLayout {
    /// What a mouse-down on the recorder should do.
    enum Click: Equatable {
        /// Remove the shortcut (the ⊗ button).
        case clear
        /// Start recording.
        case focus
        /// Leave the recorder as it is.
        case ignore
    }

    /// The recorder's cancel button sits at the trailing edge and is about 24 pt wide.
    static let clearZoneWidth: CGFloat = 28

    /// The part of the recorder that hosts the ⊗ button.
    static func clearZone(in bounds: CGRect) -> CGRect {
        let width = min(clearZoneWidth, bounds.width)
        return CGRect(x: bounds.maxX - width, y: bounds.minY, width: width, height: bounds.height)
    }

    /// The ⊗ is shown only while a shortcut is set. A click during recording must not restart it,
    /// because restarting ends the current recording first.
    static func click(at point: CGPoint, in bounds: CGRect, hasShortcut: Bool, isRecording: Bool) -> Click {
        guard bounds.contains(point) else { return .ignore }
        if hasShortcut, clearZone(in: bounds).contains(point) { return .clear }
        return isRecording ? .ignore : .focus
    }
}
