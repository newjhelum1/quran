import Foundation
import RafeeqCore

/**
 * What the Apple Watch needs from the iPhone to work out the prayer times on its own: the
 * place, the calculation settings, the Hijri correction, the time format and the language.
 * The iPhone sends it whenever one of them changes (WatchSync); the watch keeps the last one
 * in its app group, for the app and the complications.
 */
struct WatchConfig: Codable, Equatable, Sendable {
    var latitude: Double
    var longitude: Double
    var city: String?
    var calcMethod: String
    var asrMethod: String
    var highLatitude: String
    var hijriCorrection: String
    var timeFormat: String
    var language: String

    /// The app group the watch app and its complications share.
    static let group = "group.com.sazen.rafeeq.quran.prayertimes.qiblah"
    private static let key = "watch_config"

    var location: UserLocation { UserLocation(latitude: latitude, longitude: longitude, city: city) }
    var urdu: Bool { language == AppLanguage.urdu.code }
    var format: TimeFormat { TimeFormat.of(timeFormat) }

    /// The day's prayer times around [date], with these settings.
    func day(_ date: LocalDate) -> PrayerDay {
        PrayerDay.of(location, date, PrayerCalcMethod.of(calcMethod), AsrMethod.of(asrMethod), HighLatitude.of(highLatitude))
    }

    func hijri(_ date: LocalDate) -> HijriDate? { HijriCorrection.of(hijriCorrection).hijri(date) }

    var dictionary: [String: Any] {
        guard let data = try? JSONEncoder().encode(self) else { return [:] }
        return ["config": data]
    }

    init(latitude: Double, longitude: Double, city: String?, calcMethod: String, asrMethod: String,
         highLatitude: String, hijriCorrection: String, timeFormat: String, language: String) {
        self.latitude = latitude
        self.longitude = longitude
        self.city = city
        self.calcMethod = calcMethod
        self.asrMethod = asrMethod
        self.highLatitude = highLatitude
        self.hijriCorrection = hijriCorrection
        self.timeFormat = timeFormat
        self.language = language
    }

    init?(dictionary: [String: Any]) {
        guard let data = dictionary["config"] as? Data,
              let config = try? JSONDecoder().decode(WatchConfig.self, from: data) else { return nil }
        self = config
    }

    static func load() -> WatchConfig? {
        guard let data = UserDefaults(suiteName: group)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WatchConfig.self, from: data)
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults(suiteName: Self.group)?.set(data, forKey: Self.key)
    }
}

/// One of the five prayers or sunrise, at its time.
struct WatchPrayer: Identifiable, Sendable {
    let prayer: Prayer
    let date: Date
    var id: Int { prayer.rawValue }
}

extension WatchConfig {
    /// Today's six times, Fajr to Isha with sunrise.
    func times(on day: LocalDate = .today()) -> [WatchPrayer] {
        let t = self.day(day).today
        return [(Prayer.fajr, t.fajr), (.sunrise, t.sunrise), (.dhuhr, t.dhuhr), (.asr, t.asr), (.maghrib, t.maghrib), (.isha, t.isha)]
            .map { WatchPrayer(prayer: $0.0, date: Date(timeIntervalSince1970: Double($0.1) / 1000)) }
    }

    /// The prayer just passed and the next one at [now] (sunrise is no prayer: not counted).
    func previousAndNext(_ now: Date = .now) -> (previous: WatchPrayer, next: WatchPrayer) {
        let local = LocalDateTime(epochMillis: Int(now.timeIntervalSince1970 * 1000), zone: .current)
        let day = self.day(local.date)
        let (previous, next) = day.previousAndNext(local)
        func date(_ time: LocalDateTime) -> Date {
            Date(timeIntervalSince1970: Double(time.epochMillis(zone: .current)) / 1000)
        }
        return (WatchPrayer(prayer: previous.prayer, date: date(previous.time)), WatchPrayer(prayer: next.prayer, date: date(next.time)))
    }
}
