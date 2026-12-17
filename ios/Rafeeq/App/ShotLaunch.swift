#if DEBUG
import RafeeqCore
import UIKit

/**
 * Debug builds only: the store screenshots open each screen straight from launch arguments,
 * the same on the iPhone (a UI test launches it) and the Mac.
 *   -shotLahore              the location: Lahore, a big city, not the phone's own
 *   -shotTheme light|dark    -shotLang en|ur
 *   -shotTab home|quran|qibla|settings
 *   -shotRoute <name> [n]    prayerTimes, hijri, asma, nabi, namaz, wudu, reader, sixteen, insights
 *   -shotPage <n>            the 16 line page to open on
 */
@MainActor
enum ShotLaunch {
    static func apply() {
        let args = ProcessInfo.processInfo.arguments
        func value(_ key: String) -> String? {
            guard let i = args.firstIndex(of: key), i + 1 < args.count else { return nil }
            return args[i + 1]
        }
        let settings = RafeeqCore.Settings.shared
        if args.contains("-shotLahore") {
            settings.setLocation(UserLocation(latitude: 31.5204, longitude: 74.3587, city: "Lahore", country: "Pakistan", countryCode: "PK", source: "manual"))
            settings.setFlag(onboardingDone)
        }
        if let theme = value("-shotTheme").flatMap(ThemeMode.init(rawValue:)) { settings.setThemeMode(theme) }
        if let language = value("-shotLang").flatMap(AppLanguage.init(rawValue:)) { settings.setLanguage(language) }
        if let page = value("-shotPage").flatMap(Int.init) { settings.setInt(sixteenLineLastPage, page) }
        let nav = Navigator.shared
        let tabs: [String: Navigator.Tab] = ["home": .home, "quran": .quran, "qibla": .qibla, "settings": .settings]
        if let tab = value("-shotTab").flatMap({ tabs[$0] }) { nav.tab = tab }
        if let name = value("-shotRoute") {
            let i = args.firstIndex(of: "-shotRoute")! + 2
            let number = i < args.count ? Int(args[i]) : nil
            if let route = route(name, number) { nav.path = [route] }
        }
    }

    private static func route(_ name: String, _ number: Int?) -> Route? {
        switch name {
        case "prayerTimes": return .prayerTimes
        case "hijri": return .hijriCalendar
        case "asma": return .asmaList(nabi: false)
        case "nabi": return .asmaList(nabi: true)
        case "namaz": return .namaz(tab: number ?? 0)
        case "wudu": return .wudu
        case "reader": return .quranReader(surah: number ?? 1, ayah: nil, juz: nil)
        case "sixteen": return .sixteenLine
        case "insights": return .insights
        default: return nil
        }
    }
}
#endif
