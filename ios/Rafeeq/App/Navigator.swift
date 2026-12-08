import RafeeqCore
import SwiftUI
import UIKit

/// The screens pushed over the tabs.
enum Route: Hashable {
    case prayerTimes
    case location
    case countryPicker
    case cityPicker
    case hijriCalendar
    case asmaList(nabi: Bool)
    case asmaDetail(refs: [String], index: Int)
    case namaz(tab: Int)
    case namazGuide
    case wudu
    case ayahPicture
    case sixteenLine
    case notificationEditor(String)
    case search
    case calculationMethod
    case notificationSettings
    case quranSettings
    case licences
    case licenceDetail(Int)
    case version
    case developer
    case chooseReciter
    case translationPicker
    case quranReader(surah: Int?, ayah: Int?, juz: Int?)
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
        viewControllers.count > 1
    }
}
