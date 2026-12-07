import FirebaseCore
import FirebaseRemoteConfig
import Foundation
import Observation

/// Features switched on or off from Firebase Remote Config, without an update
/// (the iOS side of the Android app's data/Features.kt, with the same keys).
///
/// Offline first: the last value heard is kept on the phone and used straight away
/// at launch, so the screen never waits for the network. Only a successful fetch
/// changes anything. Debug builds have no Firebase, so there everything is on.
@MainActor @Observable
final class Features {
    static let shared = Features()

    /// Remote Config key: true shows the Prophet's ﷺ 99 names.
    nonisolated static let asmaUnNabiKey = "asma_un_nabi_enabled"
    /// Remote Config key: JSON for the Home countdown to Ramadan and the Eids.
    nonisolated static let homeCountdownKey = "home_countdown"
    /// Remote Config key: true lists the Wedding Invitation Card Maker app.
    nonisolated static let weddingAppLiveKey = "wedding_app_live"

    /// Show the Prophet's ﷺ 99 names. On by default.
    private(set) var asmaUnNabi = true
    /// The countdown's settings; empty means every default (all on).
    private(set) var homeCountdown = ""
    /// Show the Wedding Invitation app in "Our other apps" (hidden until it is live).
    private(set) var weddingAppLive = false

    private let store = UserDefaults(suiteName: "features") ?? .standard
    private var listener: ConfigUpdateListenerRegistration?

    private init() {}

    #if DEBUG
    private let debug = true
    #else
    private let debug = false
    #endif

    func start() {
        asmaUnNabi = debug || (store.object(forKey: Self.asmaUnNabiKey) as? Bool ?? true)
        homeCountdown = store.string(forKey: Self.homeCountdownKey) ?? ""
        weddingAppLive = store.bool(forKey: Self.weddingAppLiveKey)
        guard !debug, FirebaseApp.app() != nil else { return }

        let config = RemoteConfig.remoteConfig()
        let settings = RemoteConfigSettings()
        settings.minimumFetchInterval = 3600
        config.configSettings = settings
        config.setDefaults([
            Self.asmaUnNabiKey: true as NSObject,
            Self.homeCountdownKey: "" as NSObject,
            Self.weddingAppLiveKey: false as NSObject,
        ])
        config.fetchAndActivate { status, _ in
            guard status != .error else { return }
            Task { @MainActor in Features.shared.apply() }
        }
        // Changes made in the console reach open apps without a restart.
        listener = config.addOnConfigUpdateListener { update, error in
            guard error == nil, let keys = update?.updatedKeys,
                  !keys.isDisjoint(with: [Self.asmaUnNabiKey, Self.homeCountdownKey, Self.weddingAppLiveKey])
            else { return }
            RemoteConfig.remoteConfig().activate { _, error in
                guard error == nil else { return }
                Task { @MainActor in Features.shared.apply() }
            }
        }
    }

    private func apply() {
        let config = RemoteConfig.remoteConfig()
        asmaUnNabi = config[Self.asmaUnNabiKey].boolValue
        homeCountdown = config[Self.homeCountdownKey].stringValue
        weddingAppLive = config[Self.weddingAppLiveKey].boolValue
        store.set(asmaUnNabi, forKey: Self.asmaUnNabiKey)
        store.set(homeCountdown, forKey: Self.homeCountdownKey)
        store.set(weddingAppLive, forKey: Self.weddingAppLiveKey)
    }
}
