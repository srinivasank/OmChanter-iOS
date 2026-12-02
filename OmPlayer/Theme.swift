import SwiftUI

/// The Android app's saffron-on-paper palette, with its night variant for dark mode.
enum Theme {
    static let primary = dynamic(light: 0xE2782A, dark: 0xF0A060)
    static let onPrimary = dynamic(light: 0xFFFFFF, dark: 0x15110E)
    static let background = dynamic(light: 0xFBF6EF, dark: 0x15110E)
    static let surface = dynamic(light: 0xFFFFFF, dark: 0x231C17)
    static let onSurface = dynamic(light: 0x2B1D14, dark: 0xF3E9DF)
    static let muted = dynamic(light: 0x7A6A5E, dark: 0xB5A79B)
    static let tonal = dynamic(light: 0xFBE1CB, dark: 0x4A3324)
    static let onTonal = dynamic(light: 0x2B1D14, dark: 0xFBE1CB)
    static let night = Color(uiColor: uiColor(0x15110E))
    static let saffronLight = Color(uiColor: uiColor(0xF0A060))

    /// Keeps rows from stretching edge to edge on iPad.
    static let readableWidth: CGFloat = 720

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? uiColor(dark) : uiColor(light) })
    }

    private static func uiColor(_ hex: UInt32) -> UIColor {
        UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
