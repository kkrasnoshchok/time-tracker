import CoreGraphics

/// Decides the popover window frame from the measured content size. Pure, so it can be tested.
///
/// Why it exists: the `MenuBarExtra` window grows with its content but never shrinks back,
/// so after a timer stops the window stays tall and the part below the content is transparent.
enum PopoverSizing {
    /// The frame the window must have so it is exactly as big as its content, or `nil` when it already is.
    /// The popover hangs from the menu bar, so the top edge and the left edge stay where they are.
    static func frame(forContent content: CGSize, currentFrame: CGRect) -> CGRect? {
        guard content.width.isFinite, content.height.isFinite, content.width > 0, content.height > 0 else {
            return nil
        }
        let frame = CGRect(
            x: currentFrame.minX,
            y: currentFrame.maxY - content.height,
            width: content.width,
            height: content.height
        )
        return frame == currentFrame ? nil : frame
    }
}
