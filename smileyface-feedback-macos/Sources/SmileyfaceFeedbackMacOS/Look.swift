#if os(macOS)
import CoreText
import SwiftUI

/// The look of smileyface, as smileyface-dev's tokens, apart from the app's
/// look: light is ink #141414 on cream #FBFAF6 with white cards and line
/// #E4DFD2, dark #EDEDEF on ink #0A0A0B with cards #111113 and line #232326,
/// the yellow #FFC93C of the smiley in both. Light or dark as the device is.
struct Palette: Equatable {
    var background: Color
    var surface: Color
    var text: Color
    var muted: Color
    var line: Color
    var shadow: Color
    var barrier: Color
    var accent = Color(hex: 0xFFC93C)
    /// The accent while Send is pressed.
    var accentPressed = Color(hex: 0xFFD76A)
    var onAccent: Color
    var error: Color
    /// What stands on the error, e.g. the microphone while it listens.
    var onError: Color
    /// The border of the message while it has the focus, and the ring around it.
    var focus: Color
    var focusRing: Color
    var dark: Bool

    static let light = Palette(
        background: Color(hex: 0xFBFAF6), surface: Color(hex: 0xFFFFFF), text: Color(hex: 0x141414),
        muted: Color(hex: 0x5C5C62), line: Color(hex: 0xE4DFD2),
        shadow: Color(hex: 0x141414, opacity: 0.16), barrier: Color(hex: 0x0A0A0B, opacity: 0.32),
        onAccent: Color(hex: 0x141414), error: Color(hex: 0xD92D20), onError: Color(hex: 0xFFFFFF),
        focus: Color(hex: 0x141414), focusRing: Color(hex: 0xB45309, opacity: 0.28),
        dark: false)

    static let dark = Palette(
        background: Color(hex: 0x0A0A0B), surface: Color(hex: 0x111113), text: Color(hex: 0xEDEDEF),
        muted: Color(hex: 0xA1A1A6), line: Color(hex: 0x232326),
        shadow: Color(hex: 0x000000, opacity: 0.5), barrier: Color(hex: 0x050506, opacity: 0.6),
        onAccent: Color(hex: 0x0A0A0B), error: Color(hex: 0xFF6467), onError: Color(hex: 0x0A0A0B),
        focus: Color(hex: 0xEDEDEF), focusRing: Color(hex: 0xFFC93C, opacity: 0.28),
        dark: true)

    static func of(_ scheme: ColorScheme) -> Palette { scheme == .dark ? .dark : .light }
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB, red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255, opacity: opacity)
    }
}

/// Bricolage Grotesque for headings and Figtree for text, the fonts of
/// smileyface.dev, which the package brings with their licenses.
enum Fonts {
    /// Registers the fonts for the app's process, once.
    private static let registered: Void = {
        for name in ["BricolageGrotesque", "Figtree"] {
            if let url = Bundle.module.url(forResource: name, withExtension: "ttf", subdirectory: "Fonts") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }()

    static func heading(_ size: CGFloat) -> Font {
        _ = registered
        return .custom("Bricolage Grotesque", fixedSize: size).weight(.bold)
    }

    static func text(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        _ = registered
        return .custom("Figtree", fixedSize: size).weight(weight)
    }
}
#endif
