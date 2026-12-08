import Foundation

/*
 * Prayer notification settings, stored by the same names inside prayer_times_settings
 * as the Android and Flutter apps, and the plan of reminders worked out from them.
 */

/// What a notification is for; Suhoor and Iftar have their own toggles.
public enum NotifKey: String, CaseIterable, Sendable {
    case suhoor, fajr, sunrise, dhuhr, asr, iftar, maghrib, isha, eid

    public var stored: String { rawValue }
    public static func of(_ stored: String) -> NotifKey? { allCases.first { $0.stored == stored } }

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
        }
    }

    public var isDailyPrayer: Bool { [.fajr, .dhuhr, .asr, .maghrib, .isha].contains(self) }

    /// The azan sound is for the five prayers only.
    public var availableSounds: [NotificationSound] { isDailyPrayer ? NotificationSound.allCases : [.silent, .default] }

    /// The azan for the five prayers, the default sound otherwise.
    public var defaultSound: NotificationSound { isDailyPrayer ? .azan : .default }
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
    public func sound(_ key: NotifKey) -> NotificationSound { sounds[key] ?? key.defaultSound }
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
     * The reminders from [now] over [days] days, soonest first: the five prayers and
     * sunrise, Suhoor and Iftar in Ramadan, and the Eid prayer on the morning of Eid.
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
                    body: body(language),
                    sound: settings.sound(key)
                ))
            }
            if ramadan {
                add(.suhoor, times.fajr)
                add(.iftar, times.maghrib)
            }
            add(.fajr, times.fajr)
            add(.sunrise, times.sunrise)
            add(.dhuhr, times.dhuhr)
            add(.asr, times.asr)
            add(.maghrib, times.maghrib)
            add(.isha, times.isha)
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
        }
    }

    public static func body(_ language: AppLanguage) -> String { language == .urdu ? "نماز کا وقت ہے۔" : "It is prayer time." }
}
