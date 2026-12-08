import RafeeqCore
import SwiftUI
import UserNotifications

/// The Android app's flag, so the same key marks onboarding done.
let onboardingDone = "onboarding_completed_v2"

private enum Step: Int, CaseIterable { case welcome, language, notifications, location, theme }

private let actionsHeight: CGFloat = 52

/// Resumes a continuation once, whichever of several racers gets there first.
@MainActor
private final class Once<T: Sendable> {
    private var continuation: CheckedContinuation<T, Never>?
    init(_ continuation: CheckedContinuation<T, Never>) { self.continuation = continuation }
    func resume(_ value: T) {
        continuation?.resume(returning: value)
        continuation = nil
    }
}

/// First run: welcome, language, notifications, location, theme.
struct OnboardingScreen: View {
    let finish: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var step = Step.welcome
    @State private var forward = true
    @State private var busy = false
    @State private var locationTouched = RafeeqCore.Settings.shared.location != nil
    @State private var quietOnNext = false
    @State private var draft = LocationDraft.shared

    var body: some View {
        let rtl = language.rtl
        let sign: CGFloat = (forward ? 1 : -1) * (rtl ? -1 : 1)
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                page(step)
                    .id(step)
                    .frame(maxWidth: 680)
                    .transition(still ? .opacity : .asymmetric(
                        insertion: .offset(x: 90 * sign).combined(with: .opacity),
                        removal: .offset(x: -90 * sign).combined(with: .opacity)
                    ))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            Actions(step: step, loading: busy || draft.updatingManual, back: { go(Step(rawValue: step.rawValue - 1)!) }, next: onNext)
        }
        .background {
            ZStack {
                EventSky(top: statusBarHeight, decorations: false)
                // The lantern and crescent hang over the welcome page only, where the emblem leaves them room.
                EventSky(top: statusBarHeight).opacity(step == .welcome ? 1 : 0)
                    .animation(Motion.easeOut(Motion.page), value: step)
            }
        }
        .onAppear {
            draft.reset()
            // Onboarding starts on the system theme.
            if RafeeqCore.Settings.shared.themeMode != .system { RafeeqCore.Settings.shared.setThemeMode(.system) }
        }
    }

    private func go(_ next: Step) {
        forward = next.rawValue > step.rawValue
        withAnimation(Motion.easeOut(Motion.page)) { step = next }
    }

    private func next() {
        if step == .theme {
            RafeeqCore.Settings.shared.setFlag(onboardingDone)
            finish()
        } else {
            go(Step(rawValue: step.rawValue + 1)!)
        }
    }

    private func onNext() {
        switch step {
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
                if step == .location { next() }
                Toast.show(await search.value.message)
                return
            }
            if quick == .updated {
                draft.reset()
                draft.manualExpanded = false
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
    private func page(_ step: Step) -> some View {
        let settings = RafeeqCore.Settings.shared
        switch step {
        case .welcome:
            Page(title: nil, subtitle: tr("onboardingWelcomeDescription"), art: .welcome, welcome: true) {
                EmptyView()
            }
        case .language:
            Page(title: tr("selectLanguage"), subtitle: tr("onboardingLanguageDescription"), art: .language) {
                VStack(spacing: 8) {
                    ForEach(AppLanguage.allCases, id: \.self) { language in
                        PickerTile(title: languageLabel(language), selected: settings.language == language) { settings.setLanguage(language) }
                    }
                }
            }
        case .notifications:
            Page(title: tr("allowNotifications"), subtitle: tr("onboardingNotificationsDescription"), art: .notifications) {
                NotificationPreview().padding(.top, 16)
            }
        case .location:
            Page(title: tr("location"), subtitle: tr("onboardingLocationDescription"), art: .location) {
                let location = settings.location
                VStack(spacing: 8) {
                    LocationOptionCard(
                        icon: .myLocation,
                        title: tr("allowLocation"),
                        description: tr("allowLocationDescription"),
                        selected: location?.source == "automatic",
                        loading: busy && !draft.manualExpanded
                    ) {
                        guard !busy else { return }
                        locationTouched = true
                        useGps()
                    }
                    ManualLocationCard(draft: draft, selected: location?.source == "manual")
                        .simultaneousGesture(TapGesture().onEnded { locationTouched = true })
                }
            }
        case .theme:
            Page(title: tr("theme"), subtitle: tr("onboardingThemeDescription"), art: .theme) {
                VStack(spacing: 8) {
                    ForEach([ThemeMode.system, .light, .dark], id: \.self) { mode in
                        PickerTile(title: themeLabel(mode), selected: settings.themeMode == mode) { settings.setThemeMode(mode) }
                    }
                }
            }
        }
    }
}

/// Title, subtitle, the step's controls, and the artwork filling what is left
/// above the buttons. Scrolls when the controls need the room.
private struct Page<Content: View>: View {
    let title: String?
    let subtitle: String
    let art: OnboardingArt?
    var welcome = false
    @ViewBuilder let content: () -> Content
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var contentHeight: CGFloat = 0

    var body: some View {
        GeometryReader { outer in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        if welcome {
                            Emblem(width: 190)
                                .frame(maxWidth: .infinity)
                                .padding(.bottom, 28)
                            WelcomeTitle()
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                        } else if let title {
                            Txt(title, 28, p.title, .bold)
                        }
                        Txt(subtitle, 16, p.subtitle, align: welcome ? .center : .leading, leading: language.rtl ? 6 : 16 * 0.3)
                            .frame(maxWidth: .infinity, alignment: welcome ? .center : .leading)
                            .padding(.top, 8)
                            .padding(.bottom, 24)
                        content()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { contentHeight = $0 }
                    if let art {
                        // What the text and the page padding leave; the art's own padding sits inside it.
                        let room = max(160, outer.size.height - contentHeight - 56)
                        OnboardingPicture(art: art)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 12)
                            .padding(.bottom, 12 + actionsHeight)
                            .frame(height: room)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 28)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

/// "Rafeeq - your companion", the name in the accent.
private struct WelcomeTitle: View {
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        let font = urdu ? AppFont.urdu(32) : AppFont.sans(32, .semibold)
        let text = (Text(tr("onboardingAppName")).foregroundColor(p.accent) + Text(" - " + tr("onboardingTagline")).foregroundColor(p.title))
            .font(font)
            .lineSpacing(urdu ? 8 : 2)
        text
    }
}

/// The app icon as a picture: Ramadan's while Ramadan.on, light or dark with the app's theme.
struct AppLogo: View {
    var size: CGFloat
    var corner: CGFloat?
    @Environment(\.palette) private var p

    var body: some View {
        let name = (Ramadan.on ? "RamadanLogo" : "RafeeqLogo") + (p.dark ? "" : "Light")
        Image(name)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: corner ?? size / 2))
    }
}

