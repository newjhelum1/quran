import FirebaseCore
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
        // Lists stop where their content ends, with no rubber-band bounce past it.
        UIScrollView.appearance().bounces = false
    }

    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(Features.shared)
        }
        // Top the prayer reminders up whenever the app comes forward.
        .onChange(of: phase, initial: true) {
            if phase == .active { Reminders.shared.scheduleSoon() }
        }
    }
}
