import SwiftUI
import UIKit

/// Undelivered's look: old paper, kraft envelopes, post-office red, ink.
/// Group colours are wax-seal tones and stay clear of other word games' palettes.
enum Theme {
    static let paper = Color(hex: 0xF4EEE2)
    static let card = Color(hex: 0xFBF8F1)
    static let kraft = Color(hex: 0xD8C3A0)
    static let kraftDark = Color(hex: 0x9E845E)
    static let line = Color(hex: 0xE2D8C6)
    static let ink = Color(hex: 0x23201C)
    static let quiet = Color(hex: 0x6B6257)

    static let postRed = Color(hex: 0xB23A2E)
    static let postRedDark = Color(hex: 0x86291F)

    /// Wax-seal colour per difficulty tier.
    static func tier(_ tier: Int) -> Color {
        switch tier {
        case 1: return Color(hex: 0xB8935A)  // brass
        case 2: return Color(hex: 0x5F7F64)  // moss
        case 3: return Color(hex: 0xB23A2E)  // post-office red
        default: return Color(hex: 0x34466E) // ink navy
        }
    }

    /// Headlines: the system serif (New York).
    static func title(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .serif)
    }

    /// Letter text: serif italic, a hand-written feel without a custom font.
    static func hand(_ size: CGFloat) -> Font {
        .system(size: size, weight: .regular, design: .serif).italic()
    }

    static func body(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// Small caps-style labels (postmarks, sections).
    static func label(_ size: CGFloat) -> Font {
        .system(size: size, weight: .semibold, design: .monospaced)
    }

    /// Card words: typed address labels.
    static func tile(_ size: CGFloat) -> Font {
        .system(size: size, weight: .bold, design: .monospaced)
    }

    /// Buttons and counters.
    static func ui(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(uiColor: UIColor(hex: hex))
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255
        let g = CGFloat((hex >> 8) & 0xFF) / 255
        let b = CGFloat(hex & 0xFF) / 255
        self.init(red: r, green: g, blue: b, alpha: 1)
    }
}

// MARK: - Buttons

struct PrimaryButtonStyle: ButtonStyle {
    var height: CGFloat = 60

    func makeBody(configuration: Configuration) -> some View {
        PrimaryButtonBody(configuration: configuration, height: height)
    }
}

private struct PrimaryButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let height: CGFloat
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(Theme.ui(19, .heavy))
            .foregroundStyle(Theme.card)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(isEnabled ? Theme.postRed : Theme.kraft)
                    .shadow(color: isEnabled ? Theme.postRedDark : Theme.kraftDark, radius: 0, x: 0,
                            y: configuration.isPressed ? 1 : 4)
            )
            .offset(y: configuration.isPressed ? 3 : 0)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    var height: CGFloat = 52

    func makeBody(configuration: Configuration) -> some View {
        SecondaryButtonBody(configuration: configuration, height: height)
    }
}

private struct SecondaryButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let height: CGFloat
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(Theme.ui(16, .bold))
            .foregroundStyle(Theme.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.line, lineWidth: 2))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45)
    }
}
