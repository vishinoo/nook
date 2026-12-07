import SwiftUI
import CoreText

/// The handful of colours an LCD screen can show. Every sprite pixel maps onto one of these.
public struct Palette: Sendable {
    public let bg, off, light, mid, dark, frame, night, nightOff: Color

    /// Soft pastel green.
    public static let pastel = Palette(
        bg: Color(hex: 0xE2F2D3), off: Color(hex: 0xD7EAC6), light: Color(hex: 0xF3FAEB),
        mid: Color(hex: 0xA9D08F), dark: Color(hex: 0x3B5537), frame: Color(hex: 0xCDE7B8),
        night: Color(hex: 0xB9D3A4), nightOff: Color(hex: 0xB0CA9A)
    )
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

public enum PixelFont {
    public static let name = "Silkscreen-Regular"
    private static let registered: Bool = {
        guard let url = Bundle.module.url(forResource: "Silkscreen-Regular", withExtension: "ttf") else { return false }
        return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()
    /// Safe to call many times (app and widget both call it).
    public static func register() { _ = registered }
}

extension Font {
    public static func pixel(_ size: CGFloat) -> Font {
        PixelFont.register()
        return .custom(PixelFont.name, fixedSize: size)
    }
}
