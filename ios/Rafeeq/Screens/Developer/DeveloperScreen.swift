#if DEBUG
import RafeeqCore
import SwiftUI

/// Debug builds only: the app's details, its stored data, its pending notifications and the
/// one-time flags. Unlike the app's own screens it is a plain iOS list under the system bar.
struct DeveloperScreen: View {
    @Environment(\.colorScheme) private var scheme
    @State private var storedCount: Int?
    @State private var pendingCount: Int?
    @State private var permission: String?
    @AppStorage(OnboardingWelcomeDesign.key) private var welcomeDesign = OnboardingWelcomeDesign.marquee

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        List {
            Section("App") {
                LabeledContent("Brand", value: Brand.quran ? "Quran" : "Rafeeq")
                LabeledContent("Bundle ID", value: Bundle.main.bundleIdentifier ?? "–")
                LabeledContent("Version", value: Self.version)
                LabeledContent("iOS", value: UIDevice.current.systemVersion)
                LabeledContent("Device", value: Self.deviceModel)
                LabeledContent("Language", value: languageName(settings.language))
                LabeledContent("Theme", value: themeName(settings.themeMode))
            }

            Section {
                NavigationLink(value: Route.developerStorage) {
                    LabeledContent {
                        Text(storedCount.map { "\($0) keys" } ?? "…")
                    } label: {
                        Label("Stored Data", systemImage: "internaldrive")
                    }
                }
            } header: {
                Text("UserDefaults")
            } footer: {
                Text("Every key the app keeps, as Android's Shared Preferences. Swipe a key to delete it.")
            }

            Section("Notifications") {
                LabeledContent("Permission", value: permission ?? "…")
                NavigationLink(value: Route.developerNotifications) {
                    LabeledContent {
                        Text(pendingCount.map(String.init) ?? "…")
                    } label: {
                        Label("Pending", systemImage: "bell")
                    }
                }
                Button("Send a Test in 5 Seconds", systemImage: "bell.badge", action: sendTest)
            }

            Section {
                Picker("Welcome Design", selection: $welcomeDesign) {
                    ForEach(OnboardingWelcomeDesign.allCases) { Text($0.name).tag($0) }
                }
                Button("Show Onboarding Now", systemImage: "play.rectangle") {
                    let nav = Navigator.shared
                    OnboardingFlow.shared.step = .welcome
                    nav.path = []
                    nav.onboarded = false
                }
            } header: {
                Text("Onboarding")
            } footer: {
                Text("Pick the welcome page's design, then show onboarding to see it. Finishing it brings you back to the app.")
            }

            Section {
                DeveloperFlagToggle("Onboarding Done", key: onboardingDone)
                DeveloperFlagToggle("First-Launch Note Seen", key: firstNoteSeenKey)
                // CountdownTip.swift keeps this key private.
                DeveloperFlagToggle("Countdown Tip Seen", key: "homeCountdownTipSeen.v1")
            } header: {
                Text("One-Time Flags")
            } footer: {
                Text("Turn a flag off to see its screen or note again the next time the app opens.")
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .navigationTitle("Developer")
        .navigationBarTitleDisplayMode(.large)
        // Runs again each time the screen comes back, after a delete or a test.
        .task { await refresh() }
    }

    private func refresh() async {
        storedCount = AppDefaults.all().count
        permission = await PendingNotification.permission()
        pendingCount = await PendingNotification.all().count
    }

    private func sendTest() {
        Task {
            guard await Reminders.shared.requestPermission() else {
                Toast.show("Notifications are off for this app")
                return
            }
            do {
                try await PendingNotification.scheduleTest()
                Toast.show("A test notification in 5 seconds")
            } catch {
                Toast.show("Couldn't schedule it: \(error.localizedDescription)")
            }
            await refresh()
        }
    }

    private func languageName(_ language: AppLanguage) -> String {
        let name = Locale(identifier: "en").localizedString(forLanguageCode: language.code) ?? language.code
        return "\(name) (\(language.code))"
    }

    private func themeName(_ mode: ThemeMode) -> String {
        let name = mode.rawValue.capitalized
        guard mode == .system else { return name }
        return "\(name) (\(scheme == .dark ? "Dark" : "Light"))"
    }

    private static var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(short) (\(build))"
    }

    /// The hardware model, such as "iPhone17,1"; UIDevice only says "iPhone".
    private static var deviceModel: String {
        var system = utsname()
        uname(&system)
        return withUnsafeBytes(of: &system.machine) { bytes in
            String(decoding: bytes.prefix { $0 != 0 }, as: UTF8.self)
        }
    }
}
#endif
