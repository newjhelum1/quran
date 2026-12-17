import RafeeqCore
import SwiftUI

/// The Settings tab, drawn as a native iOS settings list: an inset grouped list with tinted
/// icons, values on the trailing side, iOS sheets for the choices, and a large title
/// that hands over to an inline bar as it scrolls away. Search finds any setting. The Ramadan
/// countdown shows on Home only.
struct SettingsScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(Features.self) private var features
    @Environment(\.openURL) private var openURL
    @State private var sheet: SettingSheet?
    /// The sheets drawn the iOS way (location and theme, so far).
    @State private var showingLocation = false
    @State private var query = ""
    @State private var inlineTitle = false
    @State private var titleMid: CGFloat = 0
    @State private var topInset: CGFloat = 0
    @State private var searching = false
    private let listTop = "top"

    var body: some View {
        ScrollViewReader { proxy in
        List {
            Section {
                SettingsHeader(query: $query, searching: $searching, topInset: topInset, inlineTitle: $inlineTitle, titleMid: $titleMid)
                    .id(listTop)
            }
            // The first heading close under the search field.
            .listSectionSpacing(4)

            if query.trimmingCharacters(in: .whitespaces).isEmpty {
                generalSection
                prayerSection
                supportSection
                appInfoSection
                MoreFromSazenSection()
            } else {
                SettingsSearchResults(query: query, asmaUnNabi: features.asmaUnNabi, go: searchGo)
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .readableMargins()
        .scrollDismissesKeyboard(.immediately)
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
        .overlay(alignment: .top) {
            // The pinned search goes back up to the field, wherever the list is.
            TabTopBar(title: tr("settings"), collapsed: inlineTitle, titleMid: titleMid, topInset: topInset,
                      back: true, buttons: topButtons, searchPrompt: tr("settingsSearchHint"), query: query) {
                withAnimation { proxy.scrollTo(listTop, anchor: .top) }
                searching = true
            }
        }
        }
        .sheet(item: $sheet, content: SettingSheetView.init)
        .sheet(isPresented: $showingLocation) { NativeLocationSheet() }
    }

    /// The developer tools, in debug builds only.
    private var topButtons: [InlineBarButton] {
        #if DEBUG
        [InlineBarButton(title: "Developer", symbol: "hammer") { nav.push(.developer) }]
        #else
        []
        #endif
    }

    /// What a search result's action can use: sheets open here, links in the browser.
    private var searchGo: SearchGo {
        SearchGo(nav: nav, sheet: { searching = false; sheet = $0 }, open: open)
    }

    private var generalSection: some View {
        let s = RafeeqCore.Settings.shared
        let layout = HomeLayout.shared
        return Section {
            Button { sheet = .language } label: {
                SettingsRowLabel(title: tr("language"), icon: .symbol("globe"), value: languageLabel(s.language))
            }
            Button { showingLocation = true } label: {
                SettingsRowLabel(title: tr("location"), icon: .symbol("location"), value: locationLabel())
            }
            Button { sheet = .theme } label: {
                SettingsRowLabel(title: tr("appTheme"), icon: .symbol("circle.lefthalf.filled"), value: themeLabel(s.themeMode))
            }
            // The Mac has the sidebar only, never the tab bar.
            if !isMac {
                Button { sheet = .tabBar } label: {
                    SettingsRowLabel(title: tr("tabBarStyle"), icon: .symbol("dock.rectangle"), value: tr(layout.tabIconsOnly ? "tabBarIconsOnly" : "tabBarLabels"))
                }
            }
            NavigationLink(value: Route.customizeHome) {
                SettingsRowLabel(title: tr("customizeHome"), icon: .symbol("square.grid.2x2"))
            }
            if Haptics.available {
                SettingsToggleRow(title: tr("haptics"), subtitle: tr("hapticsSubtitle"), icon: .symbol("iphone.radiowaves.left.and.right"),
                                  isOn: { Haptics.on }) { Haptics.set($0) }
            }
        } header: {
            SettingsSectionHeader(title: tr("general"))
        }
    }

    private var prayerSection: some View {
        let s = RafeeqCore.Settings.shared
        return Section {
            Button { sheet = .hijriCorrection } label: {
                SettingsRowLabel(title: tr("hijriCorrection"), icon: .symbol("calendar"), value: tr(s.hijriCorrection.labelKey))
            }
            Button { sheet = .timeFormat } label: {
                SettingsRowLabel(title: tr("timeFormat"), icon: .symbol("clock"), value: tr(s.timeFormat.labelKey))
            }
            NavigationLink(value: Route.notificationSettings) {
                SettingsRowLabel(title: tr("notification"), icon: .symbol("bell.badge"))
            }
            NavigationLink(value: Route.prayerAdvanced) {
                SettingsRowLabel(title: tr("advancedOptions"), icon: .symbol("slider.horizontal.3"))
            }
        } header: {
            SettingsSectionHeader(title: tr("settingsSectionPrayer"))
        }
    }

    private var supportSection: some View {
        Section {
            NavigationLink(value: Route.feedback) {
                SettingsRowLabel(title: tr("feedback"), icon: .symbol("bubble.left.and.bubble.right"))
            }
            // Once Rafeeq is on the App Store: straight to writing a review there.
            if let store = Links.appStore, let url = URL(string: store + "?action=write-review") {
                Link(destination: url) {
                    SettingsRowLabel(title: tr("rateThisApp"), icon: .symbol("star"), external: true)
                }
            }
            if let url = URL(string: Links.download) {
                ShareLink(item: url) {
                    SettingsRowLabel(title: tr("shareThisApp"), icon: .symbol("square.and.arrow.up"))
                }
                .simultaneousGesture(TapGesture().onEnded { Insights.shared.countShare() })
            }
            // Rafeeq's own GitHub is not the Quran app's.
            if !Brand.quran, let url = URL(string: Links.repository) {
                Link(destination: url) {
                    SettingsRowLabel(title: tr("contribute"), icon: .mark("BrandGitHub"), external: true)
                }
            }
        } header: {
            SettingsSectionHeader(title: tr("settingsSectionSupport"))
        }
    }

    private var appInfoSection: some View {
        Section {
            if let url = URL(string: Links.privacy) {
                Link(destination: url) {
                    SettingsRowLabel(title: tr("privacyPolicy"), icon: .symbol("hand.raised"), external: true)
                }
            }
            if let url = URL(string: Links.terms) {
                Link(destination: url) {
                    SettingsRowLabel(title: tr("termsAndConditions"), icon: .symbol("doc.text"), external: true)
                }
            }
            NavigationLink(value: Route.licences) {
                SettingsRowLabel(title: tr("licenses"), icon: .symbol("text.book.closed"))
            }
            // The maker's website: Sazen's for Rafeeq, bVoir's for the Quran app; the mark in the text colour.
            if let url = URL(string: Links.maker) {
                Link(destination: url) {
                    SettingsRowLabel(
                        title: tr("website"),
                        icon: Brand.quran ? .mark("BrandBvoir") : .mark("BrandSazen"),
                        external: true
                    )
                }
            }
            NavigationLink(value: Route.version) {
                SettingsRowLabel(title: tr("version"), icon: .symbol("info.circle"), value: Self.version)
            }
        } header: {
            SettingsSectionHeader(title: tr("settingsSectionAppInfo"))
        }
    }

    private func open(_ url: String) {
        if let url = URL(string: url) { openURL(url) }
    }

    private static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
    }
}
