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

    /// The app's light and dark palettes: Rafeeq's, or the Quran app's royal blue (Brand.swift).
    static var light: Palette { Brand.quran ? quranLight : rafeeqLight }
    static var dark: Palette { Brand.quran ? quranDark : rafeeqDark }

    private static let rafeeqLight = Palette(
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

    private static let rafeeqDark = Palette(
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

    private static let quranLight = Palette(
        dark: false,
        background: Color(hex: 0xFAFBFF),
        card: Color(hex: 0xE9EEF8),
        selectedCard: Color(hex: 0x1E3A8A),
        highlight: Color(hex: 0x1E3A8A),
        title: Color(hex: 0x141B2D),
        subtitle: Color(hex: 0x4A5672),
        accent: Color(hex: 0x2F5BD8),
        divider: Color(hex: 0xE6EAF3),
        checkForeground: Color(hex: 0xFAFBFF),
        selectedTitle: Color(hex: 0xFAFBFF),
        selectedSubtitle: Color(hex: 0xDCE4F7),
        navTop: Color(hex: 0xFAFBFF, opacity: 0xF7 / 255),
        navBottom: Color(hex: 0xFAFBFF),
        navBorder: Color(hex: 0xE6EAF3),
        navForeground: Color(hex: 0x4A5672),
        navSelected: Color(hex: 0x1E3A8A),
        navIndicator: Color(hex: 0x1E3A8A, opacity: 0.1),
        navShadow: .clear
    )

    private static let quranDark = Palette(
        dark: true,
        background: Color(hex: 0x0D1117),
        card: Color(hex: 0x161D2B),
        selectedCard: Color(hex: 0x263B6B),
        highlight: Color(hex: 0x8FB0FF),
        title: Color(hex: 0xF3F5FA),
        subtitle: Color(hex: 0xB9C1D3),
        accent: Color(hex: 0x7FA6FF),
        divider: Color(hex: 0x1F2633),
        checkForeground: Color(hex: 0x0D1A33),
        selectedTitle: Color(hex: 0xF3F5FA),
        selectedSubtitle: Color(hex: 0xB9C1D3),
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
    /// The iPhone's own font (San Francisco) for English. It runs larger than Google Sans,
    /// whose sizes the screens were laid out for, so it is set a little smaller.
    static func sans(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font { .system(size: (size * 0.94).rounded(), weight: weight) }
    /// Noto Nastaliq Urdu, scaled to sit like the old Jameel Noori.
    static func urdu(_ size: CGFloat) -> Font { .custom("NotoNastaliqUrdu-Regular", size: size) }
    /// PDMS Saleem for the Quran's Arabic.
    static func quran(_ size: CGFloat) -> Font { .custom("_PDMS_Saleem_QuranFont", size: size) }
    /// QuranWBW's AlQuran Neo for the 16 line Quran (not in git; see CONTRIBUTING.md).
    static func indopak(_ size: CGFloat) -> Font { .custom("AlQuranNeo5x3-Arabic", size: size) }
    /// QUL's surah name font: the text "surah001" draws surah 1's banner.
    static func surahNames(_ size: CGFloat) -> Font { .custom("surah-name-v2", size: size) }
}

/// The app's motion: one easing and a few durations, as the Android app's AppMotion.
enum Motion {
    static let press = 0.1
    static let release = 0.18
    static let fast = 0.2
    static let page = 0.38

    static func easeOut(_ duration: Double) -> Animation { .timingCurve(0.23, 1, 0.32, 1, duration: duration) }
}

extension Color {
    /// Blends towards [other] in Oklab, as Compose's lerp, so the blends match the Android app's.
    func mix(_ other: Color, _ t: Double) -> Color {
        let a = Oklab(self), b = Oklab(other)
        let f = min(max(t, 0), 1)
        return Oklab(
            l: a.l + (b.l - a.l) * f, a: a.a + (b.a - a.a) * f, b: a.b + (b.b - a.b) * f,
            alpha: a.alpha + (b.alpha - a.alpha) * f
        ).color
    }
}

private struct Oklab {
    var l, a, b, alpha: Double

    init(l: Double, a: Double, b: Double, alpha: Double) {
        self.l = l
        self.a = a
        self.b = b
        self.alpha = alpha
    }

    init(_ color: Color) {
        let c = color.resolve(in: EnvironmentValues())
        func linear(_ v: Float) -> Double {
            let v = Double(v)
            return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        let r = linear(c.red), g = linear(c.green), bl = linear(c.blue)
        let lm = cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * bl)
        let m = cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * bl)
        let s = cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * bl)
        l = 0.2104542553 * lm + 0.7936177850 * m - 0.0040720468 * s
        a = 1.9779984951 * lm - 2.4285922050 * m + 0.4505937099 * s
        b = 0.0259040371 * lm + 0.7827717662 * m - 0.8086757660 * s
        alpha = Double(c.opacity)
    }

    var color: Color {
        let lm = pow(l + 0.3963377774 * a + 0.2158037573 * b, 3)
        let m = pow(l - 0.1055613458 * a - 0.0638541728 * b, 3)
        let s = pow(l - 0.0894841775 * a - 1.2914855480 * b, 3)
        func gamma(_ v: Double) -> Double {
            let v = min(max(v, 0), 1)
            return v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055
        }
        return Color(
            .sRGB,
            red: gamma(4.0767416621 * lm - 3.3077115913 * m + 0.2309699292 * s),
            green: gamma(-1.2684380046 * lm + 2.6097574011 * m - 0.3413193965 * s),
            blue: gamma(-0.0041960863 * lm - 0.7034186147 * m + 1.7076147010 * s),
            opacity: alpha
        )
    }
}
