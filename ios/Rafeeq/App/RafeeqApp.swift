import FirebaseCore
import RafeeqCore
import SwiftUI

@main
struct RafeeqApp: App {
    init() {
        // Release builds carry the Firebase config; Debug builds go without, as on Android.
        if Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil {
            FirebaseApp.configure()
        }
        Features.shared.start()
        Reminders.shared.start()
        Insights.shared.start()
        WatchSync.shared.start()
        // Lists stop where their content ends, with no rubber-band bounce past it.
        UIScrollView.appearance().bounces = false
        #if DEBUG
        ShotLaunch.apply()
        #endif
        AppDirection.apply(RafeeqCore.Settings.shared.language)
        #if DEBUG && targetEnvironment(macCatalyst)
        DevDriver.start()
        #endif
    }

    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(Features.shared)
                .onAppear { MacWindow.configure() }
        }
        .commands { AppCommands() }
        // Top the prayer reminders up whenever the app comes forward.
        .onChange(of: phase, initial: true) {
            Insights.shared.setActive(phase == .active)
            if phase == .active {
                Reminders.shared.scheduleSoon()
                Task { await Insights.shared.countAzans() }
            }
        }
    }
}
