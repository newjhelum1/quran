/// Something the app does, for the welcome's carousel: its symbol, name and a line on it, each
/// line about as long as the others so the cards read alike.
struct OnboardingFeature: Identifiable {
    let symbol: String
    let titleKey: String
    let detailKey: String

    var id: String { titleKey }

    static let all = [
        OnboardingFeature(symbol: "clock.fill", titleKey: "prayerTimes", detailKey: "featurePrayerTimes"),
        OnboardingFeature(symbol: "book.fill", titleKey: "quran", detailKey: "featureQuran"),
        OnboardingFeature(symbol: "safari.fill", titleKey: "qibla", detailKey: "featureQibla"),
        OnboardingFeature(symbol: "calendar", titleKey: "hijriCalendarTitle", detailKey: "featureCalendar"),
        OnboardingFeature(symbol: "sparkles", titleKey: "asmaulhusna", detailKey: "featureAsma"),
        OnboardingFeature(symbol: "photo.on.rectangle.angled", titleKey: "homeAyahPicture", detailKey: "featurePicture"),
        OnboardingFeature(symbol: "figure.stand", titleKey: "dailyPrayerLabel", detailKey: "featureNamaz"),
        OnboardingFeature(symbol: "chart.bar.fill", titleKey: "insights", detailKey: "featureInsights"),
    ]
}
