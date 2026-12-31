import SwiftUI

/// Three grounds, each with an ink that reads on it. A city's half takes the one for the light outside.
enum Palette: String, CaseIterable, Sendable {
    case runway, harbour, press, court, kiosk

    struct Tone {
        let ground: Color
        let ink: Color
        init(_ ground: UInt32, _ ink: UInt32) {
            self.ground = Color(hex: ground)
            self.ink = Color(hex: ink)
        }
    }

    var title: String { rawValue.capitalized }

    var marker: Color {
        switch self {
        case .runway: Color(hex: 0xE3172D)
        case .harbour: Color(hex: 0xFF4A1C)
        case .press: Color(hex: 0xFF2D1A)
        case .court: Color(hex: 0xFF3B2F)
        case .kiosk: Color(hex: 0x2F5BFF)
        }
    }

    func tone(_ light: Light) -> Tone {
        switch (self, light) {
        case (.runway, .day): Tone(0xFFC917, 0x14130E)
        case (.runway, .low): Tone(0xF26B3A, 0x1A0D07)
        case (.runway, .night): Tone(0x14233B, 0xF4F1E6)
        case (.harbour, .day): Tone(0xBFE0E8, 0x06262E)
        case (.harbour, .low): Tone(0xF2917A, 0x2A0C06)
        case (.harbour, .night): Tone(0x0B3440, 0xDDF3F5)
        case (.press, .day): Tone(0xFFFFFF, 0x0B0B0B)
        case (.press, .low): Tone(0xB9BBBE, 0x0B0B0B)
        case (.press, .night): Tone(0x0B0B0B, 0xFFFFFF)
        case (.court, .day): Tone(0xD6E86B, 0x12240F)
        case (.court, .low): Tone(0xE07A4B, 0x210C03)
        case (.court, .night): Tone(0x14402F, 0xE6F5C9)
        case (.kiosk, .day): Tone(0xFFB3CB, 0x3B0416)
        case (.kiosk, .low): Tone(0xF0412F, 0x24040A)
        case (.kiosk, .night): Tone(0x4A0A1F, 0xFFD5E0)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double(hex >> 16 & 0xFF) / 255,
                  green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}

enum Numerals: String, CaseIterable, Sendable {
    case block, rounded, mono, serif

    var title: String { rawValue.capitalized }

    /// `poster` is for the big faces, where the block numerals can be squeezed and set taller.
    func font(size: CGFloat, poster: Bool) -> Font {
        switch self {
        case .block: .system(size: size, weight: .heavy).width(poster ? .compressed : .condensed)
        case .rounded: .system(size: size * 0.8, weight: .bold, design: .rounded)
        case .mono: .system(size: size * 0.72, weight: .semibold, design: .monospaced)
        case .serif: .system(size: size * 0.84, weight: .semibold, design: .serif)
        }
    }
}
