import AppKit
import SwiftUI

/// Every color of the Luminous system (docs/v2/DESIGN.md frontmatter), named by role, with a light and a
/// blue-black dark value. Blue-black is the only dark theme (E03A-REQ-04).
///
/// TS analogy: a `const colors = { canvas: { light: "#EDF0F6", dark: "#06080D" }, ... } as const`
/// plus a union type of its keys. `CaseIterable` is like `Object.keys(colors)`.
enum ColorToken: CaseIterable, Sendable {
    // Surfaces: canvas, window, sunken, press, input (sunken), sidebar.
    case surfaceCanvas, surfaceCard, surfaceInset, surfaceSelected, surfaceInput, surfaceSidebar
    // Ink: ink, ink-2, ink-3, body (ink-2), ink-4.
    case textPrimary, textSecondary, textTertiary, textBody, textGhost
    // Accent and lines.
    case actionPrimary, onActionPrimary, accentSoft, accentText, borderGhost, hairline
    // Status.
    case danger, dangerSoft, success
    // Category slots.
    case categoryMeadow, categoryLilac, categoryMaize, categoryDeepTeal
    case categoryEmber, categorySlate, categoryClay, categoryGraphite
    // Live card (popover): the only saturated surface.
    case liveA, liveB, liveC, liveInk, liveStopInk

    /// Light value, `#RRGGBB` or `#RRGGBBAA`. The single place where hex values live.
    var hex: String { values.light }

    /// Blue-black dark value.
    var darkHex: String { values.dark }

    private var values: (light: String, dark: String) {
        switch self {
        case .surfaceCanvas: ("#EDF0F6", "#06080D")
        case .surfaceCard: ("#FFFFFF", "#101319")
        case .surfaceInset, .surfaceInput: ("#F4F6FA", "#0B0D13")
        case .surfaceSelected: ("#1633B114", "#8DAFFE17")
        case .surfaceSidebar: ("#F5F7FB", "#0B0D13")
        case .textPrimary: ("#121826", "#ECEEF3")
        case .textSecondary, .textBody: ("#4C5260", "#B7BBC3")
        case .textTertiary: ("#646975", "#9498A1")
        case .textGhost: ("#B4B7BF", "#494D55")
        case .actionPrimary: ("#1633B1", "#6C93F4")
        case .onActionPrimary: ("#FFFFFF", "#060E25")
        case .accentSoft: ("#E8EFFE", "#182544")
        case .accentText: ("#1A3AB8", "#8DAFFE")
        case .borderGhost: ("#12182621", "#C8D4FF24")
        case .hairline: ("#12182613", "#C8D4FF13")
        case .danger: ("#BA3538", "#ED7473")
        case .dangerSoft: ("#FBEBEB", "#ED74731F")
        case .success: ("#277A55", "#5DC291")
        case .categoryMeadow: ("#6A9148", "#79A057")
        case .categoryLilac: ("#9072BA", "#9F81CA")
        case .categoryMaize: ("#A57C13", "#B58B2B")
        case .categoryDeepTeal: ("#0F9D9A", "#24A6A3")
        case .categoryEmber: ("#C76D49", "#D17652")
        case .categorySlate: ("#4F86C3", "#5E96D4")
        case .categoryClay: ("#BB666F", "#CC757E")
        case .categoryGraphite: ("#70747E", "#888C96")
        case .liveA: ("#091C7C", "#071869")
        case .liveB: ("#1633B1", "#1633B1")
        case .liveC: ("#456FE9", "#3C67E8")
        case .liveInk: ("#FFFFFF", "#FFFFFF")
        case .liveStopInk: ("#091C7C", "#091C7C")
        }
    }

    /// Follows the window's appearance, like a CSS custom property redefined under `prefers-color-scheme`.
    var color: Color { Color.dynamic(light: hex, dark: darkHex) }

    /// The category token that backs a slot.
    static func category(_ tone: CategoryTone) -> ColorToken {
        switch tone {
        case .meadow: .categoryMeadow
        case .lilac: .categoryLilac
        case .maize: .categoryMaize
        case .deepTeal: .categoryDeepTeal
        case .ember: .categoryEmber
        case .slate: .categorySlate
        case .clay: .categoryClay
        case .graphite: .categoryGraphite
        }
    }
}

/// `extension Color` adds members to an existing type, like declaring extra
/// methods on `Array.prototype`, but type-safe and scoped to the module.
/// `static let` is a class-level constant, like `static readonly` in TS.
extension Color {
    static let surfaceCanvas = ColorToken.surfaceCanvas.color
    static let surfaceCard = ColorToken.surfaceCard.color
    static let surfaceInset = ColorToken.surfaceInset.color
    static let surfaceSelected = ColorToken.surfaceSelected.color
    static let surfaceInput = ColorToken.surfaceInput.color
    static let surfaceSidebar = ColorToken.surfaceSidebar.color
    static let textPrimary = ColorToken.textPrimary.color
    static let textSecondary = ColorToken.textSecondary.color
    static let textTertiary = ColorToken.textTertiary.color
    static let textBody = ColorToken.textBody.color
    static let textGhost = ColorToken.textGhost.color
    static let actionPrimary = ColorToken.actionPrimary.color
    static let onActionPrimary = ColorToken.onActionPrimary.color
    static let accentSoft = ColorToken.accentSoft.color
    static let accentText = ColorToken.accentText.color
    static let borderGhost = ColorToken.borderGhost.color
    static let hairline = ColorToken.hairline.color
    static let danger = ColorToken.danger.color
    static let dangerSoft = ColorToken.dangerSoft.color
    static let success = ColorToken.success.color
    static let liveA = ColorToken.liveA.color
    static let liveB = ColorToken.liveB.color
    static let liveC = ColorToken.liveC.color
    static let liveInk = ColorToken.liveInk.color
    static let liveStopInk = ColorToken.liveStopInk.color
}

extension Color {
    /// `#RRGGBB` or `#RRGGBBAA`; falls back to gray for anything else. Lives in the token layer,
    /// where literals are allowed.
    init(hex: String) {
        self.init(nsColor: NSColor.fromHex(hex))
    }

    /// One color with a light and a dark value, resolved per appearance.
    static func dynamic(light: String, dark: String) -> Color {
        let lightColor = NSColor.fromHex(light)
        let darkColor = NSColor.fromHex(dark)
        return Color(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? darkColor : lightColor
        })
    }
}

extension NSColor {
    /// sRGB color from `#RRGGBB` / `#RRGGBBAA`; gray for anything else.
    static func fromHex(_ hex: String) -> NSColor {
        let digits = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        guard digits.count == 6 || digits.count == 8, let value = UInt64(digits, radix: 16) else {
            return .gray
        }
        let rgb = digits.count == 8 ? value >> 8 : value
        let alpha = digits.count == 8 ? Double(value & 0xFF) / 255 : 1
        return NSColor(
            srgbRed: Double((rgb >> 16) & 0xFF) / 255,
            green: Double((rgb >> 8) & 0xFF) / 255,
            blue: Double(rgb & 0xFF) / 255,
            alpha: alpha
        )
    }
}
