import RafeeqCore
import SwiftUI

/// The app's text in its language, by the Android app's string keys (Strings/*.lproj,
/// made by ios/scripts/strings.py). The language is the app's own setting, not the phone's.
@MainActor
func tr(_ key: String, _ args: CVarArg...) -> String {
    let language = RafeeqCore.Settings.shared.language
    var value = Strings.bundle(language).localizedString(forKey: key, value: nil, table: nil)
    // A string missing in Urdu falls back to English.
    if value == key && language != .english { value = Strings.bundle(.english).localizedString(forKey: key, value: nil, table: nil) }
    return args.isEmpty ? value : String(format: value, arguments: args)
}

@MainActor
enum Strings {
    private static var bundles: [AppLanguage: Bundle] = [:]

    static func bundle(_ language: AppLanguage) -> Bundle {
        if let cached = bundles[language] { return cached }
        let bundle = Bundle.main.path(forResource: language.code, ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main
        bundles[language] = bundle
        return bundle
    }
}

private let urduDigits = Array("۰۱۲۳۴۵۶۷۸۹")

/// Western digits as Urdu ones in Urdu.
@MainActor
func localDigits(_ text: String, urdu: Bool? = nil) -> String {
    guard urdu ?? (RafeeqCore.Settings.shared.language == .urdu) else { return text }
    return String(text.map { c in c.wholeNumberValue.flatMap { c.isASCII ? urduDigits[$0] : nil } ?? c })
}

@MainActor
func localNumber(_ n: Int) -> String { localDigits(String(n)) }

/// A plural string by its Android quantity keys (name_one, name_other), as English counts them.
@MainActor
func trCount(_ key: String, _ count: Int) -> String {
    count == 1 ? tr("\(key)_one") : tr("\(key)_other", localNumber(count))
}

@MainActor
func hijriMonth(_ month: Int) -> String {
    (RafeeqCore.Settings.shared.language == .urdu ? HijriNames.urdu : HijriNames.english)[month - 1]
}

/// "DD MonthName, YYYY".
@MainActor
func hijriLong(_ date: HijriDate?) -> String {
    guard let date else { return "" }
    return "\(localNumber(date.day)) \(hijriMonth(date.month)), \(localNumber(date.year))"
}

/// A prayer time as the user likes it.
@MainActor
func time(_ value: LocalDateTime?) -> String {
    let s = RafeeqCore.Settings.shared
    return formatTime(value, s.timeFormat, rtl: s.language.rtl)
}

enum FontFamily {
    /// The iPhone's font, or Noto Nastaliq Urdu in Urdu.
    case ui
    case sans
    case urdu
    case quran
}

enum Weight {
    case regular, medium, semibold, bold

    /// The Urdu and Quran fonts ship one weight; heavier text in them is drawn bolder, as Android synthesises it.
    var synthetic: Bool { self == .semibold || self == .bold }

    /// San Francisco's real weights read heavier than Google Sans's synthesised ones: one step lighter.
    var system: Font.Weight {
        switch self {
        case .regular: .regular
        case .medium, .semibold: .medium
        case .bold: .semibold
        }
    }
}

/// Text in the app's fonts, as the Android app's Txt and style().
struct Txt: View {
    let text: String
    var size: CGFloat
    var color: Color
    var weight: Weight = .regular
    var family: FontFamily = .ui
    var lines: Int? = nil
    var align: TextAlignment = .leading
    var tracking: CGFloat = 0
    var tabular = false
    /// Extra space between lines, in points.
    var leading: CGFloat = 0

    init(
        _ text: String, _ size: CGFloat, _ color: Color, _ weight: Weight = .regular, family: FontFamily = .ui,
        lines: Int? = nil, align: TextAlignment = .leading, tracking: CGFloat = 0, tabular: Bool = false, leading: CGFloat = 0
    ) {
        self.text = text
        self.size = size
        self.color = color
        self.weight = weight
        self.family = family
        self.lines = lines
        self.align = align
        self.tracking = tracking
        self.tabular = tabular
        self.leading = leading
    }

    @Environment(\.appLanguage) private var language

    /// The iPhone's font has every weight; the others are drawn bolder by hand.
    private var isSystem: Bool {
        switch family {
        case .ui: language != .urdu
        case .sans: true
        case .urdu, .quran: false
        }
    }

    private var font: Font {
        if isSystem { return AppFont.sans(size, weight.system) }
        return family == .quran ? AppFont.quran(size) : AppFont.urdu(size)
    }

    @Environment(\.self) private var environment

    private func label(_ color: Color) -> some View {
        Text(verbatim: text)
            .font(tabular ? font.monospacedDigit() : font)
            .tracking(tracking)
            .lineSpacing(leading)
            .lineLimit(lines)
            .multilineTextAlignment(align)
            .foregroundStyle(color)
    }

    var body: some View {
        if weight.synthetic && !isSystem {
            // Drawn opaque and faded as one, so the copies do not darken a see-through colour.
            var ink = color.resolve(in: environment)
            let opacity = Double(ink.opacity)
            let _ = ink.opacity = 1
            SyntheticBold(size: size, opacity: opacity) { label(Color(ink)) }
        } else {
            label(color)
        }
    }
}

/**
 * The Urdu and Quran fonts ship one weight. Heavier text is thickened evenly all round, as Android's
 * fake bold strokes the outline (about a 28th of the size), by drawing the text in a
 * small ring of copies under itself.
 */
struct SyntheticBold<Content: View>: View {
    let size: CGFloat
    var opacity: Double = 1
    @ViewBuilder let content: () -> Content

    var body: some View {
        let r = size * 0.018
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let a = Double(i) * .pi / 4
                content().offset(x: r * cos(a), y: r * sin(a)).accessibilityHidden(true)
            }
            content()
        }
        .compositingGroup()
        .opacity(opacity)
    }
}

private struct AppLanguageKey: EnvironmentKey {
    static let defaultValue = AppLanguage.english
}

extension EnvironmentValues {
    var appLanguage: AppLanguage {
        get { self[AppLanguageKey.self] }
        set { self[AppLanguageKey.self] = newValue }
    }
}
