import RafeeqCore

/// The part of the day, which sets the Home prayer card's sky.
enum PrayerScene: String, CaseIterable {
    case fajr, sunrise, dhuhr, asr, sunset, maghrib, isha

    /// Sunrise shows for this long after the sun is up, then the day scene.
    private static let sunriseMinutes = 30
    /// Sunset shows for this long before Maghrib.
    private static let sunsetMinutes = 20

    /// The scene for [now]: from today's prayer times, or the clock alone without a location.
    static func at(_ now: LocalDateTime, _ day: PrayerDay?) -> PrayerScene {
        let date = now.date
        func clock(_ h: Int, _ m: Int = 0) -> LocalDateTime { date.atTime(h, m, 0) }
        let fajr = day.map { $0.local($0.today.fajr) } ?? clock(4, 30)
        let sunrise = day.map { $0.local($0.today.sunrise) } ?? clock(6)
        let asr = day.map { $0.local($0.today.asr) } ?? clock(15, 30)
        let maghrib = day.map { $0.local($0.today.maghrib) } ?? clock(18)
        let isha = day.map { $0.local($0.today.isha) } ?? clock(19, 30)
        if now < fajr { return .isha }
        if now < sunrise { return .fajr }
        if now < sunrise.plusMinutes(sunriseMinutes) { return .sunrise }
        if now < asr { return .dhuhr }
        if now < maghrib.plusMinutes(-sunsetMinutes) { return .asr }
        if now < maghrib { return .sunset }
        if now < isha { return .maghrib }
        return .isha
    }
}

extension LocalDateTime {
    func plusMinutes(_ minutes: Int) -> LocalDateTime { plusMillis(minutes * 60_000) }
}
