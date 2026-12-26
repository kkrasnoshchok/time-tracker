import SwiftUI
import Testing
@testable import TimeTracker

struct DesignTokenTests {
    // Values copied by hand from docs/v2/DESIGN.md frontmatter (Luminous, light / blue-black dark).
    @Test(arguments: [
        (ColorToken.surfaceCanvas, "#EDF0F6", "#06080D"),
        (.surfaceCard, "#FFFFFF", "#101319"),
        (.surfaceInset, "#F4F6FA", "#0B0D13"),
        (.surfaceSelected, "#1633B114", "#8DAFFE17"),
        (.surfaceInput, "#F4F6FA", "#0B0D13"),
        (.surfaceSidebar, "#F5F7FB", "#0B0D13"),
        (.textPrimary, "#121826", "#ECEEF3"),
        (.textSecondary, "#4C5260", "#B7BBC3"),
        (.textTertiary, "#646975", "#9498A1"),
        (.textBody, "#4C5260", "#B7BBC3"),
        (.textGhost, "#B4B7BF", "#494D55"),
        (.actionPrimary, "#1633B1", "#6C93F4"),
        (.onActionPrimary, "#FFFFFF", "#060E25"),
        (.accentSoft, "#E8EFFE", "#182544"),
        (.accentText, "#1A3AB8", "#8DAFFE"),
        (.borderGhost, "#12182621", "#C8D4FF24"),
        (.hairline, "#12182613", "#C8D4FF13"),
        (.danger, "#BA3538", "#ED7473"),
        (.dangerSoft, "#FBEBEB", "#ED74731F"),
        (.success, "#277A55", "#5DC291"),
        (.categoryMeadow, "#6A9148", "#79A057"),
        (.categoryLilac, "#9072BA", "#9F81CA"),
        (.categoryMaize, "#A57C13", "#B58B2B"),
        (.categoryDeepTeal, "#0F9D9A", "#24A6A3"),
        (.categoryEmber, "#C76D49", "#D17652"),
        (.categorySlate, "#4F86C3", "#5E96D4"),
        (.categoryClay, "#BB666F", "#CC757E"),
        (.categoryGraphite, "#70747E", "#888C96"),
        // Live card, the only saturated surface (DESIGN.md live-a/b/c, live-ink, live-stop-ink).
        (.liveA, "#091C7C", "#071869"),
        (.liveB, "#1633B1", "#1633B1"),
        (.liveC, "#456FE9", "#3C67E8"),
        (.liveInk, "#FFFFFF", "#FFFFFF"),
        (.liveStopInk, "#091C7C", "#091C7C")
    ])
    func colorTokenMatchesDesignInBothThemes(token: ColorToken, light: String, dark: String) {
        #expect(token.hex == light)
        #expect(token.darkHex == dark)
    }

    @Test func tokenTableCoversEveryColor() {
        #expect(ColorToken.allCases.count == 33)
    }

    @Test(arguments: ColorToken.allCases)
    func dynamicColorResolvesPerAppearance(token: ColorToken) {
        let color = NSColor(token.color)
        #expect(color.resolvedHex(in: .aqua) == String(token.hex.prefix(7)))
        #expect(color.resolvedHex(in: .darkAqua) == String(token.darkHex.prefix(7)))
    }

    @Test func eightDigitHexCarriesAlpha() {
        let color = NSColor.fromHex("#1633B114")
        #expect(abs(color.alphaComponent - Double(0x14) / 255) < 0.001)
        #expect(NSColor.fromHex("nope") == .gray)
    }

    // MARK: Contrast (E03A-REQ-03): every text role on every surface it sits on, both themes.

