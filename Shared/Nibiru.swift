import SwiftUI

/// NIBIRU design tokens (SPEC §7.2). Shared by app + widget.
nonisolated enum Nibiru {
    // Pink accent — the only accent colour.
    static let pink = Color(hex: 0xFFA0D1)
    static let pinkBorder = Color(hex: 0xFF93D9)
    static let pinkText = Color(hex: 0xFFA4D7)
    static let pinkPressed = Color(hex: 0xE06AB8)
    static let hotPink = Color(hex: 0xDB2475)
    static let onPink = Color.black

    // Surfaces
    static let bg = Color.black
    static let surface = Color(hex: 0x0A0A0A)
    static let card = Color(hex: 0x111111)
    static let separator = Color(hex: 0x242424)
    static let text = Color.white
    static let textMuted = Color.white.opacity(0.6)

    static let danger = Color(hex: 0xFF6A6A)
    static let destructive = Color(hex: 0xE40014)
    static let purple = Color(hex: 0xC1A5FC)

    /// Star colours, in member order (colorIndex 0–7).
    static let stars: [Color] = [0xFFA0D1, 0xBCE7FF, 0xC1A5FC, 0xDDBB63,
                                 0xFFD268, 0x74CA3B, 0x6CCAFF, 0xF472B6].map { Color(hex: $0) }
    static func star(_ index: Int) -> Color { stars[((index % stars.count) + stars.count) % stars.count] }

    /// Approximate festival tints sampled from posters.
    static let festivalTints: [String: Color] = [
        "Galaxia": Color(hex: 0x21D7F9), "Nebula X": Color(hex: 0x2268A1),
        "Stardust": Color(hex: 0xED7F0F), "Retrograde": Color(hex: 0x630F90),
    ]

    enum Radius {
        static let sm: CGFloat = 20, base: CGFloat = 24, lg: CGFloat = 32, xl: CGFloat = 36
    }

    enum Space {
        static let xs: CGFloat = 4, s: CGFloat = 8, m: CGFloat = 12, l: CGFloat = 16
        static let xl: CGFloat = 24, xxl: CGFloat = 32, xxxl: CGFloat = 48
    }

    /// Numbers (countdown, metres, times): Space Grotesk, tabular digits.
    static func number(_ size: CGFloat, weight: Font.Weight = .bold) -> Font {
        .custom("Space Grotesk", size: size).weight(weight).monospacedDigit()
    }
}

extension Color {
    nonisolated init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

extension View {
    /// Display / section titles: SF bold, UPPERCASE, tracking −2%, tight leading.
    func nibiruDisplay(_ size: CGFloat = 34) -> some View {
        font(.system(size: size, weight: .bold))
            .textCase(.uppercase)
            .tracking(-0.02 * size)
    }
}
