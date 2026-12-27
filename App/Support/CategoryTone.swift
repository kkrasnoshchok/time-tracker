import Foundation

/// One of the eight Luminous category slots (DESIGN.md, Colors). Stored `colorHex` values are never
/// rewritten; they are mapped to a slot at render time (OQ-19: raw hex stored, slot mapped at render).
/// Graphite is the neutral slot, reserved for "Other", so it comes last when a new category picks a slot.
enum CategoryTone: String, CaseIterable, Sendable {
    case meadow, lilac, maize, deepTeal, ember, slate, clay, graphite

    /// Order used to break exact distance ties and to pick the next free slot: earlier wins.
    static let tieBreakOrder: [CategoryTone] = [.meadow, .lilac, .maize, .deepTeal, .ember, .slate, .clay, .graphite]

    /// Hex comes from the design token layer, not from literals here. The light value is what is stored.
    var hex: String { ColorToken.category(self).hex }

    var darkHex: String { ColorToken.category(self).darkHex }

    /// The bright hexes Core assigns to new categories, each pinned to its own slot.
    private static let coreDefaults: [String: CategoryTone] = [
        "#0A84FF": .slate, "#30D158": .meadow, "#FF9F0A": .ember, "#FF453A": .clay,
        "#BF5AF2": .lilac, "#64D2FF": .deepTeal, "#FFD60A": .maize, "#AC8E68": .graphite
    ]

    /// The eight v1 tone hexes the v1 swatch picker stored, each pinned to its own v2 slot. Without this
    /// the muted v1 tones (lagoon, slate, plum) would all fall to Graphite by distance.
    private static let v1Tones: [String: CategoryTone] = [
        "#B4705A": .ember, "#B8964A": .maize, "#8A9A6A": .meadow, "#5F8A88": .deepTeal,
        "#6F86A0": .slate, "#8D6F8F": .lilac, "#B88A8A": .clay, "#7A7570": .graphite
    ]

    /// Display name in the slot picker and the palette ("next free color: Clay").
    var displayName: String {
        switch self {
        case .meadow: "Meadow"
        case .lilac: "Lilac"
        case .maize: "Maize"
        case .deepTeal: "Deep teal"
        case .ember: "Ember"
        case .slate: "Slate"
        case .clay: "Clay"
        case .graphite: "Graphite"
        }
    }

    init(storedHex: String) {
        let key = storedHex.uppercased()
        if let tone = Self.coreDefaults[key] ?? Self.v1Tones[key] {
            self = tone
        } else if let rgb = Self.rgb(fromHex: key) {
            let lab = Oklab(rgb)
            var distances: [CategoryTone: Double] = [:]
            for tone in Self.allCases {
                if let toneRGB = Self.rgb(fromHex: tone.hex) {
                    distances[tone] = lab.distance(to: Oklab(toneRGB))
                }
            }
            self = Self.nearest(toDistances: distances)
        } else {
            self = .graphite
        }
    }

    /// Smallest distance wins; an exact tie goes to the earlier tone in `tieBreakOrder`.
    static func nearest(toDistances distances: [CategoryTone: Double]) -> CategoryTone {
        var best: (tone: CategoryTone, distance: Double)?
        for tone in tieBreakOrder {
            guard let distance = distances[tone] else { continue }
            if let current = best, distance >= current.distance { continue }
            best = (tone, distance)
        }
        return best?.tone ?? .graphite
    }

    /// Tone for a new category: the first tone in `tieBreakOrder` that no stored hex maps to.
    /// When all eight are used it cycles by how many categories exist (`count % 8`).
    /// Like picking the first unused key from an ordered list in TS, with a modulo fallback.
    /// The caller stores `result.hex`, which maps back to the same tone.
    static func nextFree(usedStoredHexes: [String]) -> CategoryTone {
        let used = Set(usedStoredHexes.map { CategoryTone(storedHex: $0) })
        if let free = tieBreakOrder.first(where: { !used.contains($0) }) {
            return free
        }
        return tieBreakOrder[usedStoredHexes.count % tieBreakOrder.count]
    }

    /// This tone mixed `fraction` (0...1) over a `#RRGGBB` base, per sRGB channel, rounded.
    /// Pure math, like a `mix(a, b, t)` helper in TS; an invalid base falls back to the tone itself.
    /// `dark` mixes the slot's dark value instead of the light one.
    func tintedHex(over baseHex: String, fraction: Double, dark: Bool = false) -> String {
        let toneHex = dark ? darkHex : hex
        guard let base = Self.rgb(fromHex: baseHex.uppercased()),
              let tone = Self.rgb(fromHex: toneHex) else { return toneHex }
        let amount = min(max(fraction, 0), 1)
        func channel(_ from: Double, _ to: Double) -> Int {
            Int(((from + (to - from) * amount) * 255).rounded())
        }
        return String(format: "#%02X%02X%02X",
                      channel(base.red, tone.red), channel(base.green, tone.green), channel(base.blue, tone.blue))
    }

    /// `#RRGGBB` only (leading `#` required, hex digits only).
    private static func rgb(fromHex hex: String) -> SRGB? {
        guard hex.hasPrefix("#") else { return nil }
        let digits = hex.dropFirst()
        guard digits.count == 6, digits.allSatisfy(\.isHexDigit),
              let value = UInt32(digits, radix: 16) else { return nil }
        return SRGB(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

private struct SRGB {
    let red: Double
    let green: Double
    let blue: Double
}

/// Oklab coordinates, so "nearest" matches perceived color difference.
private struct Oklab {
    let lightness: Double
    let greenRed: Double
    let blueYellow: Double

    init(_ rgb: SRGB) {
        func linear(_ channel: Double) -> Double {
            channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        let red = linear(rgb.red), green = linear(rgb.green), blue = linear(rgb.blue)
        let long = cbrt(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue)
        let medium = cbrt(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue)
        let short = cbrt(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue)
        lightness = 0.2104542553 * long + 0.7936177850 * medium - 0.0040720468 * short
        greenRed = 1.9779984951 * long - 2.4285922050 * medium + 0.4505937099 * short
        blueYellow = 0.0259040371 * long + 0.7827717662 * medium - 0.8086757660 * short
    }

    func distance(to other: Oklab) -> Double {
        let dLight = lightness - other.lightness
        let dGreenRed = greenRed - other.greenRed
        let dBlueYellow = blueYellow - other.blueYellow
        return (dLight * dLight + dGreenRed * dGreenRed + dBlueYellow * dBlueYellow).squareRoot()
    }
}
