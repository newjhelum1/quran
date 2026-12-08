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
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(Features.shared)
        }
    }
}
