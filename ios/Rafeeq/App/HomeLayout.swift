import Foundation
import Observation

/// What Home shows, as the person set it in Settings › Customize Home: the Ramadan and Eid
/// countdown, the prayer card, the Explore items one by one (at least
/// [minExplore] stay), Today, the ayah of the day and the share card. The dates at the
/// top always show. Everything is on until turned off.
@MainActor @Observable
final class HomeLayout {
    static let shared = HomeLayout()

    /// The fewest Explore items Home keeps.
    static let minExplore = 3

    /// The bottom bar shows its icons only, no names (Settings › Bottom bar).
    private(set) var tabIconsOnly: Bool
    /// The Ramadan and Eid countdown at the top of Home; off hides it.
    private(set) var countdown: Bool
    private(set) var prayerCard: Bool
    private(set) var today: Bool
    private(set) var dailyAyah: Bool
    private(set) var share: Bool
    /// The Explore items turned off, by id (the same ids as the Android app).
    private(set) var hiddenExplore: Set<String>
    /// Today's times turned on or off (Customize Today), by DayTime; the rest keep their default.
    private(set) var todayTimes: [String: Bool]

    @ObservationIgnored private let defaults = UserDefaults.standard

    private init() {
        let store = UserDefaults.standard
        func flag(_ key: String) -> Bool { store.object(forKey: "home.\(key)") as? Bool ?? true }
        // Names under the icons unless turned off.
        tabIconsOnly = store.object(forKey: "home.tabIconsOnly") as? Bool ?? false
        countdown = flag("countdown")
        prayerCard = flag("prayerCard")
        today = flag("today")
        dailyAyah = flag("dailyAyah")
        share = flag("share")
        hiddenExplore = Set(store.stringArray(forKey: "home.hiddenExplore") ?? [])
        todayTimes = store.dictionary(forKey: "home.todayTimes") as? [String: Bool] ?? [:]
    }

    /// Whether Today lists [time]: the five prayers always do.
    func showsOnToday(_ time: DayTime) -> Bool {
        time.isPrayer || (todayTimes[time.rawValue] ?? time.onTodayByDefault)
    }

    func setOnToday(_ time: DayTime, _ on: Bool) {
        guard !time.isPrayer else { return }
        todayTimes[time.rawValue] = on
        defaults.set(todayTimes, forKey: "home.todayTimes")
    }

    func setTabIconsOnly(_ on: Bool) { tabIconsOnly = on; defaults.set(on, forKey: "home.tabIconsOnly") }
    func setCountdown(_ on: Bool) { countdown = on; defaults.set(on, forKey: "home.countdown") }
    func setPrayerCard(_ on: Bool) { prayerCard = on; defaults.set(on, forKey: "home.prayerCard") }
    func setToday(_ on: Bool) { today = on; defaults.set(on, forKey: "home.today") }
    func setDailyAyah(_ on: Bool) { dailyAyah = on; defaults.set(on, forKey: "home.dailyAyah") }
    func setShare(_ on: Bool) { share = on; defaults.set(on, forKey: "home.share") }

    func shows(_ explore: String) -> Bool { !hiddenExplore.contains(explore) }

    /// Shows or hides an Explore item; false when hiding it would leave fewer than
    /// [minExplore] of [available].
    @discardableResult
    func setExplore(_ id: String, _ on: Bool, available: [String]) -> Bool {
        if !on && available.filter(shows).count <= Self.minExplore { return false }
        if on { hiddenExplore.remove(id) } else { hiddenExplore.insert(id) }
        defaults.set(Array(hiddenExplore).sorted(), forKey: "home.hiddenExplore")
        return true
    }
}
