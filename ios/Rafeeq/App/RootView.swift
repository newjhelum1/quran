import RafeeqCore
import SwiftUI

/// The app: the theme and language from the settings, the tabs, and the screens pushed over them.
struct RootView: View {
    @Environment(\.colorScheme) private var scheme
    @State private var nav = Navigator.shared
    @State private var splashing = true
    @Namespace private var zoom

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let mode = settings.themeMode
        let dark = mode == .system ? scheme == .dark : mode == .dark
        let palette = dark ? Palette.dark : Palette.light
        let language = settings.language

        NavigationStack(path: $nav.path) {
            Group {
                if nav.onboarded {
                    AppShell().transition(.opacity)
                } else {
                    OnboardingScreen {
                        withAnimation(Motion.easeOut(Motion.page)) { nav.onboarded = true }
                    }
                    .transition(.opacity)
                }
            }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Route.self) { route in
                    destination(route)
                        .toolbar(.hidden, for: .navigationBar)
                        .background(palette.background.ignoresSafeArea())
                }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // The player floats over pushed screens in glass, and their lists keep its room at
            // the end, as the tabs do; the tabs and the reader place it themselves.
            MiniPlayerSlot(place: .elsewhere, show: !ownsPlayer, floating: true)
        }
        // Softly out of focus behind an open sheet.
        .blur(radius: SheetBlur.shared.open > 0 ? SheetBlur.radius : 0, opaque: true)
        .countdownSheetHost()
        .overlay { ToastHost() }
        .overlay {
            if splashing { Splash { splashing = false } }
        }
        .environment(nav)
        .environment(\.zoomSpace, zoom)
        .environment(\.palette, palette)
        .environment(\.appLanguage, language)
        .environment(\.layoutDirection, language.rtl ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: language.code))
        .preferredColorScheme(mode == .system ? nil : (mode == .dark ? .dark : .light))
        .tint(palette.accent)
        .task(priority: .background) { await AppData.shared.warmUp() }
    }

    /// Whether the screen on top shows the mini player itself.
    private var ownsPlayer: Bool {
        guard nav.onboarded, let top = nav.path.last else { return true }
        switch top {
        // The reciters too: from there the player would only lead back into this flow.
        case .quranReader, .ayahFocus, .sixteenLine, .chooseReciter: return true
        default: return false
        }
    }

    @ViewBuilder
    private func destination(_ route: Route) -> some View {
        switch route {
        case .prayerTimes: PrayerTimesScreen()
        case .hijriCalendar: HijriCalendarScreen()
        case .asmaList(let nabi): AsmaListScreen(nabi: nabi)
        case .asmaDetail(let refs, let index): AsmaDetailScreen(refs: refs, start: index)
        case .namaz(let tab): NamazScreen(tab: tab)
        case .namazGuide: NamazGuideScreen()
        case .wudu: WuduScreen()
        case .ayahPicture(let surah, let ayah, let asma, let nabi): AyahPictureScreen(surah: surah, ayah: ayah, asma: asma, nabi: nabi)
        case .pictureSurahPicker: PictureSurahPickerScreen()
        case .pictureAyahPicker: PictureAyahPickerScreen()
        case .sixteenLine: SixteenLineScreen()
        case .sixteenLineIndex(let page): SixteenLineIndexScreen(currentPage: page)
        case .location: LocationScreen()
        case .countryPicker: CountryPickerScreen()
        case .cityPicker: CityPickerScreen()
        case .notificationEditor(let id):
            if let key = NotifKey.of(id) { NotificationEditorScreen(key: key) }
        case .notificationSound(let id):
            if let key = NotifKey.of(id) { NotificationSoundScreen(key: key) }
        case .notificationTiming: NotificationTimingScreen()
        case .search: AppSearchScreen().searchZoomDestination()
        case .calculationMethod: CalculationMethodScreen()
        case .notificationSettings: NotificationSettingsScreen()
        case .quranSettings: QuranSettingsScreen()
        case .licences: LicencesScreen()
        case .licenceDetail(let i): LicenceDetailScreen(index: i)
        case .version: VersionScreen()
        case .developer: ComingSoon(title: "Developer")
        case .chooseReciter: ChooseReciterScreen()
        case .translationPicker(let forPicture): TranslationPickerScreen(forPicture: forPicture)
        case .quranReader(let surah, let ayah, let juz): ReaderScreen(surah: surah, ayah: ayah, juz: juz)
        case .quranSectionPicker(let juz, let audio): QuranSectionPickerScreen(juz: juz, audio: audio)
        case .quranAyahPicker(let audio): QuranAyahPickerScreen(audio: audio)
        case .ayahFocus: AyahFocusScreen()
        case .prayerAdvanced: PrayerAdvancedScreen()
        case .feedback: FeedbackScreen()
        case .customizeHome: CustomizeHomeScreen()
        }
    }
}

/// A screen still to be ported from the Android app.
struct ComingSoon: View {
    let title: String
    var tab = false
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 0) {
            AppBar(title, onBack: tab ? { nav.tab = .home } : { nav.pop() })
            Spacer()
            Txt("Coming soon on iPhone", 15, p.subtitle, family: .sans)
            Spacer()
        }
        .background(p.background)
    }
}
