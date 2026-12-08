import Foundation
import Observation

/// Light, system or dark, stored by name as the Flutter app's `ThemeMode`.
public enum ThemeMode: String, CaseIterable, Sendable {
    case light, system, dark

    public var stored: String { rawValue }
    public static func of(_ stored: String?) -> ThemeMode? { allCases.first { $0.stored == stored } }
}

/// The app's language, stored by code as the Flutter app's `AppLanguage`.
public enum AppLanguage: String, CaseIterable, Sendable {
    case english = "en"
    case urdu = "ur"

    public var code: String { rawValue }
    public var rtl: Bool { self == .urdu }
    public static func of(_ code: String?) -> AppLanguage? { allCases.first { $0.code == code } }
}

/// The app's settings, kept as the Flutter app kept them on iOS (and the Android app
/// on Android): UserDefaults keys prefixed "flutter.", each group a JSON string. A
/// phone that had the Flutter app keeps its settings, bookmarks and favourites.
/// Writes change only the fields they own and keep every other field.
@MainActor @Observable
public final class Settings {
    public static let shared = Settings()

    private static let appSettings = "app_settings"
    private static let prayerSettings = "prayer_times_settings"
    private static let userLocation = "prefs.user_location"
    private static let quranViewKey = "quran_view_settings"
    private static let bookmarksKey = "ayah_bookmarks"
    private static let asmaFavouritesKey = "asma_favourites"

    // Defaults are the Flutter app's.
    public private(set) var themeMode = ThemeMode.dark
    public private(set) var language = AppLanguage.english
    public private(set) var hijriCorrection = HijriCorrection.none
    public private(set) var calcMethod = PrayerCalcMethod.karachi
    public private(set) var asrMethod = AsrMethod.hanafi
    public private(set) var highLatitude = HighLatitude.angleBased
    public private(set) var timeFormat = TimeFormat.twelveHour
    /// The ongoing live prayer status; on unless turned off.
    public private(set) var liveNotification = true
    public private(set) var notifications = NotificationSettings()
    public private(set) var location: UserLocation?
    public private(set) var quranView = QuranViewSettings()
    public private(set) var bookmarks: [Bookmark] = []
    /// Favourite names, oldest first: "a12" is Allah's 12th name, "n5" the Prophet's ﷺ 5th.
    public private(set) var asmaFavourites: [String] = []

    /// Called when anything the prayer reminders depend on changes.
    @ObservationIgnored public var onRemindersChanged: (() -> Void)?

