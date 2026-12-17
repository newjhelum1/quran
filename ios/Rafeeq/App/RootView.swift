import RafeeqCore
import SwiftUI

/// The app: the theme and language from the settings, the tabs, and the screens pushed over them.
struct RootView: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var nav = Navigator.shared

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let mode = settings.themeMode
        let dark = mode == .system ? scheme == .dark : mode == .dark
        let palette = dark ? Palette.dark : Palette.light
        let language = settings.language

        // A wide window (iPad, Mac) has the sidebar; a narrow one the tabs.
        let wide = sizeClass == .regular && nav.onboarded
        Group {
            if wide {
                SidebarShell(destination: destination, systemBar: systemBar, showPlayer: !ownsPlayer)
            } else {
                stack(palette)
            }
        }
        .onChange(of: wide, initial: true) {
            if wide { nav.sidebar = true } else if nav.sidebar { nav.leaveSidebar() }
        }
        // Built afresh in a new language: the lists and the tab bar are UIKit underneath and
        // keep their old direction (right to left) otherwise.
        .id(language.code)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            // The player floats over pushed screens in glass, and their lists keep its room at
            // the end, as the tabs do; the tabs and the reader place it themselves.
            // Beside the sidebar it sits in the page's own column (SidebarShell).
            MiniPlayerSlot(place: .elsewhere, show: !ownsPlayer && !wide, floating: true)
        }
        // Softly out of focus behind an open sheet.
        .blur(radius: SheetBlur.shared.open > 0 ? SheetBlur.radius : 0, opaque: true)
        .countdownSheetHost()
        .locationSheetHost()
        .overlay { ToastHost() }
        // The ayah of the day's notification: back to Home, which scrolls to the ayah.
        .onChange(of: DailyAyah.shared.requests) {
            guard nav.onboarded else { return }
            nav.go(.tab(.home))
        }
        .environment(nav)
        .environment(\.palette, palette)
        .environment(\.appLanguage, language)
        .environment(\.layoutDirection, language.rtl ? .rightToLeft : .leftToRight)
        .environment(\.locale, Locale(identifier: language.code))
        .preferredColorScheme(mode == .system ? nil : (mode == .dark ? .dark : .light))
        .onChange(of: mode, initial: true) {
            WindowTheme.apply(mode == .system ? .unspecified : (mode == .dark ? .dark : .light))
        }
        .tint(palette.accent)
        .task(priority: .background) { await AppData.shared.warmUp() }
    }

    /// The tabs (or onboarding) with the screens pushed over them: the iPhone's, and a narrow window's.
    private func stack(_ palette: Palette) -> some View {
        @Bindable var nav = nav
        return NavigationStack(path: $nav.path) {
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
                    .toolbar(systemBar(route) ? .visible : .hidden, for: .navigationBar)
                    .background(palette.background.ignoresSafeArea())
            }
        }
    }

    /// Whether the screen on top shows the mini player itself.
    private var ownsPlayer: Bool {
        guard nav.onboarded else { return true }
        // With the sidebar no tab places it: a page it opened does as a pushed one.
        guard let top = nav.path.last ?? (nav.sidebar ? nav.root ?? .prayerTimes : nil) else { return true }
        switch top {
        // The reciters too: from there the player would only lead back into this flow.
        case .quranReader, .ayahFocus, .sixteenLine, .chooseReciter: return true
        default: return false
        }
    }

    /// Settings' own pages, the Qur'an reader and its pages, and the developer screens sit
    /// under the system bar;
    /// every other screen draws its own bar.
    private func systemBar(_ route: Route) -> Bool {
        switch route {
        case .customizeHome, .customizeToday, .notificationSettings, .notificationEditor, .notificationSound,
             .prayerAdvanced, .calculationMethod, .feedback, .licences, .licenceDetail, .version, .insights, .prayerTimes, .asmaList, .asmaDetail, .hijriCalendar, .namaz, .namazGuide, .wudu, .ayahPicture, .pictureSurahPicker, .pictureAyahPicker, .sixteenLine, .sixteenLineIndex,
             .quranReader, .ayahFocus, .quranSettings, .translationPicker, .chooseReciter, .quranSectionPicker, .quranAyahPicker:
            return true
        default:
            #if DEBUG
            switch route {
            case .developer, .developerStorage, .developerValue, .developerNotifications: return true
            default: return false
            }
            #else
            return false
            #endif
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
        case .notificationEditor(let id):
            if let key = NotifKey.of(id) { NotificationEditorScreen(key: key) }
        case .notificationSound(let id):
            if let key = NotifKey.of(id) { NotificationSoundScreen(key: key) }
        case .insights: InsightsScreen()
        case .calculationMethod: CalculationMethodScreen()
        case .notificationSettings: NotificationSettingsScreen()
        case .quranSettings: QuranSettingsScreen()
        case .licences: LicencesScreen()
        case .licenceDetail(let i): LicenceDetailScreen(index: i)
        case .version: VersionScreen()
        #if DEBUG
        case .developer: DeveloperScreen()
        case .developerStorage: StoredDataScreen()
        case .developerValue(let key): StoredValueScreen(key: key)
        case .developerNotifications: PendingNotificationsScreen()
        #endif
        case .chooseReciter: ChooseReciterScreen()
        case .translationPicker(let forPicture): TranslationPickerScreen(forPicture: forPicture)
        case .quranReader(let surah, let ayah, let juz): ReaderScreen(surah: surah, ayah: ayah, juz: juz)
        case .quranSectionPicker(let juz, let audio): QuranSectionPickerScreen(juz: juz, audio: audio)
        case .quranAyahPicker(let audio): QuranAyahPickerScreen(audio: audio)
        case .ayahFocus: AyahFocusScreen()
        case .prayerAdvanced: PrayerAdvancedScreen()
        case .feedback: FeedbackScreen()
        case .customizeHome: CustomizeHomeScreen()
        case .customizeToday: CustomizeTodayScreen()
        }
    }
}
