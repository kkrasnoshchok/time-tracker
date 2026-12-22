import CoreGraphics

/// Spacing scale on the 4px grid. Like a `const space = {...}` object in TS:
/// no magic numbers in views.
enum Space {
    /// Hairline gaps only, e.g. between stacked bar segments.
    static let x05: CGFloat = 2
    static let x1: CGFloat = 4
    static let x2: CGFloat = 8
    static let x3: CGFloat = 12
    static let x4: CGFloat = 16
    static let x5: CGFloat = 20
    static let x6: CGFloat = 24
    static let x8: CGFloat = 32
    static let x10: CGFloat = 40
    static let rowHeight: CGFloat = 44
    static let paletteFieldHeight: CGFloat = 62
    static let suggestionRowHeight: CGFloat = 44
    /// Buttons and segmented controls (DESIGN.md control-height, raised for the 15 pt control text).
    static let controlHeight: CGFloat = 32
}

/// Corner radii. `pill` is large enough to round any control fully.
enum Radius {
    static let input: CGFloat = 7
    /// Buttons: `rounded.sm` in DESIGN.md, like the mockup `.btn`.
    static let button: CGFloat = 7
    /// Key hints (`rounded.xs`).
    static let kbd: CGFloat = 5
    static let row: CGFloat = 10
    static let card: CGFloat = 14
    static let panel: CGFloat = 16
    static let pill: CGFloat = 9999
}
