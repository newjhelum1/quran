import Foundation

/*
 * Prayer notification settings, stored by the same names inside prayer_times_settings
 * as the Android and Flutter apps, and the plan of reminders worked out from them.
 */

/// What a notification is for; Suhoor and Iftar have their own toggles.
public enum NotifKey: String, CaseIterable, Sendable {
    case suhoor, fajr, sunrise, dhuhr, asr, iftar, maghrib, isha, eid, noon, sunset, tahajjud

    public var stored: String { rawValue }
    public static func of(_ stored: String) -> NotifKey? { allCases.first { $0.stored == stored } }

    /// In the order the day runs, for lists.
    public static let dayOrder: [NotifKey] = [.suhoor, .fajr, .sunrise, .noon, .dhuhr, .asr, .sunset, .iftar, .maghrib, .isha, .tahajjud, .eid]

    /// The string key of its name.
    public var labelKey: String {
        switch self {
        case .suhoor: "suhoor"
        case .fajr: "prayerFajr"
        case .sunrise: "prayerSunrise"
        case .dhuhr: "prayerDhuhr"
        case .asr: "prayerAsr"
        case .iftar: "iftar"
        case .maghrib: "prayerMaghrib"
        case .isha: "prayerIsha"
        case .eid: "eidPrayer"
        case .noon: "homeNoon"
        case .sunset: "homeSunset"
        case .tahajjud: "homeTahajjud"
        }
    }

    public var isDailyPrayer: Bool { [.fajr, .dhuhr, .asr, .maghrib, .isha].contains(self) }

    /// Sunrise, noon and sunset: a short span of the day, not a prayer.
    public var isSunTime: Bool { [.sunrise, .noon, .sunset].contains(self) }

    /// The azan is for the five prayers only; sunrise, noon and sunset keep the default sound,
    /// with no choice; Tahajjud is silent or the default sound.
    public var availableSounds: [NotificationSound] {
        if isDailyPrayer { return NotificationSound.allCases }
        if isSunTime { return [.default] }
        return [.silent, .default]
    }

    /// The azan for the five prayers, silent for Tahajjud (it comes in the night), the default sound otherwise.
    public var defaultSound: NotificationSound { isDailyPrayer ? .azan : self == .tahajjud ? .silent : .default }
    public var defaultVolume: VolumeType { isDailyPrayer ? .alarm : .notification }
}

public enum NotificationSound: String, CaseIterable, Sendable {
    case silent
    case `default` = "default_"
    /// sounds/azan1.mp3.
    case azan = "falahSound"

    public var stored: String { rawValue }
    public static func of(_ stored: String?) -> NotificationSound? { allCases.first { $0.stored == stored } }

    public var labelKey: String {
        switch self {
        case .silent: "soundSilent"
        case .default: "soundDefault"
        case .azan: "soundSalah"
        }
    }
}

/// Android's choice of alarm or notification volume; kept so a phone's settings carry over.
public enum VolumeType: String, CaseIterable, Sendable {
    case notification, alarm

    public var stored: String { rawValue }
    public static func of(_ stored: String?) -> VolumeType? { allCases.first { $0.stored == stored } }
}

public enum NotificationTiming: String, CaseIterable, Sendable {
    case onTime, fiveMinutesEarlier, tenMinutesEarlier, fifteenMinutesEarlier

    public var stored: String { rawValue }
    public static func of(_ stored: String?) -> NotificationTiming { allCases.first { $0.stored == stored } ?? .onTime }

    public var minutesEarlier: Int {
        switch self {
        case .onTime: 0
        case .fiveMinutesEarlier: 5
        case .tenMinutesEarlier: 10
        case .fifteenMinutesEarlier: 15
        }
    }
}

/// Every notification setting, with the defaults for anything never saved.
public struct NotificationSettings: Hashable, Sendable {
    public var enabled: [NotifKey: Bool]
    public var sounds: [NotifKey: NotificationSound]
    public var volumes: [NotifKey: VolumeType]
    public var timing: NotificationTiming