    @Test(arguments: [
        (ColorToken.textPrimary, ColorToken.surfaceCard, 4.5),
        (.textPrimary, .surfaceCanvas, 4.5),
        (.textPrimary, .surfaceInset, 4.5),
        (.textSecondary, .surfaceCard, 4.5),
        (.textSecondary, .surfaceCanvas, 4.5),
        (.textSecondary, .surfaceInset, 4.5),
        (.textTertiary, .surfaceCard, 4.5),
        (.textTertiary, .surfaceCanvas, 4.5),
        (.textTertiary, .surfaceInset, 4.5),
        (.accentText, .accentSoft, 4.5),
        (.accentText, .surfaceCard, 4.5),
        (.onActionPrimary, .actionPrimary, 4.5),
        (.danger, .surfaceCard, 4.5),
        (.success, .surfaceCard, 4.5)
    ])
    func textRolesMeetTheContrastFloor(text: ColorToken, surface: ColorToken, floor: Double) {
        #expect(Contrast.ratio(text.hex, on: surface.hex) >= floor)
        #expect(Contrast.ratio(text.darkHex, on: surface.darkHex) >= floor)
    }

    @Test func dangerOnItsTranslucentSoftBackgroundMeetsTheFloor() {
        let light = Contrast.composite(ColorToken.dangerSoft.hex, over: ColorToken.surfaceCard.hex)
        let dark = Contrast.composite(ColorToken.dangerSoft.darkHex, over: ColorToken.surfaceCard.darkHex)
        #expect(Contrast.ratio(ColorToken.danger.hex, on: light) >= 4.5)
        #expect(Contrast.ratio(ColorToken.danger.darkHex, on: dark) >= 4.5)
    }

    @Test func contrastMathMatchesWCAGReferences() {
        #expect(abs(Contrast.ratio("#000000", on: "#FFFFFF") - 21) < 0.01)
        #expect(abs(Contrast.ratio("#777777", on: "#FFFFFF") - 4.48) < 0.01)
    }

    // MARK: Type and spacing

    // Feedback 2026-12-20: text was too small everywhere; small steps moved up, body back to 15 as in v1.
    @Test(arguments: [
        (TypeRole.timerDisplay, 44.0, 300, -0.035, 1.05),
        (.dayTotal, 30, 300, -0.035, 1.0),
        (.display, 30, 600, -0.025, 1.05),
        (.title, 18, 600, 0, 1.3),
        (.paletteInput, 22, 400, 0, 1.3),
        (.body, 15, 400, 0, 1.4),
        (.bodyEmphasis, 15, 600, 0, 1.4),
        (.control, 15, 500, 0, 1.2),
        (.caption, 13, 400, 0, 1.45),
        (.micro, 12, 500, 0, 1.2)
    ])
    func typeRoleMatchesTheMapping(role: TypeRole, size: Double, weight: Int, tracking: Double, line: Double) {
        #expect(role.size == size)
        #expect(role.weightValue == weight)
        #expect(role.tracking == tracking)
        #expect(role.lineHeight == line)
    }

    @Test(arguments: TypeRole.allCases)
    func everyRoleSitsOnTheScale(role: TypeRole) {
        #expect(TypeRole.scale.contains(role.size))
        #expect([300, 400, 500, 600].contains(role.weightValue))
        let negative = role.tracking < 0
        #expect(negative == [.timerDisplay, .dayTotal, .display].contains(role))
        #expect(role.isSerif == (role == .display))
    }

    @Test func scaleIsTheEnlargedSevenSteps() {
        #expect(TypeRole.scale == [12, 13, 15, 18, 22, 30, 44])
    }

    @Test func noRoleIsBelowTwelvePoints() {
        #expect(TypeRole.allCases.allSatisfy { $0.size >= 12 })
    }

    @Test func spacingAndRadiiMatchDesign() {
        let steps = [Space.x1, Space.x2, Space.x3, Space.x4, Space.x5, Space.x6, Space.x8, Space.x10]
        #expect(steps == [4, 8, 12, 16, 20, 24, 32, 40])
        #expect(Space.rowHeight == 44)
        #expect(Space.paletteFieldHeight == 62)
        #expect(Space.suggestionRowHeight == 44)
        #expect(Space.controlHeight == 32)
        #expect([Radius.input, Radius.row, Radius.card, Radius.panel, Radius.pill] == [7, 10, 14, 16, 9999])
        #expect(Radius.button == 7)
    }

