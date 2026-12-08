import RafeeqCore
import SwiftUI
import UIKit

/// The photo behind the Home prayer card, one for each part of the day. The sky
/// (under the labels) and the land (under the countdown) can differ in brightness,
/// so each has its own text colour: lightTop and lightBottom mean white text there.
enum PrayerScene: String, CaseIterable {
    case fajr, sunrise, dhuhr, asr, sunset, maghrib, isha

    var lightTop: Bool { [.fajr, .maghrib, .isha].contains(self) }
    var lightBottom: Bool { self != .dhuhr }

    @MainActor var image: UIImage? { SceneImages.image(self) }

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

@MainActor
private enum SceneImages {
    static var cache: [PrayerScene: UIImage] = [:]

    static func image(_ scene: PrayerScene) -> UIImage? {
        if let hit = cache[scene] { return hit }
        guard let path = Bundle.main.path(forResource: "prayer_\(scene.rawValue)", ofType: "webp"),
              let image = UIImage(contentsOfFile: path) else { return nil }
        cache[scene] = image
        return image
    }
}

extension LocalDateTime {
    func plusMinutes(_ minutes: Int) -> LocalDateTime { plusMillis(minutes * 60_000) }
}

/// The scene, and a slow cross-dissolve to the next one when the time comes: the new
/// photo fades in over the old while easing back from a slight zoom.
struct PrayerSceneArt: View {
    let scene: PrayerScene
    @State private var shown: PrayerScene?
    @State private var leaving: PrayerScene?
    @State private var enter = 1.0
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let current = shown ?? scene
        ZStack {
            if let leaving { photo(leaving) }
            photo(current)
                .opacity(enter)
                .scaleEffect(still ? 1 : 1.06 - 0.06 * enter)
        }
        .clipped()
        .onChange(of: scene) { _, next in
            guard next != current else { return }
            leaving = current
            shown = next
            enter = 0
            withAnimation(Motion.easeOut(still ? 0.3 : 1.6)) { enter = 1 } completion: { leaving = nil }
        }
    }

    private func photo(_ scene: PrayerScene) -> some View {
        Color.clear.overlay {
            if let image = scene.image {
                Image(uiImage: image).resizable().scaledToFill()
            }
        }
        .clipped()
    }
}
