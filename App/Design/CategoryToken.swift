import SwiftUI

/// Pill with the category name on the slot color mixed into the window surface: 13% in light,
/// 20% in blue-black dark (DESIGN.md, Colors). Text stays ink; a dot in the category color leads.
/// Like a `<Tag color={tone}>{name}</Tag>` React component.
struct CategoryToken: View {
    let name: String
    let storedHex: String

    /// Share of the slot color in the background, from the design contract.
    static let tintFraction = 0.13
    static let darkTintFraction = 0.20

    /// Pill background as a hex string, so tests can pin it without rendering.
    static func backgroundHex(storedHex: String, dark: Bool = false) -> String {
        CategoryTone(storedHex: storedHex).tintedHex(
            over: dark ? ColorToken.surfaceCard.darkHex : ColorToken.surfaceCard.hex,
            fraction: dark ? darkTintFraction : tintFraction,
            dark: dark
        )
    }

    private var background: Color {
        Color.dynamic(light: Self.backgroundHex(storedHex: storedHex),
                      dark: Self.backgroundHex(storedHex: storedHex, dark: true))
    }

    var body: some View {
        // DESIGN.md category-token: glyph circle in the category color, then the name in caption ink.
        HStack(spacing: 6) { // 6 has no spacing token; the mockup token gap
            CategoryDot(storedHex: storedHex)
            Text(name)
                .typeRole(.caption)
                .fontWeight(.medium)
                .foregroundStyle(Color.textPrimary)
                .lineLimit(1)
        }
        .padding(.leading, Space.x2)
        .padding(.trailing, Space.x3)
        .frame(minHeight: 26)
        .background(background, in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
    }
}
