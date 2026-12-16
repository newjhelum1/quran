import Foundation
import Observation
import RafeeqCore

/**
 * The ayah of the day, on Home and in the 9 AM notification, as the Android app's
 * data/quran/DailyAyah.kt: the same one all day, and the same on both. Its meaning comes from
 * the translations that ship in the app (Asad in English, Jalandhry in Urdu), so it shows
 * offline. The notification can be turned off in Settings › Notifications.
 */
@MainActor @Observable
final class DailyAyah {
    static let shared = DailyAyah()

    /// The hour the notification comes, every morning.
    static let hour = 9

    /// The ayahs in each surah, 1 to 114.
    private static let counts = [
        7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128, 111, 110, 98, 135,
        112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73, 54, 45, 83, 182, 88, 75, 85,
        54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13,
        14, 11, 11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42,
        29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11,
        11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6,
    ]

    /// The ayahs the days go through: well-known ones whose meaning stands on its own (comfort,
    /// duas, guidance), surah:ayah. Kept the same as the Android app's.
    private static let ayahs: [(surah: Int, ayah: Int)] = """
        2:152 2:153 2:155 2:156 2:186 2:201 2:255 2:256 2:261 2:263 2:274 2:277 2:286 3:8 3:26 3:31
        3:92 3:103 3:133 3:134 3:139 3:159 3:160 3:185 3:191 3:200 4:28 4:36 4:58 4:86 4:110 4:135
        4:147 5:8 6:59 6:103 6:162 6:163 7:23 7:31 7:55 7:56 7:180 7:199 7:205 8:46 9:51 9:129 10:57
        10:62 11:6 11:114 11:115 12:86 12:87 12:92 13:28 14:7 14:41 15:49 15:98 16:18 16:90 16:97
        16:125 16:127 16:128 17:23 17:24 17:36 17:37 17:53 17:80 17:82 18:10 18:46 20:114 21:83 21:87
        21:107 22:46 23:1 23:115 23:118 24:35 25:63 25:74 26:83 28:24 28:77 29:2 29:45 29:69 30:21
        31:17 31:18 33:41 33:70 35:15 39:10 39:53 40:60 41:30 41:34 42:40 47:7 49:10 49:11 49:12 49:13
        50:16 51:56 55:13 55:60 57:4 57:23 59:18 64:11 64:16 65:3 66:8 67:2 76:8 76:9 87:14 89:27 89:28
        93:3 93:5 94:5 94:6 94:7 94:8
        """.split(whereSeparator: \.isWhitespace).map { ref in
            let parts = ref.split(separator: ":")
            return (Int(parts[0])!, Int(parts[1])!)
        }

    /// An ayah: its place in the whole Quran (0 to 6235), its surah and its number in the surah.
    struct Pick: Equatable {
        let index: Int
        let surah: Int
        let ayah: Int
    }

    /// The ayah for [date]: each day steps 37 along the list, which shares no factor with its
    /// length, so every one comes round before any comes again, and next to each other they look random.
    static func of(_ date: LocalDate) -> Pick {
        let n = ayahs.count
        let k = ((date.epochDay * 37 + 11) % n + n) % n
        let (surah, ayah) = ayahs[k]
        return Pick(index: counts.prefix(surah - 1).reduce(0, +) + ayah - 1, surah: surah, ayah: ayah)
    }

    /// The edition the meaning is shown in: Jalandhry in Urdu, Asad in English.
    static func edition(_ language: AppLanguage) -> String { language == .urdu ? "ur.jalandhry" : "en.asad" }

    /// The meaning of [pick] in [language], or nil if it could not be read.
    static func text(_ pick: Pick, _ language: AppLanguage) async -> String? {
        guard let lines = await AppData.shared.editions.bundled(edition(language)), pick.index < lines.count else { return nil }
        return lines[pick.index].trimmingCharacters(in: .whitespaces)
    }

    /// "Quran 3:3", or "قرآن ۳:۳" in Urdu.
    static func reference(_ pick: Pick, _ language: AppLanguage) -> String {
        let digits = { (n: Int) in language == .urdu ? String(String(n).map { Character(UnicodeScalar(0x06F0 + Int(String($0))!)!) }) : String(n) }
        return "\(language == .urdu ? "قرآن" : "Quran") \(digits(pick.surah)):\(digits(pick.ayah))"
    }

    // MARK: - The notification's switch

    /// Whether the 9 AM notification comes (on until turned off).
    private(set) var notify = UserDefaults.standard.object(forKey: "dailyAyah.notify") as? Bool ?? true

    /// Turns the notification on or off; turning it on asks for permission first.
    func setNotify(_ on: Bool) {
        Task {
            if on, !(await Reminders.shared.requestPermission()) {
                Reminders.shared.openSettings()
                return
            }
            notify = on
            UserDefaults.standard.set(on, forKey: "dailyAyah.notify")
            await Reminders.shared.schedule()
        }
    }

    // MARK: - Opening it from the notification

    /// Goes up each time a notification's tap (or search) asks for Home's ayah; Home scrolls to it.
    private(set) var requests = 0

    func request() { requests += 1 }
}

/// Home's first moments after the app opens: whether the sun's walk has played.
@MainActor @Observable
final class HomeIntro {
    static let shared = HomeIntro()
    /// Once per start of the app, not on coming back to the tab.
    @ObservationIgnored var played = false
}
