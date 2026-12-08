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
    case ayahPicture(surah: Int?, ayah: Int?, asma: Int?, nabi: Bool)
    case pictureSurahPicker
    case pictureAyahPicker
    case sixteenLine
    case sixteenLineIndex(page: Int)
    case notificationEditor(String)
    case search
    case calculationMethod
    case notificationSettings
    case notificationSound(String)
    case notificationTiming
    case quranSettings
    case licences
    case licenceDetail(Int)
    case version
    case developer
    case chooseReciter
    case translationPicker(forPicture: Bool)
    case quranReader(surah: Int?, ayah: Int?, juz: Int?)
    case quranSectionPicker(juz: Bool, audio: Bool)
    case quranAyahPicker(audio: Bool)
    case ayahFocus
    case prayerAdvanced
    case feedback
    case customizeHome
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

// Search grows out of Home's search button: a zoom transition on iOS 18 and later.

extension EnvironmentValues {
    @Entry var zoomSpace: Namespace.ID?
}

private let searchZoomID = "search"

private struct SearchZoomSource: ViewModifier {
    @Environment(\.zoomSpace) private var space

    func body(content: Content) -> some View {
        if #available(iOS 18, *), let space {
            content.matchedTransitionSource(id: searchZoomID, in: space) { $0.clipShape(RoundedRectangle(cornerRadius: 20)) }
        } else {
            content
        }
    }
}

private struct SearchZoomDestination: ViewModifier {
    @Environment(\.zoomSpace) private var space

    func body(content: Content) -> some View {
        if #available(iOS 18, *), let space {
            content.navigationTransition(.zoom(sourceID: searchZoomID, in: space))
        } else {
            content
        }
    }
}

extension View {
    func searchZoomSource() -> some View { modifier(SearchZoomSource()) }
    func searchZoomDestination() -> some View { modifier(SearchZoomDestination()) }
}
