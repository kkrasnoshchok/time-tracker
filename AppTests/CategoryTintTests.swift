import Testing
@testable import TimeTracker

struct CategoryTintTests {
    @Test(arguments: [
        (CategoryTone.clay, "#FFFFFF", 0.0, "#FFFFFF"),
        (CategoryTone.clay, "#FFFFFF", 1.0, "#BB666F"),
        (CategoryTone.slate, "#FFFFFF", 1.0, "#4F86C3"),
        // Non-white base: catches swapped from/to channels.
        (CategoryTone.clay, "#000000", 0.5, "#5E3338"),
        // Fraction is clamped to 0...1.
        (CategoryTone.clay, "#FFFFFF", 2.0, "#BB666F"),
        (CategoryTone.clay, "#FFFFFF", -1.0, "#FFFFFF"),
        // Lowercase base is accepted.
        (CategoryTone.clay, "#ffffff", 0.0, "#FFFFFF"),
        // Invalid base falls back to the slot itself.
        (CategoryTone.clay, "zzz", 0.13, "#BB666F")
    ])
    func tintMixesSlotOverBase(tone: CategoryTone, base: String, fraction: Double, expected: String) {
        #expect(tone.tintedHex(over: base, fraction: fraction) == expected)
    }

    @Test func darkTintMixesTheDarkSlotValue() {
        #expect(CategoryTone.clay.tintedHex(over: "#000000", fraction: 1, dark: true) == "#CC757E")
    }
}

struct CategoryTokenTests {
    // DESIGN.md: slot color 13% into the window in light, 20% in dark.
    @Test func backgroundMixesTheSlotIntoTheWindow() {
        #expect(CategoryToken.tintFraction == 0.13)
        #expect(CategoryToken.darkTintFraction == 0.20)
        #expect(CategoryToken.backgroundHex(storedHex: "#FF453A")
            == CategoryTone.clay.tintedHex(over: "#FFFFFF", fraction: 0.13))
        #expect(CategoryToken.backgroundHex(storedHex: "#FF453A", dark: true)
            == CategoryTone.clay.tintedHex(over: "#101319", fraction: 0.20, dark: true))
    }

    @Test func unknownStoredHexFallsBackToGraphiteTint() {
        #expect(CategoryToken.backgroundHex(storedHex: "")
            == CategoryTone.graphite.tintedHex(over: "#FFFFFF", fraction: 0.13))
    }
}