    // MARK: Motion (E03A-REQ-05, -06)

    @Test(arguments: [
        (Motion.fast, 0.14), (.base, 0.16), (.slow, 0.18), (.spring, 0.18), (.press, 0.09), (.breathe, 2.4)
    ])
    func motionDurationsMatchDesign(token: Motion, seconds: Double) {
        #expect(token.duration == seconds)
        #expect(token.animation(reduceMotion: false) != nil)
    }

    @Test func reduceMotionDropsMovementAndKeepsFades() {
        #expect(Motion.spring.animation(reduceMotion: true) == nil)
        #expect(Motion.press.animation(reduceMotion: true) == nil)
        #expect(Motion.breathe.animation(reduceMotion: true) == nil)
        #expect(Motion.fast.animation(reduceMotion: true) != nil)
        #expect(Motion.pressScale(reduceMotion: true) == 1)
        #expect(Motion.pressScale(reduceMotion: false) == 0.97)
    }

    // MARK: Hairline

    @Test(arguments: [
        (HairlineVariant.standard, ColorSchemeContrast.standard, 0.05),
        (.palette, .standard, 0.10),
        (.standard, .increased, 0.30),
        (.palette, .increased, 0.40)
    ])
    func ringOpacityExact(variant: HairlineVariant, contrast: ColorSchemeContrast, expected: Double) {
        #expect(HairlineRing.opacity(variant: variant, contrast: contrast) == expected)
    }

    @Test(arguments: [HairlineVariant.standard, .palette])
    func increasedContrastIsStrictlyHigher(variant: HairlineVariant) {
        let normal = HairlineRing.opacity(variant: variant, contrast: .standard)
        let increased = HairlineRing.opacity(variant: variant, contrast: .increased)
        #expect(increased > normal)
    }

    @Test(arguments: CategoryTone.allCases)
    func toneHexComesFromItsToken(tone: CategoryTone) {
        #expect(tone.hex == ColorToken.category(tone).hex)
        #expect(tone.darkHex == ColorToken.category(tone).darkHex)
    }
}

extension NSColor {
    /// Test helper: `#RRGGBB` of this color resolved under one appearance.
    func resolvedHex(in name: NSAppearance.Name) -> String {
        var result = ""
        NSAppearance(named: name)?.performAsCurrentDrawingAppearance {
            result = Color(nsColor: self).hexString
        }
        return result
    }
}

/// WCAG 2 contrast on `#RRGGBB[AA]` hexes; translucent colors are composited first.
enum Contrast {
    static func ratio(_ text: String, on surface: String) -> Double {
        let lighter = max(luminance(composite(text, over: surface)), luminance(surface))
        let darker = min(luminance(composite(text, over: surface)), luminance(surface))
        return (lighter + 0.05) / (darker + 0.05)
    }

    static func composite(_ hex: String, over base: String) -> String {
        let top = NSColor.fromHex(hex), bottom = NSColor.fromHex(base)
        let alpha = top.alphaComponent
        func mix(_ upper: Double, _ lower: Double) -> Int {
            Int(((upper * alpha + lower * (1 - alpha)) * 255).rounded())
        }
        return String(format: "#%02X%02X%02X", mix(top.redComponent, bottom.redComponent),
                      mix(top.greenComponent, bottom.greenComponent), mix(top.blueComponent, bottom.blueComponent))
    }

    private static func luminance(_ hex: String) -> Double {
        let color = NSColor.fromHex(hex)
        func linear(_ value: Double) -> Double { value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(color.redComponent) + 0.7152 * linear(color.greenComponent)
            + 0.0722 * linear(color.blueComponent)
    }
}