    public init(
        enabled: [NotifKey: Bool] = Dictionary(uniqueKeysWithValues: NotifKey.allCases.map { ($0, true) }),
        sounds: [NotifKey: NotificationSound] = Dictionary(uniqueKeysWithValues: NotifKey.allCases.map { ($0, $0.defaultSound) }),
        volumes: [NotifKey: VolumeType] = Dictionary(uniqueKeysWithValues: NotifKey.allCases.map { ($0, $0.defaultVolume) }),
        timing: NotificationTiming = .onTime
    ) {
        self.enabled = enabled
        self.sounds = sounds
        self.volumes = volumes
        self.timing = timing
    }

    public func isEnabled(_ key: NotifKey) -> Bool { enabled[key] == true }
    /// The sound chosen, if it is still one the key offers.
    public func sound(_ key: NotifKey) -> NotificationSound {
        guard let chosen = sounds[key], key.availableSounds.contains(chosen) else { return key.defaultSound }
        return chosen
    }
    public func volume(_ key: NotifKey) -> VolumeType { volumes[key] ?? key.defaultVolume }

    /// As PrayerTimesSettings.fromMap, including the old index keys (0 Fajr … 5 Isha).
    static func parse(_ json: [String: Any]) -> NotificationSettings {
        var value = NotificationSettings()
        let legacy: [NotifKey] = [.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha]
        for (name, on) in json["notificationSettings"] as? [String: Any] ?? [:] {
            guard let key = NotifKey.of(name) ?? Int(name).flatMap({ legacy.indices.contains($0) ? legacy[$0] : nil }),
                  let on = on as? Bool else { continue }
            value.enabled[key] = on
        }
        for (name, sound) in json["notificationSounds"] as? [String: Any] ?? [:] {
            guard let key = NotifKey.of(name), let sound = NotificationSound.of(sound as? String) else { continue }
            value.sounds[key] = sound
        }
        for (name, volume) in json["notificationVolumeTypes"] as? [String: Any] ?? [:] {
            guard let key = NotifKey.of(name), let volume = VolumeType.of(volume as? String) else { continue }
            value.volumes[key] = volume
        }
        value.timing = NotificationTiming.of(json["notificationTiming"] as? String)
        return value
    }

    func write(_ map: inout [String: Any]) {
        map["notificationSettings"] = Dictionary(uniqueKeysWithValues: enabled.map { ($0.key.stored, $0.value) })
        map["notificationSounds"] = Dictionary(uniqueKeysWithValues: sounds.map { ($0.key.stored, $0.value.stored) })
        map["notificationVolumeTypes"] = Dictionary(uniqueKeysWithValues: volumes.map { ($0.key.stored, $0.value.stored) })
        map["notificationTiming"] = timing.stored
    }
}

/// One reminder to schedule.
public struct PlannedReminder: Hashable, Sendable {
    /// Stable for the day and the kind, as "prayer-20261208-fajr".
    public let id: String
    public let key: NotifKey
    /// When it goes off, in epoch milliseconds.
    public let at: Int
    public let title: String
    public let body: String
    public let sound: NotificationSound

    public init(id: String, key: NotifKey, at: Int, title: String, body: String, sound: NotificationSound) {
        self.id = id
        self.key = key
        self.at = at
        self.title = title
        self.body = body
        self.sound = sound
    }
}