/// A sample prayer reminder, as it will appear.
private struct NotificationPreview: View {
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AppLogo(size: 44, corner: 11)
            VStack(alignment: .leading, spacing: 0) {
                Txt(tr("onboardingAppName"), 14, p.title, .bold)
                Txt(tr("onboardingNotificationTitle"), 15, p.title, .semibold).padding(.top, 4)
                Txt(tr("onboardingNotificationBody"), 13, p.subtitle, leading: 13 * 0.15).padding(.top, 3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Txt(formatTime(.now(), .twelveHour, rtl: language.rtl), 12, p.subtitle)
        }
        .padding(12)
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(p.accent.opacity(0.25), lineWidth: 1))
    }
}

private struct Actions: View {
    let step: Step
    let loading: Bool
    let back: () -> Void
    let next: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        let first = step == .welcome, last = step == .theme
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                if !first {
                    Txt(tr("back"), 14, p.title, .semibold)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(p.divider, lineWidth: 1))
                        .contentShape(Rectangle())
                        .pressable { if !loading { back() } }
                }
                Group {
                    if loading {
                        Spinner(color: p.background, size: 18)
                    } else {
                        Txt(tr(first ? "getStarted" : last ? "finish" : "next"), 15, p.background, .bold)
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(p.accent, in: RoundedRectangle(cornerRadius: 12))
                .pressable { if !loading { next() } }
            }
            .frame(maxWidth: 680)
            .padding(12)
            .frame(maxWidth: .infinity)
        }
    }
}

/// The status bar's height, for what hangs from the top of the screen.
@MainActor
var statusBarHeight: CGFloat {
    (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.keyWindow?.safeAreaInsets.top ?? 47
}

/**
 * The step's picture (made with Codex, onboarding_<step>.webp), fading and settling in.
 * Falls back to the drawn artwork if the picture is missing.
 */
private struct OnboardingPicture: View {
    let art: OnboardingArt
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = false

    private var image: UIImage? {
        let name = switch art {
        case .welcome: "onboarding_welcome"
        case .language: "onboarding_language"
        case .notifications: "onboarding_notifications"
        case .location: "onboarding_location"
        case .theme: "onboarding_theme"
        }
        return Bundle.main.path(forResource: name, ofType: "webp").flatMap(UIImage.init(contentsOfFile:))
    }

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 320)
            } else {
                OnboardingArtwork(art: art)
            }
        }
        .opacity(shown ? 1 : 0)
        .scaleEffect(shown || still ? 1 : 0.92)
        .onAppear {
            if still { shown = true } else { withAnimation(.easeOut(duration: 0.8).delay(0.25)) { shown = true } }
        }
    }
}
