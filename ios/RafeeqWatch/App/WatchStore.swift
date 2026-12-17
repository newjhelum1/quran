import CoreLocation
import Observation
import RafeeqCore
import WatchConnectivity
import WidgetKit

/**
 * The watch's settings: the iPhone's, sent by its WatchSync whenever they change and kept in
 * the app group for the complications. With no iPhone settings yet, the watch can find its own
 * place and use Rafeeq's defaults until the iPhone's arrive.
 */
@MainActor @Observable
final class WatchStore: NSObject {
    static let shared = WatchStore()

    private(set) var config = WatchConfig.load()
    private(set) var locating = false
    @ObservationIgnored private let manager = CLLocationManager()
    @ObservationIgnored private var started = false

    func start() {
        guard !started else { return }
        started = true
        manager.delegate = self
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func apply(_ new: WatchConfig) {
        guard new != config else { return }
        config = new
        new.save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Asks the iPhone for its settings; they come back by reply.
    fileprivate func askPhone() {
        let session = WCSession.default
        guard session.activationState == .activated, session.isReachable else { return }
        session.sendMessage(["want": "config"]) { reply in
            guard let config = WatchConfig(dictionary: reply) else { return }
            Task { @MainActor in WatchStore.shared.apply(config) }
        } errorHandler: { _ in }
    }

    /// The watch's own place, with Rafeeq's default settings.
    func locate() {
        locating = true
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        } else {
            manager.requestLocation()
        }
    }

    fileprivate func located(_ location: CLLocation?) {
        guard let location else {
            locating = false
            return
        }
        Task {
            let city = try? await CLGeocoder().reverseGeocodeLocation(location).first?.locality
            let s = RafeeqCore.Settings(defaults: UserDefaults(suiteName: "watch.defaults") ?? .standard)
            apply(WatchConfig(
                latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, city: city,
                calcMethod: s.calcMethod.stored, asrMethod: s.asrMethod.stored, highLatitude: s.highLatitude.stored,
                hijriCorrection: s.hijriCorrection.stored, timeFormat: s.timeFormat.stored,
                language: Locale.current.language.languageCode?.identifier == "ur" ? "ur" : "en"
            ))
            locating = false
        }
    }
}

extension WatchStore: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        // Read here: the dictionary itself can't cross to the main actor, the config can.
        let config = WatchConfig(dictionary: session.receivedApplicationContext)
        Task { @MainActor in
            if let config {
                WatchStore.shared.apply(config)
            } else if WatchStore.shared.config == nil {
                WatchStore.shared.askPhone()
            }
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        guard let config = WatchConfig(dictionary: context) else { return }
        Task { @MainActor in WatchStore.shared.apply(config) }
    }
}

extension WatchStore: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            let store = WatchStore.shared
            guard store.locating else { return }
            switch status {
            case .authorizedWhenInUse, .authorizedAlways: store.manager.requestLocation()
            case .denied, .restricted: store.locating = false
            default: break
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let last = locations.last
        Task { @MainActor in WatchStore.shared.located(last) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in WatchStore.shared.located(nil) }
    }
}
