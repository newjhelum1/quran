import Foundation
import Testing
@testable import RafeeqCore

/// Settings are kept as the Flutter app kept them, and writes keep every other field.
@MainActor
struct SettingsTests {
    func fresh() -> UserDefaults {
        let name = "rafeeq-tests-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func defaultsAreTheFlutterApps() {
        let s = Settings(defaults: fresh())
        #expect(s.themeMode == .dark && s.language == .english && s.calcMethod == .karachi && s.asrMethod == .hanafi)
        #expect(s.highLatitude == .angleBased && s.timeFormat == .twelveHour && s.location == nil && s.bookmarks.isEmpty)
    }

    @Test func readsWhatTheFlutterAppSaved() {
        let d = fresh()
        d.set(#"{"themeMode":"light","language":"ur","hijriCorrection":"plus1Day","themeIndex":3}"#, forKey: "flutter.app_settings")
        d.set(#"{"prayerCalcMethod":"umm_al_qura","asrCalculationMethod":"others","timeFormat":"twentyFourHour"}"#, forKey: "flutter.prayer_times_settings")
        d.set(#"{"latitude":24.86,"longitude":67.0,"city":"Karachi","country":null}"#, forKey: "flutter.prefs.user_location")
        d.set(["2:255", "18:10"], forKey: "flutter.ayah_bookmarks")
        let s = Settings(defaults: d)
        #expect(s.themeMode == .light && s.language == .urdu && s.hijriCorrection == .plus1Day)
        #expect(s.calcMethod == .ummAlQura && s.asrMethod == .standard && s.timeFormat == .twentyFourHour)
        #expect(s.location == UserLocation(latitude: 24.86, longitude: 67.0, city: "Karachi"))
        #expect(s.bookmarks == [Bookmark(surah: 2, ayah: 255), Bookmark(surah: 18, ayah: 10)])

        s.setThemeMode(.system)
        s.toggleBookmark(surah: 2, ayah: 255)
        let again = Settings(defaults: d)
        #expect(again.themeMode == .system && again.language == .urdu)
        #expect(again.bookmarks == [Bookmark(surah: 18, ayah: 10)])
        // Fields this app does not know stay as they were.
        #expect(again.json("app_settings")["themeIndex"] as? Int == 3)
    }

    @Test func aFirstWriteFillsInTheDefaults() {
        let d = fresh()
        let s = Settings(defaults: d)
        s.setTimeFormat(.twentyFourHour)
        let saved = s.json("prayer_times_settings")
        #expect(saved["prayerCalcMethod"] as? String == "karachi")
        #expect(saved["timeFormat"] as? String == "twentyFourHour")
        s.setQuranView({ var v = QuranViewSettings(); v.arabicFontSize = 32; v.viewMode = .paperCream; return v }())
        let view = Settings(defaults: d).quranView
        #expect(view.arabicFontSize == 32 && view.viewMode == .paperCream && view.translationEditionId == "en.asad")
    }
}
