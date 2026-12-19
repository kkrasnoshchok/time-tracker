import Testing
import Foundation
@testable import TTSpike

@Suite("HexColor")
struct HexColorTests {
    @Test func parsesSixDigitHexWithHash() {
        let c = HexColor.parse("#E8B84A")
        #expect(c == HexColor.RGB(r: 232, g: 184, b: 74))
    }

    @Test func parsesWithoutHashAndLowercase() {
        #expect(HexColor.parse("e8b84a") == HexColor.RGB(r: 232, g: 184, b: 74))
    }

    @Test func rejectsBadInput() {
        #expect(HexColor.parse("#12345") == nil)
        #expect(HexColor.parse("#GGGGGG") == nil)
        #expect(HexColor.parse("") == nil)
    }

    @Test func fractionsAreZeroToOne() {
        let c = HexColor.RGB(r: 255, g: 0, b: 51)
        #expect(c.fractions.r == 1.0)
        #expect(c.fractions.g == 0.0)
        #expect(abs(c.fractions.b - 0.2) < 0.0001)
    }
}

@Suite("LogLine")
struct LogLineTests {
    @Test func formatsTimestampEventAndDetail() {
        let date = Date(timeIntervalSince1970: 0)
        let line = LogLine.format(date: date, event: "notif.request", detail: "granted=true")
        #expect(line == "1970-01-01T00:00:00Z notif.request granted=true")
    }

    @Test func emptyDetailHasNoTrailingSpace() {
        let line = LogLine.format(date: Date(timeIntervalSince1970: 86_400), event: "launch", detail: "")
        #expect(line == "1970-01-02T00:00:00Z launch")
    }

    @Test func newlinesInDetailAreFlattened() {
        let line = LogLine.format(date: Date(timeIntervalSince1970: 0), event: "err", detail: "a\nb")
        #expect(!line.contains("\n"))
        #expect(line.hasSuffix("err a b"))
    }
}

@Suite("SpikeConfig")
struct SpikeConfigTests {
    @Test func defaultsToExtraSymbol() {
        let c = SpikeConfig.parse(arguments: ["TTSpike"])
        #expect(c.mode == .extra)
        #expect(c.glyph == .symbol)
    }

    @Test func parsesTheExtraGlyphVariants() {
        #expect(SpikeConfig.parse(arguments: ["TTSpike", "--glyph", "palette"]).glyph == .palette)
        #expect(SpikeConfig.parse(arguments: ["TTSpike", "--glyph", "symbolimage"]).glyph == .symbolimage)
    }

    @Test func parsesModeAndGlyph() {
        let c = SpikeConfig.parse(arguments: ["TTSpike", "--mode", "statusitem", "--glyph", "bitmap"])
        #expect(c.mode == .statusitem)
        #expect(c.glyph == .bitmap)
    }

    @Test func unknownValuesFallBackToDefaults() {
        let c = SpikeConfig.parse(arguments: ["TTSpike", "--mode", "nope", "--glyph"])
        #expect(c.mode == .extra)
        #expect(c.glyph == .symbol)
    }
}

@Suite("PixelStats")
struct PixelStatsTests {
    @Test func averagesOpaquePixelsAndIgnoresTransparent() {
        let rgba: [UInt8] = [255, 0, 0, 255, 0, 0, 0, 0, 255, 0, 0, 255]
        #expect(PixelStats.averageOpaque(rgba: rgba) == HexColor.RGB(r: 255, g: 0, b: 0))
    }

    @Test func nilWhenFullyTransparent() {
        #expect(PixelStats.averageOpaque(rgba: [0, 0, 0, 0]) == nil)
    }
}
