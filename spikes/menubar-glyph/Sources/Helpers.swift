import Foundation

/// Pure helpers, unit-tested. Synthetic data only (INV-12).
enum HexColor {
    struct RGB: Equatable, Sendable {
        let r: UInt8
        let g: UInt8
        let b: UInt8

        var fractions: (r: Double, g: Double, b: Double) {
            (Double(r) / 255, Double(g) / 255, Double(b) / 255)
        }
    }

    /// `#E8B84A` or `e8b84a` -> RGB; nil for anything else.
    static func parse(_ text: String) -> RGB? {
        var s = text
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let value = UInt32(s, radix: 16) else { return nil }
        return RGB(r: UInt8((value >> 16) & 0xFF), g: UInt8((value >> 8) & 0xFF), b: UInt8(value & 0xFF))
    }
}

enum LogLine {
    /// `2026-12-16T10:00:00Z event detail`. The date is passed in, no clock read here.
    static func format(date: Date, event: String, detail: String) -> String {
        let stamp = date.formatted(.iso8601.year().month().day().time(includingFractionalSeconds: false).timeZone(separator: .omitted))
        let flat = detail.replacingOccurrences(of: "\n", with: " ")
        return flat.isEmpty ? "\(stamp) \(event)" : "\(stamp) \(event) \(flat)"
    }
}

struct SpikeConfig: Equatable, Sendable {
    enum Mode: String, Sendable { case extra, statusitem }
    enum Glyph: String, Sendable { case symbol, bitmap, palette, symbolimage }

    var mode: Mode = .extra
    var glyph: Glyph = .symbol

    /// `--mode extra|statusitem`, `--glyph symbol|bitmap|palette|symbolimage`; anything else keeps the default.
    static func parse(arguments: [String]) -> SpikeConfig {
        var config = SpikeConfig()
        var i = 0
        while i < arguments.count {
            let next = i + 1 < arguments.count ? arguments[i + 1] : nil
            switch arguments[i] {
            case "--mode": if let next, let m = Mode(rawValue: next) { config.mode = m }
            case "--glyph": if let next, let g = Glyph(rawValue: next) { config.glyph = g }
            default: break
            }
            i += 1
        }
        return config
    }
}

enum SpikeConstants {
    /// Synthetic category color from the plan.
    static let categoryHex = "#E8B84A"
    static let logDirectory = "/tmp/tt-spike-menubar"
    static let logPath = "/tmp/tt-spike-menubar/log.txt"
}

enum PixelStats {
    /// Average RGB (0-255) over pixels with alpha above 0.5, from premultiplied-or-not RGBA bytes. nil if none.
    static func averageOpaque(rgba: [UInt8]) -> HexColor.RGB? {
        var r = 0, g = 0, b = 0, n = 0
        var i = 0
        while i + 3 < rgba.count {
            let a = Int(rgba[i + 3])
            if a > 127 {
                // un-premultiply
                r += min(255, Int(rgba[i]) * 255 / a)
                g += min(255, Int(rgba[i + 1]) * 255 / a)
                b += min(255, Int(rgba[i + 2]) * 255 / a)
                n += 1
            }
            i += 4
        }
        guard n > 0 else { return nil }
        return HexColor.RGB(r: UInt8(r / n), g: UInt8(g / n), b: UInt8(b / n))
    }
}
