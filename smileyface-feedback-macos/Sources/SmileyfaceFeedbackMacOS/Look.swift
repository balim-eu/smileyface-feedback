#if os(macOS)
import CoreText
import SwiftUI

/// The look of smileyface.dev, apart from the app's look: ink #141414, cream
/// #FBFAF6, paper #FFFFFF, line #E6E3DA and yellow #FFC93C. Dark mode follows
/// the dark sections of the website: ink background, cream text and yellow
/// buttons.
struct Palette: Equatable {
    var background: Color
    var surface: Color
    var text: Color
    var muted: Color
    var line: Color
    var shadow: Color
    var barrier: Color
    var accent = Color(hex: 0xFFC93C)
    var onAccent = Color(hex: 0x141414)
    var error: Color
    /// The border of the message while it has the focus, and the ring around it.
    var focus = Color(hex: 0xD9A300)
    var focusRing = Color(hex: 0xFFC93C, opacity: 0.35)
    var dark: Bool

    static let light = Palette(
        background: Color(hex: 0xFBFAF6), surface: Color(hex: 0xFFFFFF), text: Color(hex: 0x141414),
        muted: Color(hex: 0x6E6B62), line: Color(hex: 0xE6E3DA),
        shadow: Color(hex: 0x141414, opacity: 0.16), barrier: Color(hex: 0x141414, opacity: 0.32),
        error: Color(hex: 0xD92D20), dark: false)

    static let dark = Palette(
        background: Color(hex: 0x141414), surface: Color(hex: 0x1E1D1B), text: Color(hex: 0xFBFAF6),
        muted: Color(hex: 0xB8B4A8), line: Color(hex: 0x3A3833),
        shadow: Color(hex: 0x000000, opacity: 0.5), barrier: Color(hex: 0x000000, opacity: 0.6),
        error: Color(hex: 0xFF6467), focus: Color(hex: 0xFFC93C), focusRing: Color(hex: 0xFFC93C, opacity: 0.25),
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
