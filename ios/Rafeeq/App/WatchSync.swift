import Foundation
import RafeeqCore
#if canImport(WatchConnectivity) && !targetEnvironment(macCatalyst)
import WatchConnectivity
#endif

/**
 * Keeps the Apple Watch app's settings in step with the iPhone's: the place and everything the
 * prayer times, the Hijri date and the watch's text depend on, sent as the latest application
 * context whenever one of them changes. The watch works the times out itself from there, so it
 * keeps going without the phone nearby. Nothing on the Mac, or without a paired watch.
 */
@MainActor
final class WatchSync: NSObject {
    static let shared = WatchSync()

    func start() {
        #if canImport(WatchConnectivity) && !targetEnvironment(macCatalyst)
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
        watch()
        #endif
    }

    /// The settings as the watch takes them; nil until there is a place.
    static var config: WatchConfig? {
        let s = RafeeqCore.Settings.shared
        guard let location = s.location else { return nil }
        return WatchConfig(
            latitude: location.latitude, longitude: location.longitude, city: location.city,
            calcMethod: s.calcMethod.stored, asrMethod: s.asrMethod.stored, highLatitude: s.highLatitude.stored,
            hijriCorrection: s.hijriCorrection.stored, timeFormat: s.timeFormat.stored, language: s.language.code
        )
    }

    #if canImport(WatchConnectivity) && !targetEnvironment(macCatalyst)
    /// Sends the settings now, and again each time one of them changes.
    private func watch() {
        send()
        withObservationTracking {
            let s = RafeeqCore.Settings.shared
            _ = (s.location, s.calcMethod, s.asrMethod, s.highLatitude, s.hijriCorrection, s.timeFormat, s.language)
        } onChange: {
            Task { @MainActor in WatchSync.shared.watch() }
        }
    }

    /// The last settings sent, for the watch's questions (answered off the main thread).
    nonisolated(unsafe) static var latest: [String: Any] = [:]

    private func send() {
        guard let config = Self.config else { return }
        Self.latest = config.dictionary
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        try? session.updateApplicationContext(Self.latest)
    }
    #endif
}

#if canImport(WatchConnectivity) && !targetEnvironment(macCatalyst)
extension WatchSync: WCSessionDelegate {
    nonisolated func session(_ session: WCSession, activationDidCompleteWith state: WCSessionActivationState, error: Error?) {
        Task { @MainActor in WatchSync.shared.send() }
    }

    /// The watch app was installed or the watch changed: it gets the settings straight away.
    nonisolated func sessionWatchStateDidChange(_ session: WCSession) {
        Task { @MainActor in WatchSync.shared.send() }
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        // A new watch was paired: start again with it.
        session.activate()
    }

    /// The watch asks when it has nothing yet.
    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        replyHandler(WatchSync.latest)
    }
}
#endif
