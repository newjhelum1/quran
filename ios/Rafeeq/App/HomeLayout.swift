import Foundation
import Observation

/// What Home shows, as the person set it in Settings › Customize Home: the big Ramadan and
/// Eid countdown or the slim bar, the prayer card, the Explore items one by one (at least
/// [minExplore] stay), Today, the forbidden salat times and the share card. The dates at the
/// top always show. Everything is on until turned off.
@MainActor @Observable
final class HomeLayout {
    static let shared = HomeLayout()

    /// The fewest Explore items Home keeps.
    static let minExplore = 3

    private(set) var bigCountdown: Bool
    private(set) var prayerCard: Bool
    private(set) var today: Bool
    private(set) var forbidden: Bool
    private(set) var share: Bool
    /// The Explore items turned off, by id (the same ids as the Android app).
    private(set) var hiddenExplore: Set<String>

    @ObservationIgnored private let defaults = UserDefaults.standard

    private init() {
        let store = UserDefaults.standard
        func flag(_ key: String) -> Bool { store.object(forKey: "home.\(key)") as? Bool ?? true }
        bigCountdown = flag("bigCountdown")
        prayerCard = flag("prayerCard")
        today = flag("today")
        forbidden = flag("forbidden")
        share = flag("share")
        hiddenExplore = Set(store.stringArray(forKey: "home.hiddenExplore") ?? [])
    }

    func setBigCountdown(_ on: Bool) { bigCountdown = on; defaults.set(on, forKey: "home.bigCountdown") }
    func setPrayerCard(_ on: Bool) { prayerCard = on; defaults.set(on, forKey: "home.prayerCard") }
    func setToday(_ on: Bool) { today = on; defaults.set(on, forKey: "home.today") }
    func setForbidden(_ on: Bool) { forbidden = on; defaults.set(on, forKey: "home.forbidden") }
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
