import Foundation
import Testing
@testable import RafeeqCore

/// Notification settings read and write as the Android app's, and the reminder plan.
@MainActor
struct NotificationTests {
    func fresh() -> UserDefaults {
        let name = "rafeeq-tests-\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    @Test func readsAndWritesTheAndroidSettings() {
        let d = fresh()
        d.set(#"{"notificationSettings":{"0":false,"isha":false},"notificationSounds":{"asr":"silent","sunrise":"falahSound"},"notificationTiming":"tenMinutesEarlier","timeFormat":"twentyFourHour"}"#, forKey: "flutter.prayer_times_settings")
        let s = Settings(defaults: d)
        let n = s.notifications
        // The old index keys: 0 is Fajr.
        #expect(!n.isEnabled(.fajr) && !n.isEnabled(.isha) && n.isEnabled(.dhuhr) && n.isEnabled(.suhoor))
        #expect(n.sound(.asr) == .silent && n.sound(.dhuhr) == .azan && n.sound(.sunrise) == .default && n.sound(.iftar) == .default)
        // Sunrise, noon and sunset keep the default sound; Tahajjud starts silent.
        #expect(n.sound(.noon) == .default && n.sound(.tahajjud) == .silent && n.isEnabled(.tahajjud))
        #expect(n.timing == .tenMinutesEarlier)

        var changed = 0
        s.onRemindersChanged = { changed += 1 }
        s.setNotificationEnabled(.fajr, true)
        s.setNotificationSound(.eid, .azan) // not offered for Eid
        s.setNotificationTiming(.onTime)
        #expect(changed == 2)
        let again = Settings(defaults: d)
        #expect(again.notifications.isEnabled(.fajr) && again.notifications.timing == .onTime && again.notifications.sound(.eid) == .default)
        #expect(again.timeFormat == .twentyFourHour)
    }

    @Test func plansTenDaysSoonestFirst() {
        let karachi = UserLocation(latitude: 24.86, longitude: 67.0)
        let zone = TimeZone(identifier: "Asia/Karachi")!
        // 2026-12-08 13:00 in Karachi: Fajr, Sunrise and Dhuhr of that day are past.
        let now = Date(timeIntervalSince1970: 1_796_716_800)
        var settings = NotificationSettings()
        settings.enabled[.sunrise] = false
        settings.enabled[.noon] = false
        settings.enabled[.sunset] = false
        settings.enabled[.tahajjud] = false
        let plan = ReminderPlan.make(
            location: karachi, settings: settings, method: .karachi, asr: .hanafi, highLatitude: .angleBased,
            hijriCorrection: .none, language: .english, now: now, zone: zone
        )
        #expect(plan.map(\.at) == plan.map(\.at).sorted())
        #expect(plan.allSatisfy { $0.at >= Int(now.timeIntervalSince1970 * 1000) && $0.key != .sunrise })
        // No Ramadan or Eid in these days: five prayers a day, less the morning's past ones.
        #expect(plan.count == 10 * 5 - 2)
        #expect(plan.first?.id == "prayer-20261208-asr")
        #expect(plan.first(where: { $0.id == "prayer-20261211-dhuhr" })?.title == "Jumma")
        #expect(plan.first?.body == "It's time for Asr.")
    }

    @Test func saysWhereAndWhatTime() {
        #expect(ReminderPlan.body(.asr, .english, city: "Islamabad") == "It's time for Asr in Islamabad.")
        #expect(ReminderPlan.body(.dhuhr, .english, city: "Jhelum", friday: true) == "It's time for Jumma in Jhelum.")
        #expect(ReminderPlan.body(.sunrise, .english, city: nil) == "The sun is rising.")
        #expect(ReminderPlan.body(.asr, .urdu, city: "Islamabad") == "Islamabad میں عصر کا وقت ہو گیا ہے۔")
        let karachi = UserLocation(latitude: 24.86, longitude: 67.0, city: "Karachi")
        let zone = TimeZone(identifier: "Asia/Karachi")!
        let now = Date(timeIntervalSince1970: 1_796_716_800)
        let plan = ReminderPlan.make(
            location: karachi, settings: NotificationSettings(), method: .karachi, asr: .hanafi, highLatitude: .angleBased,
            hijriCorrection: .none, language: .english, days: 2, now: now, zone: zone
        )
        // The rest of the 8th (Asr, sunset, Maghrib, Isha, Tahajjud) and all nine of the 9th.
        #expect(plan.count == 5 + 9)
        #expect(plan.filter { $0.key == .tahajjud }.allSatisfy { $0.sound == .silent })
    }
}
