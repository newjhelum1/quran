import RafeeqCore
import SwiftUI

/// The app: the theme and language from the settings, the tabs, and the screens pushed over them.
struct RootView: View {
    @Environment(\.colorScheme) private var scheme
    @State private var nav = Navigator.shared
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
        .overlay { ToastHost() }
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
        case .ayahPicture: ComingSoon(title: tr("homeAyahPicture"))
        case .sixteenLine: ComingSoon(title: tr("sixteenLineQuran"))
        case .location: LocationScreen()
        case .countryPicker: CountryPickerScreen()
        case .cityPicker: CityPickerScreen()
        case .notificationEditor: ComingSoon(title: tr("notification"))
        case .search: AppSearchScreen().searchZoomDestination()
        case .calculationMethod: CalculationMethodScreen()
        case .notificationSettings: ComingSoon(title: tr("notification"))
        case .quranSettings: ComingSoon(title: tr("quranViewSettings"))
        case .licences: LicencesScreen()
        case .licenceDetail(let i): LicenceDetailScreen(index: i)
        case .version: VersionScreen()
        case .developer: ComingSoon(title: "Developer")
        case .chooseReciter: ComingSoon(title: tr("chooseReciter"))
        case .translationPicker: ComingSoon(title: tr("selectTranslation"))
        case .quranReader: ComingSoon(title: tr("quran"))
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