public enum ReminderPlan {
    /**
     * The reminders from [now] over [days] days, soonest first: the five prayers, sunrise,
     * noon (as its 10 minutes before Dhuhr begin), sunset (its 15 before Maghrib) and
     * Tahajjud, Suhoor and Iftar in Ramadan, and the Eid prayer on the morning of Eid.
     */
    public static func make(
        location: UserLocation,
        settings: NotificationSettings,
        method: PrayerCalcMethod,
        asr: AsrMethod,
        highLatitude: HighLatitude,
        hijriCorrection: HijriCorrection,
        language: AppLanguage,
        days: Int = 10,
        now: Date = Date(),
        zone: TimeZone = .current
    ) -> [PlannedReminder] {
        let nowMillis = Int(now.timeIntervalSince1970 * 1000)
        let today = LocalDate.today(in: zone, now: now)
        var plan: [PlannedReminder] = []
        for day in 0..<days {
            let date = today.plusDays(day)
            let times = prayerTimes(location, date, method, asr, highLatitude, zone: zone)
            let next = prayerTimes(location, date.plusDays(1), method, asr, highLatitude, zone: zone)
            let hijri = hijriCorrection.hijri(date)
            let ramadan = hijri?.month == 9
            func add(_ key: NotifKey, _ at: Int) {
                let time = at - settings.timing.minutesEarlier * 60_000
                guard time >= nowMillis, settings.isEnabled(key) else { return }
                let stamp = String(format: "%04d%02d%02d", date.year, date.month, date.day)
                plan.append(PlannedReminder(
                    id: "prayer-\(stamp)-\(key.stored)",
                    key: key,
                    at: time,
                    title: title(key, language, friday: date.isFriday),
                    body: body(key, language, city: location.city, friday: date.isFriday),
                    sound: settings.sound(key)
                ))
            }
            if ramadan {
                add(.suhoor, times.fajr)
                add(.iftar, times.maghrib)
            }
            add(.fajr, times.fajr)
            add(.sunrise, times.sunrise)
            add(.noon, times.dhuhr - 10 * 60_000)
            add(.dhuhr, times.dhuhr)
            add(.asr, times.asr)
            add(.sunset, times.maghrib - 15 * 60_000)
            add(.maghrib, times.maghrib)
            add(.isha, times.isha)
            // Two thirds of the way from Maghrib to the next Fajr, as PrayerDay.tahajjudStart.
            add(.tahajjud, times.maghrib + Int((Double(next.fajr - times.maghrib) * 2 / 3.0 + 0.5).rounded(.down)))
            if let hijri, (ramadan && hijri.day >= 29) || (hijri.month == 10 && hijri.day == 1) {
                add(.eid, times.sunrise + 30 * 60_000)
            }
        }
        return plan.sorted { $0.at < $1.at }
    }

    public static func title(_ key: NotifKey, _ language: AppLanguage, friday: Bool) -> String {
        let urdu = language == .urdu
        switch key {
        case .suhoor: return urdu ? "سحری" : "Suhoor"
        case .fajr: return urdu ? "فجر" : "Fajr"
        case .sunrise: return urdu ? "طلوع آفتاب" : "Sunrise"
        case .dhuhr: return friday ? (urdu ? "جمعہ" : "Jumma") : (urdu ? "ظہر" : "Dhuhr")
        case .asr: return urdu ? "عصر" : "Asr"
        case .iftar: return urdu ? "افطار" : "Iftar"
        case .maghrib: return urdu ? "مغرب" : "Maghrib"
        case .isha: return urdu ? "عشاء" : "Isha"
        case .eid: return urdu ? "عید کی نماز" : "Eid Prayer"
        case .noon: return urdu ? "نصف النہار" : "Noon"
        case .sunset: return urdu ? "غروب آفتاب" : "Sunset"
        case .tahajjud: return urdu ? "تہجد" : "Tahajjud"
        }
    }

    /// "It's time for Asr in Islamabad.", or what the sun is doing there; without "in …" when the city is unknown.
    public static func body(_ key: NotifKey, _ language: AppLanguage, city: String?, friday: Bool = false) -> String {
        let city = city.flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 }
        let name = title(key, language, friday: friday)
        if language == .urdu {
            let place = city.map { "\($0) میں " } ?? ""
            switch key {
            case .sunrise: return "\(place)سورج طلوع ہو رہا ہے۔"
            case .noon: return "\(place)سورج نصف النہار پر ہے۔"
            case .sunset: return "\(place)سورج غروب ہو رہا ہے۔"
            case .suhoor: return "\(place)سحری کا وقت ختم ہو گیا ہے۔"
            default: return "\(place)\(name) کا وقت ہو گیا ہے۔"
            }
        }
        let place = city.map { " in \($0)" } ?? ""
        switch key {
        case .sunrise: return "The sun is rising\(place)."
        case .noon: return "The sun is at its height\(place)."
        case .sunset: return "The sun is setting\(place)."
        case .suhoor: return "Suhoor time has ended\(place)."
        case .eid: return "It's time for the Eid prayer\(place)."
        default: return "It's time for \(name)\(place)."
        }
    }
}
