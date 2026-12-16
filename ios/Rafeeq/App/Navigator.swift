import RafeeqCore
import SwiftUI
import UIKit

/// The screens pushed over the tabs.
enum Route: Hashable {
    case prayerTimes
    case hijriCalendar
    case asmaList(nabi: Bool)
    case asmaDetail(refs: [String], index: Int)
    case namaz(tab: Int)
    case namazGuide
    case wudu
    case ayahPicture(surah: Int?, ayah: Int?, asma: Int?, nabi: Bool)
    case pictureSurahPicker
    case pictureAyahPicker
    case sixteenLine
    case sixteenLineIndex(page: Int)
    case notificationEditor(String)
    case insights
    case calculationMethod
    case notificationSettings
    case notificationSound(String)
    case quranSettings
    case licences
    case licenceDetail(Int)
    case version
    #if DEBUG
    // The Developer screens, in debug builds only: the screen, its stored data, one stored
    // key's value and the pending notifications.
    case developer
    case developerStorage
    case developerValue(String)
    case developerNotifications
    #endif
    case chooseReciter
    case translationPicker(forPicture: Bool)
    case quranReader(surah: Int?, ayah: Int?, juz: Int?)
    case quranSectionPicker(juz: Bool, audio: Bool)
    case quranAyahPicker(audio: Bool)
    case ayahFocus
    case prayerAdvanced
    case feedback
    case customizeHome
    case customizeToday
}

/// The tab shown and the screens pushed over it.
@MainActor @Observable
final class Navigator {
    static let shared = Navigator()

    var tab = Tab.home
    var path: [Route] = []
    /// False until onboarding is finished; till then it stands in for the tabs.
    var onboarded = RafeeqCore.Settings.shared.flag(onboardingDone)

    enum Tab: Int, CaseIterable { case home, quran, qibla, settings }

    func push(_ route: Route) { path.append(route) }

    func pop() { if !path.isEmpty { path.removeLast() } }
}

// The app draws its own app bars, so the system bar is hidden; this keeps the
// edge swipe that goes back.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        guard viewControllers.count > 1 else { return false }
        // The keyboard goes down as the swipe starts, as the back arrow does first.
        view.endEditing(true)
        return true
    }

    /// A touch in the app bar is left to it: there the edge swipe would hold the back arrow's tap
    /// until it had decided it was no swipe, so going back by the arrow could lag.
    public func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        guard gestureRecognizer === interactivePopGestureRecognizer else { return true }
        return touch.location(in: view).y > view.safeAreaInsets.top + 56
    }
}
