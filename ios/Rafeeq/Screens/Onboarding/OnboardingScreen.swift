import RafeeqCore
import SwiftUI

/// The Android app's flag, so the same key marks onboarding done.
let onboardingDone = "onboarding_completed_v2"

/// First run, as iOS sets itself up: an animated welcome, then a page a step (language,
/// notifications, location, theme), each a large symbol, a title and native grouped rows.
/// The steps swipe sideways like the Qur'an tab's pages, or move on with Continue, held at the
/// bottom; Back and the step dots are at the top.
struct OnboardingScreen: View {
    let finish: () -> Void
    @Environment(\.palette) private var p
    @State private var flow = OnboardingFlow.shared
    @State private var busy = false
    @State private var locationTouched = RafeeqCore.Settings.shared.location != nil
    @State private var quietOnNext = false

    var body: some View {
        let step = flow.step
        VStack(spacing: 0) {
            OnboardingTopBar(step: step) { go(OnboardingStep(rawValue: step.rawValue - 1)!) }
            // The steps side by side: swiped between, or moved on by Continue.
            SegmentPager(selection: $flow.step) { shown in
                page(shown, current: shown == step)
            }
            OnboardingButtons(
                title: tr(step == .welcome ? "getStarted" : step == .theme ? "finish" : "continueText"),
                loading: busy,
                next: onNext,
                later: step == .notifications ? { next() } : nil
            )
        }
        .background(Color(uiColor: .systemGroupedBackground).ignoresSafeArea())
        // A light tap as each step comes in.
        .haptic(.impact(weight: .light), trigger: flow.step)
        .tint(p.accent)
        .onAppear {
            // Onboarding starts on the system theme.
            if !flow.began {
                flow.began = true
                if RafeeqCore.Settings.shared.themeMode != .system { RafeeqCore.Settings.shared.setThemeMode(.system) }
            }
        }
    }

    private func go(_ next: OnboardingStep) {
        withAnimation(.smooth(duration: 0.35)) { flow.step = next }
    }

    private func next() {
        if flow.step == .theme {
            RafeeqCore.Settings.shared.setFlag(onboardingDone)
            finish()
        } else {
            go(OnboardingStep(rawValue: flow.step.rawValue + 1)!)
        }
    }

    private func onNext() {
        switch flow.step {
        case .notifications:
            busy = true
            Task {
                _ = await Reminders.shared.requestPermission()
                Reminders.shared.scheduleSoon()
                busy = false
                next()
            }
        case .location:
            if locationTouched || RafeeqCore.Settings.shared.location != nil {
                next()
            } else {
                quietOnNext = true
                useGps()
            }
        default:
            next()
        }
    }

    /// The phone's position. A fix can take a while indoors, so after four seconds
    /// onboarding moves on and the search carries on, saving when it lands.
    private func useGps() {
        Task {
            await LocationService.shared.requestPermission()
            busy = true
            let search = LocationService.shared.locate()
            let quick: LocationService.Located? = await withCheckedContinuation { continuation in
                let once = Once<LocationService.Located?>(continuation)
                Task { once.resume(await search.value) }
                Task {
                    try? await Task.sleep(for: .seconds(4))
                    once.resume(nil)
                }
            }
            busy = false
            guard let quick else {
                quietOnNext = false
                if flow.step == .location { next() }
                Toast.show(await search.value.message)
                return
            }
            if quietOnNext {
                quietOnNext = false
                next()
            } else {
                Toast.show(quick.message)
            }
        }
    }

    @ViewBuilder
    private func page(_ step: OnboardingStep, current: Bool) -> some View {
        let settings = RafeeqCore.Settings.shared
        switch step {
        case .welcome:
            OnboardingWelcome(current: current)
        case .language:
            OnboardingPage(step: step, current: current, title: tr("selectLanguage"), subtitle: tr("onboardingLanguageDescription")) {
                Section {
                    ForEach(AppLanguage.allCases, id: \.self) { option in
                        OnboardingChoiceRow(title: languageLabel(option), chosen: settings.language == option) {
                            AppDirection.setLanguage(option)
                        }
                    }
                }
            }
        case .notifications:
            OnboardingPage(step: step, current: current, title: tr("allowNotifications"), subtitle: tr("onboardingNotificationsDescription")) {
                Section {
                    OnboardingNotificationBanner()
                        .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                        .listRowBackground(Color.clear)
                }
            }
        case .location:
            OnboardingPage(step: step, current: current, title: tr("location"), subtitle: tr("onboardingLocationDescription")) {
                OnboardingLocationRows(locating: busy) {
                    guard !busy else { return }
                    locationTouched = true
                    useGps()
                } manual: {
                    locationTouched = true
                    LocationSheet.shared.show()
                }
            }
        case .theme:
            OnboardingPage(step: step, current: current, title: tr("theme"), subtitle: tr("onboardingThemeDescription")) {
                Section {
                    OnboardingThemePicker()
                }
            }
        }
    }
}
