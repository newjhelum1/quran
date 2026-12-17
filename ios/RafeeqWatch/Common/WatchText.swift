import Foundation
import RafeeqCore
import SwiftUI

/// The iPhone app's strings (same keys), in the language the iPhone app is set to.
func tr(_ key: String, _ args: CVarArg...) -> String {
    let urdu = WatchConfig.load()?.urdu ?? false
    let bundle = Bundle.main.path(forResource: urdu ? "ur" : "en", ofType: "lproj").flatMap(Bundle.init(path:)) ?? .main
    var value = bundle.localizedString(forKey: key, value: nil, table: nil)
    if value == key, urdu, let en = Bundle.main.path(forResource: "en", ofType: "lproj").flatMap(Bundle.init(path:)) {
        value = en.localizedString(forKey: key, value: nil, table: nil)
    }
    return args.isEmpty ? value : String(format: value, arguments: args)
}

private let urduDigits = Array("۰۱۲۳۴۵۶۷۸۹")

/// A number in Urdu digits in Urdu.
func localNumber(_ n: Int, urdu: Bool) -> String {
    guard urdu else { return String(n) }
    return String(String(n).map { c in c.wholeNumberValue.map { urduDigits[$0] } ?? c })
}

/// A prayer's name; Dhuhr is Jumma on Fridays.
func prayerName(_ prayer: Prayer, on date: Date = .now) -> String {
    tr(prayerNameKey(prayer, today: LocalDate.today(now: date)))
}

extension WatchConfig {
    /// "03:24 PM" or "15:24", as the iPhone app shows it.
    func clock(_ date: Date) -> String {
        formatTime(LocalDateTime(epochMillis: Int(date.timeIntervalSince1970 * 1000)), format, rtl: urdu)
    }

    /// "8 Rajab 1448".
    func hijriText(_ date: Date = .now) -> String? {
        guard let h = hijri(LocalDate.today(now: date)) else { return nil }
        let month = (urdu ? HijriNames.urdu : HijriNames.english)[h.month - 1]
        return "\(localNumber(h.day, urdu: urdu)) \(month) \(localNumber(h.year, urdu: urdu))"
    }
}

/// Rafeeq's colours on the watch's black.
enum WatchColor {
    static let gold = Color(red: 0xC0 / 255, green: 0xA3 / 255, blue: 0x5C / 255)
    static let teal = Color(red: 0x28 / 255, green: 0x58 / 255, blue: 0x53 / 255)
    static let deepTeal = Color(red: 0x0B / 255, green: 0x4A / 255, blue: 0x47 / 255)
    static let green = Color(red: 0x4C / 255, green: 0xC3 / 255, blue: 0x8A / 255)
}
