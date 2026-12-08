import SwiftUI

/// Every colour the app paints with: the same palette as the Android app's ui/Theme.kt.
struct Palette: Sendable {
    let dark: Bool
    let background: Color
    let card: Color
    let selectedCard: Color
    /// The ayah being recited and the Explore icons: lighter than selectedCard in the dark theme.
    let highlight: Color
    let title: Color
    let subtitle: Color
    let accent: Color
    let divider: Color
    let checkForeground: Color
    let selectedTitle: Color
    let selectedSubtitle: Color
    let navTop: Color
    let navBottom: Color
    let navBorder: Color
    let navForeground: Color
    let navSelected: Color
    let navIndicator: Color
    let navShadow: Color

    static let light = Palette(
        dark: false,
        background: Color(hex: 0xFFFEFA),
        card: Color(hex: 0xEFE8D9),
        selectedCard: Color(hex: 0x634E25),
        highlight: Color(hex: 0x634E25),
        title: Color(hex: 0x202624),
        subtitle: Color(hex: 0x46524F),
        accent: Color(hex: 0x157E7B),
        divider: Color(hex: 0xF2EEE5),
        checkForeground: Color(hex: 0xFFFEFA),
        selectedTitle: Color(hex: 0xFFFEFA),
        selectedSubtitle: Color(hex: 0xE9E1D3),
        navTop: Color(hex: 0xFFFEFA, opacity: 0xF7 / 255),
        navBottom: Color(hex: 0xFFFEFA),
        navBorder: Color(hex: 0xF2EEE5),
        navForeground: Color(hex: 0x425553),
        navSelected: Color(hex: 0x125E5C),
        navIndicator: Color(hex: 0x125E5C, opacity: 0.1),
        navShadow: .clear
    )

    static let dark = Palette(
        dark: true,
        background: Color(hex: 0x111212),
        card: Color(hex: 0x172021),
        selectedCard: Color(hex: 0x285853),
        highlight: Color(hex: 0x6FB3AB),
        title: Color(hex: 0xF6F6F2),
        subtitle: Color(hex: 0xC4C9C7),
        accent: Color(hex: 0xC0A35C),
        divider: Color(hex: 0x242727),
        checkForeground: Color(hex: 0x1B3030),
        selectedTitle: Color(hex: 0xF6F6F2),
        selectedSubtitle: Color(hex: 0xC4C9C7),
        navTop: .black.opacity(0.32),
        navBottom: .black.opacity(0.58),
        navBorder: .white.opacity(0.14),
        navForeground: .white.opacity(0.68),
        navSelected: .white,
        navIndicator: .white.opacity(0.16),
        navShadow: .black.opacity(0.54)
    )
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette.dark
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

/// The app's fonts, the same files as the Android app (listed in Info.plist's UIAppFonts).
enum AppFont {
    /// Google Sans, cut to the Latin scripts; one weight, heavier text is synthesised.
    static func sans(_ size: CGFloat) -> Font { .custom("GoogleSans-Regular", size: size) }
    /// Noto Nastaliq Urdu, scaled to sit like the old Jameel Noori.
    static func urdu(_ size: CGFloat) -> Font { .custom("NotoNastaliqUrdu-Regular", size: size) }
    /// PDMS Saleem for the Quran's Arabic.
    static func quran(_ size: CGFloat) -> Font { .custom("_PDMS_Saleem_QuranFont", size: size) }
    /// QuranWBW's AlQuran Neo for the 16 line Quran (not in git; see CONTRIBUTING.md).
    static func indopak(_ size: CGFloat) -> Font { .custom("AlQuranNeo5x3-Arabic", size: size) }
    /// QUL's surah name font: the text "surah001" draws surah 1's banner.
    static func surahNames(_ size: CGFloat) -> Font { .custom("surah-name-v2", size: size) }
}
