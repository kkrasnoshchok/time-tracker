import AppKit
import SwiftUI

/// Builds the colored glyph. `isTemplate = false` is the whole point of the NSImage variants.
enum Glyph {
    static var color: NSColor {
        let f = HexColor.parse(SpikeConstants.categoryHex)?.fractions ?? (r: 1, g: 0, b: 0)
        return NSColor(srgbRed: f.r, green: f.g, blue: f.b, alpha: 1)
    }

    /// Pre-colored bitmap: a filled circle in the category color, not a template.
    static func bitmap() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            color.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 3, dy: 3)).fill()
            return true
        }
        image.isTemplate = false
        return image
    }

    /// SF Symbol painted with the category color via palette configuration, not a template.
    static func symbol() -> NSImage {
        let config = NSImage.SymbolConfiguration(paletteColors: [color])
        let base = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: "category glyph")
        let image = base?.withSymbolConfiguration(config) ?? bitmap()
        image.isTemplate = false
        return image
    }

    static func image(for glyph: SpikeConfig.Glyph) -> NSImage {
        glyph == .bitmap ? bitmap() : symbol()  // symbol, palette and symbolimage all use the symbol image here
    }
}