    @ObservationIgnored private var defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
    }

    public func load() {
        let app = json(Self.appSettings)
        themeMode = ThemeMode.of(app["themeMode"] as? String) ?? .dark
        language = AppLanguage.of(app["language"] as? String) ?? .english
        hijriCorrection = HijriCorrection.of(app["hijriCorrection"] as? String)

        let prayer = json(Self.prayerSettings)
        calcMethod = PrayerCalcMethod.of(prayer["prayerCalcMethod"] as? String)
        asrMethod = AsrMethod.of(prayer["asrCalculationMethod"] as? String)
        highLatitude = HighLatitude.of(prayer["highLatitudeAdjustment"] as? String)
        timeFormat = TimeFormat.of(prayer["timeFormat"] as? String)
        liveNotification = prayer["liveNotificationEnabled"] as? Bool ?? true
        notifications = NotificationSettings.parse(prayer)

        let place = json(Self.userLocation)
        if let latitude = (place["latitude"] as? NSNumber)?.doubleValue, let longitude = (place["longitude"] as? NSNumber)?.doubleValue {
            func text(_ key: String) -> String? {
                guard let s = place[key] as? String, !s.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
                return s
            }
            location = UserLocation(
                latitude: latitude, longitude: longitude, city: text("city"), country: text("country"),
                countryCode: text("countryCode"), source: text("source")
            )
        } else {
            location = nil
        }
        quranView = Self.parseQuranView(json(Self.quranViewKey))
        bookmarks = stringList(Self.bookmarksKey).compactMap(Bookmark.of)
        asmaFavourites = stringList(Self.asmaFavouritesKey)
    }

    // MARK: - App

    public func setThemeMode(_ mode: ThemeMode) {
        themeMode = mode
        update(Self.appSettings) { $0["themeMode"] = mode.stored }
    }

    public func setLanguage(_ value: AppLanguage) {
        language = value
        update(Self.appSettings) { $0["language"] = value.code }
        onRemindersChanged?()
    }

    public func setHijriCorrection(_ value: HijriCorrection) {
        hijriCorrection = value
        update(Self.appSettings) { $0["hijriCorrection"] = value.stored }
        onRemindersChanged?()
    }

    // MARK: - Prayer

    public func setCalcMethod(_ value: PrayerCalcMethod) {
        calcMethod = value
        update(Self.prayerSettings) { $0["prayerCalcMethod"] = value.stored }
        onRemindersChanged?()
    }

    public func setAsrMethod(_ value: AsrMethod) {
        asrMethod = value
        update(Self.prayerSettings) { $0["asrCalculationMethod"] = value.stored }
        onRemindersChanged?()
    }

    public func setHighLatitude(_ value: HighLatitude) {
        highLatitude = value
        update(Self.prayerSettings) { $0["highLatitudeAdjustment"] = value.stored }
        onRemindersChanged?()
    }

    public func setTimeFormat(_ value: TimeFormat) {
        timeFormat = value
        update(Self.prayerSettings) { $0["timeFormat"] = value.stored }
    }

    public func setLiveNotification(_ enabled: Bool) {
        liveNotification = enabled
        update(Self.prayerSettings) { $0["liveNotificationEnabled"] = enabled }
    }

    public func setNotificationEnabled(_ key: NotifKey, _ enabled: Bool) {
        var value = notifications
        value.enabled[key] = enabled
        saveNotifications(value)
    }

    public func setNotificationSound(_ key: NotifKey, _ sound: NotificationSound) {
        guard key.availableSounds.contains(sound) else { return }
        var value = notifications
        value.sounds[key] = sound
        saveNotifications(value)
    }

    public func setNotificationTiming(_ timing: NotificationTiming) {
        var value = notifications
        value.timing = timing
        saveNotifications(value)
    }

    private func saveNotifications(_ value: NotificationSettings) {
        notifications = value
        update(Self.prayerSettings) { value.write(&$0) }
        onRemindersChanged?()
    }

    /// Replaces the location, as the Flutter app's UserLocation.toMap wrote it.
    public func setLocation(_ value: UserLocation) {
        location = value
        let map: [String: Any] = [
            "latitude": value.latitude,
            "longitude": value.longitude,
            "city": value.city ?? NSNull(),
            "country": value.country ?? NSNull(),
            "countryCode": value.countryCode ?? NSNull(),
            "source": value.source ?? NSNull(),
        ]
        write(map, Self.userLocation)
        onRemindersChanged?()
    }

    // MARK: - Quran

    public func setQuranView(_ value: QuranViewSettings) {
        quranView = value
        update(Self.quranViewKey) {
            $0["arabicFontSize"] = value.arabicFontSize
            $0["translationFontSize"] = value.translationFontSize
            $0["transliterationFontSize"] = value.transliterationFontSize
            $0["showTranslation"] = value.showTranslation
            $0["showTransliteration"] = value.showTransliteration
            $0["translationEditionId"] = value.translationEditionId
            $0["transliterationEditionId"] = value.transliterationEditionId
            $0["arabicFontFamily"] = value.arabicFontFamily
            $0["translationFontFamily"] = value.translationFontFamily
            $0["viewMode"] = value.viewMode.rawValue
            $0["continueToNextSurah"] = value.continueToNextSurah
            $0["surahRepeat"] = value.surahRepeat
            $0["autoHidePlayerControls"] = value.autoHidePlayerControls
        }
    }

    public func isBookmarked(surah: Int, ayah: Int) -> Bool { bookmarks.contains(Bookmark(surah: surah, ayah: ayah)) }

    public func toggleBookmark(surah: Int, ayah: Int) {
        let mark = Bookmark(surah: surah, ayah: ayah)
        if let i = bookmarks.firstIndex(of: mark) { bookmarks.remove(at: i) } else { bookmarks.append(mark) }
        defaults.set(bookmarks.map(\.key), forKey: k(Self.bookmarksKey))
    }

    // MARK: - Asma ul Husna / Asma un Nabi

    public func isAsmaFavourite(_ ref: String) -> Bool { asmaFavourites.contains(ref) }

    public func toggleAsmaFavourite(_ ref: String) {
        if let i = asmaFavourites.firstIndex(of: ref) { asmaFavourites.remove(at: i) } else { asmaFavourites.append(ref) }
        defaults.set(asmaFavourites, forKey: k(Self.asmaFavouritesKey))
    }

    // MARK: - Plain values

    /// A stored int, such as the last page read.
    public func int(_ key: String) -> Int? { (defaults.object(forKey: k(key)) as? NSNumber)?.intValue }
    public func setInt(_ key: String, _ value: Int) { defaults.set(value, forKey: k(key)) }

    /// A stored string, such as the chosen reciter.
    public func string(_ key: String) -> String? { defaults.string(forKey: k(key)) }
    public func setString(_ key: String, _ value: String) { defaults.set(value, forKey: k(key)) }

    /// A stored bool with its default, such as isQuranAutoScrollEnabled.
    public func bool(_ key: String, default value: Bool) -> Bool { defaults.object(forKey: k(key)) as? Bool ?? value }
    public func setBool(_ key: String, _ value: Bool) { defaults.set(value, forKey: k(key)) }

    /// A stored flag, such as a "seen" marker.
    public func flag(_ key: String) -> Bool { defaults.bool(forKey: k(key)) }
    public func setFlag(_ key: String) { defaults.set(true, forKey: k(key)) }

    // MARK: - Storage

    private func k(_ key: String) -> String { "flutter.\(key)" }

    func json(_ key: String) -> [String: Any] {
        guard let text = defaults.string(forKey: k(key)), let data = text.data(using: .utf8),
              let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return [:] }
        return value
    }

    private func write(_ value: [String: Any], _ key: String) {
        guard let data = try? JSONSerialization.data(withJSONObject: value), let text = String(data: data, encoding: .utf8) else { return }
        defaults.set(text, forKey: k(key))
    }

    /// Changes [key]'s JSON in place, filling in the Flutter defaults if it was never saved.
    private func update(_ key: String, _ change: (inout [String: Any]) -> Void) {
        var value = json(key)
        if value.isEmpty {
            switch key {
            case Self.appSettings:
                value = [
                    "language": language.code, "hijriCorrection": hijriCorrection.stored, "themeMode": themeMode.stored,
                    "themeIndex": 0, "ramadanViewMode": 0, "eventPreviews": [Any](),
                ]
            case Self.prayerSettings:
                value = [
                    "asrCalculationMethod": asrMethod.stored, "prayerCalcMethod": calcMethod.stored,
                    "highLatitudeAdjustment": highLatitude.stored, "timeFormat": timeFormat.stored,
                ]
            default: break
            }
        }
        change(&value)
        write(value, key)
    }

    /// A string list as shared_preferences keeps it on iOS (an array), or in its
    /// Android form (a prefixed JSON string), for settings brought over by hand.
    private func stringList(_ key: String) -> [String] {
        if let list = defaults.stringArray(forKey: k(key)) { return list }
        let prefix = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!"
        guard let raw = defaults.string(forKey: k(key)), raw.hasPrefix(prefix),
              let data = raw.dropFirst(prefix.count).data(using: .utf8),
              let list = try? JSONSerialization.jsonObject(with: data) as? [String] else { return [] }
        return list
    }

    private static func parseQuranView(_ j: [String: Any]) -> QuranViewSettings {
        var v = QuranViewSettings()
        func num(_ name: String) -> Double? { (j[name] as? NSNumber)?.doubleValue }
        func bool(_ name: String) -> Bool? { j[name] as? Bool }
        func str(_ name: String) -> String? {
            guard let s = j[name] as? String, !s.isEmpty, s != "null" else { return nil }
            return s
        }
        v.arabicFontSize = num("arabicFontSize") ?? v.arabicFontSize
        v.translationFontSize = num("translationFontSize") ?? v.translationFontSize
        v.transliterationFontSize = num("transliterationFontSize") ?? v.transliterationFontSize
        v.showTranslation = bool("showTranslation") ?? v.showTranslation
        v.showTransliteration = bool("showTransliteration") ?? v.showTransliteration
        v.translationEditionId = str("translationEditionId") ?? v.translationEditionId
        v.transliterationEditionId = str("transliterationEditionId") ?? v.transliterationEditionId
        v.arabicFontFamily = str("arabicFontFamily") ?? v.arabicFontFamily
        v.translationFontFamily = str("translationFontFamily") ?? v.translationFontFamily
        v.viewMode = AyahViewMode.of((j["viewMode"] as? NSNumber)?.intValue)
        v.continueToNextSurah = bool("continueToNextSurah") ?? v.continueToNextSurah
        v.surahRepeat = bool("surahRepeat") ?? v.surahRepeat
        v.autoHidePlayerControls = bool("autoHidePlayerControls") ?? v.autoHidePlayerControls
        return v
    }
}
