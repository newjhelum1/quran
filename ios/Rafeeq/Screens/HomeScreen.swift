import RafeeqCore
import SwiftUI

/// The Rafeeq tab, drawn as the Settings tab is: a large title that hands over to an inline
/// bar as it scrolls away, the system search field (it searches the whole app right here),
/// and an inset grouped list: the Ramadan or Eid countdown while one is near, the day's
/// prayers, Explore, Today, the ayah of the day and sharing. Customize Home turns each part
/// on or off.
struct HomeScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(Features.self) private var features
    @Environment(\.openURL) private var openURL

    @State private var clock = HomeClock()
    /// The Hijri correction's sheet (from the prayer card's menu) or a search result's.
    @State private var sheet: SettingSheet?
    @State private var cache = HomeCache()
    /// The ayah card, lit for a moment when the notification led here.
    @State private var glow = 0.0
    @State private var handled = 0
    @State private var query = ""
    @State private var searching = false
    @State private var search = HomeSearch()
    @State private var inlineTitle = false
    @State private var titleMid: CGFloat = 0
    @State private var topInset: CGFloat = 0
    private let listTop = "top"

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let layout = HomeLayout.shared
        let now = clock.now
        let date = now.date
        let day = cache.day(settings.location, date, settings)
        // Hidden altogether from Customize Home (or the countdown's own question).
        let countdown = layout.countdown
            ? Countdown.at(now, cache.occasions(settings.location, date, settings, features.homeCountdown))
            : nil

        ScrollViewReader { proxy in
            List {
                HomeHeader(query: $query, searching: $searching, topInset: topInset, inlineTitle: $inlineTitle, titleMid: $titleMid)
                    .id(listTop)
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    if let countdown {
                        HomeCountdownSection(state: countdown, second: now.second)
                    }
                    if layout.prayerCard, let day {
                        HomePrayerSection(day: day, now: now, rolls: clock.ticked, correctHijri: correctHijri)
                    }
                    ExploreSection()
                    if layout.today, let day {
                        TodaySection(day: day, now: now)
                    }
                    if layout.dailyAyah {
                        DailyAyahSection(date: date, glow: glow).id(dailyAyahID)
                    }
                    if layout.share {
                        ShareSection()
                    }
                } else {
                    HomeSearchResults(query: query, search: search, go: searchGo)
                }
            }
            .listStyle(.insetGrouped)
            .listSectionSpacing(.compact)
            .readableMargins(ReadableWidth.board)
            .scrollDismissesKeyboard(.immediately)
            .task(id: query) { await search.find(query, asmaUnNabi: features.asmaUnNabi) }
            .animation(.smooth(duration: 0.4), value: countdown == nil)
            .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
            .overlay(alignment: .top) {
                // Insights always at hand; the pinned search goes back up to the field, wherever the list is.
                TabTopBar(title: tr("appTitle"), collapsed: inlineTitle, titleMid: titleMid, topInset: topInset,
                          buttons: [InlineBarButton(title: tr("insights"), symbol: "chart.bar.xaxis", action: openInsights)],
                          width: ReadableWidth.board,
                          searchPrompt: tr("search"), query: query) {
                    withAnimation { proxy.scrollTo(listTop, anchor: .top) }
                    searching = true
                }
            }
            // The ayah of the day's notification (or search) asks for it.
            .task(id: DailyAyah.shared.requests) { await showDailyAyah(proxy) }
        }
        .sheet(item: $sheet) { SettingSheetView(sheet: $0) }
        // A soft tap as the ayah of the day lights up, after the notification led here.
        .haptic(.impact(flexibility: .soft, intensity: 0.6), trigger: glow) { old, new in old == 0 && new == 1 }
        // Once: keep the countdown on Home, or hide it (Customize Home brings it back).
        .countdownTip(showing: countdown != nil && nav.tab == .home && nav.path.isEmpty)
        .task { await clock.run() }
        // ⌘F, from the menu or an iPad's keyboard.
        .onChange(of: nav.searchRequests) { searching = true }
    }

    private let dailyAyahID = "dailyAyah"

    private func correctHijri() { sheet = .hijriCorrection }

    private func openInsights() { nav.open(.insights) }

    /// What a search result's action can use: sheets open here, links in the browser.
    private var searchGo: SearchGo {
        SearchGo(nav: nav, sheet: { searching = false; sheet = $0 }, open: open)
    }

    private func open(_ link: String) {
        if let url = URL(string: link) { openURL(url) }
    }

    /// Once the splash is gone, the list glides down to the ayah of the day and it glows for a moment.
    private func showDailyAyah(_ proxy: ScrollViewProxy) async {
        let requests = DailyAyah.shared.requests
        guard requests != handled, HomeLayout.shared.dailyAyah else { return }
        handled = requests
        query = ""
        try? await Task.sleep(for: .milliseconds(350))
        withAnimation(.smooth(duration: 0.8)) {
            proxy.scrollTo(dailyAyahID, anchor: UnitPoint(x: 0.5, y: 0.15))
        } completion: {
            withAnimation(.easeOut(duration: 0.25)) {
                glow = 1
            } completion: {
                withAnimation(.easeOut(duration: 0.9).delay(0.7)) { glow = 0 }
            }
        }
    }
}
