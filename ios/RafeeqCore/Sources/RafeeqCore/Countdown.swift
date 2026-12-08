import Foundation

/// The Home countdown to Ramadan and the two Eids, as the Android app's Countdown.kt.
///
/// Each occasion starts at Maghrib the evening before its Hijri day (the Islamic day
/// begins at sunset). The banner appears `showDays` before that, counts down, then
/// greets ("Ramadan Mubarak", "Eid Mubarak") until the end of the day itself, and
/// hides. Dates follow the Umm al-Qura calendar and the user's Hijri correction.
///
/// Everything is on by default, and Remote Config key `home_countdown` can change it
/// without an update:
///
/// ```json
/// {
///   "enabled": true,
///   "ramadan":     { "enabled": true, "show_days": 90, "shift_days": 0 },
///   "eid_ul_fitr": { "enabled": true, "show_days": 7,  "shift_days": 0 },
///   "eid_ul_adha": { "enabled": true, "show_days": 7,  "shift_days": 0 }
/// }
/// ```
///
/// `shift_days` moves an occasion by whole days, for when the moon is sighted a day
/// earlier or later than the calendar. Any missing or broken field keeps its default.
public enum Countdown {
    public enum Kind: String, CaseIterable, Sendable {
        case ramadan
        case eidUlFitr = "eid_ul_fitr"
        case eidUlAdha = "eid_ul_adha"

        public var key: String { rawValue }

        var hijri: (month: Int, day: Int, showDays: Int) {
            switch self {
            case .ramadan: (9, 1, 90)
            case .eidUlFitr: (10, 1, 7)
            case .eidUlAdha: (12, 10, 7)
            }
        }
    }

    /// One occasion: when the banner appears, when the countdown ends, and the day it greets.
    public struct Occasion: Hashable, Sendable {
        public let kind: Kind
        public let showFrom: LocalDateTime
        public let start: LocalDateTime
        public let day: LocalDate

        /// The greeting lasts until the end of the day itself.
        public var greetUntil: LocalDateTime { day.plusDays(1).atStartOfDay }
    }

    /// What the banner shows at a moment: time left (milliseconds), or the greeting once it has begun.
    public struct State: Hashable, Sendable {
        public let occasion: Occasion
        public let leftMillis: Int?

        public var greeting: Bool { leftMillis == nil }
    }

    private struct Rule {
        let enabled: Bool
        let showDays: Int
        let shiftDays: Int
    }

    /// The occasions near [today] (this Hijri year's and next). [maghrib] gives a
    /// day's Maghrib (from the prayer times, or a fallback without a location).
    public static func occasions(
        today: LocalDate, correction: HijriCorrection, config: String, maghrib: (LocalDate) -> LocalDateTime
    ) -> [Occasion] {
        let text = config.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "{}" : config
        let json = (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any] ?? [:]
        if !(bool(json["enabled"]) ?? true) { return [] }
        guard let year = correction.hijri(today)?.year else { return [] }
        return Kind.allCases.flatMap { kind -> [Occasion] in
            let rule = rule(json[kind.key] as? [String: Any], kind)
            if !rule.enabled { return [] }
            return [year, year + 1].compactMap { occasion(kind, $0, rule, correction, maghrib) }
        }
    }

    /// What the banner shows at [now], or nil when nothing is near.
    public static func at(_ now: LocalDateTime, _ occasions: [Occasion]) -> State? {
        guard let o = occasions.filter({ !(now < $0.showFrom) && now < $0.greetUntil }).min(by: { $0.start < $1.start }) else { return nil }
        return State(occasion: o, leftMillis: now < o.start ? now.millis(until: o.start) : nil)
    }

    private static func bool(_ value: Any?) -> Bool? {
        guard let n = value as? NSNumber, CFGetTypeID(n) == CFBooleanGetTypeID() else { return nil }
        return n.boolValue
    }

    private static func long(_ value: Any?) -> Int? {
        guard let n = value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID() else { return nil }
        return n.intValue
    }

    private static func rule(_ json: [String: Any]?, _ kind: Kind) -> Rule {
        Rule(
            enabled: bool(json?["enabled"]) ?? true,
            showDays: min(max(long(json?["show_days"]) ?? kind.hijri.showDays, 0), 400),
            shiftDays: min(max(long(json?["shift_days"]) ?? 0, -5), 5)
        )
    }

    private static func occasion(
        _ kind: Kind, _ hijriYear: Int, _ rule: Rule, _ correction: HijriCorrection, _ maghrib: (LocalDate) -> LocalDateTime
    ) -> Occasion? {
        // The user's correction moves the Hijri date forward by its days, so the
        // Gregorian day of a Hijri date moves back by the same amount.
        guard let gregorian = HijriDate.toGregorian(hijriYear, kind.hijri.month, kind.hijri.day) else { return nil }
        let day = gregorian.minusDays(correction.days).plusDays(rule.shiftDays)
        let start = maghrib(day.minusDays(1))
        return Occasion(kind: kind, showFrom: start.minusDays(rule.showDays), start: start, day: day)
    }
}
