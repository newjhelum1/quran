import SwiftUI

/**
 * The four tabs (Home, Qur'an, Qibla, Settings) in the system tab bar, with their names or
 * icons only (Settings › Bottom bar): Liquid Glass, floating over the content, on iOS 26, with
 * its tap and its press-and-drag from tab to tab; the standard bar before it. The mini player
 * rides just above the bar.
 */
struct AppShell: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    /// The mini player's height over the tabs while it shows, for the Qur'an tab's pages.
    @State private var miniPlayerRoom: CGFloat = 0

    var body: some View {
        @Bindable var nav = nav
        TabView(selection: $nav.tab) {
            tab(.home) { HomeScreen() }
            tab(.quran) { QuranHomeScreen() }
            tab(.qibla) { QiblaScreen() }
            tab(.settings) { SettingsScreen() }
        }
        // Built afresh when the bar's style changes: the system bar keeps a tab's old name otherwise.
        .id(HomeLayout.shared.tabIconsOnly)
        .tint(p.accent)
        .background(p.background)
        // A tick as the tab changes, from the bar or from inside the app.
        .haptic(.selection, trigger: nav.tab)
        .firstLaunchNote(onHome: nav.tab == .home && nav.path.isEmpty)
    }

    private func tab(_ tab: Navigator.Tab, @ViewBuilder screen: () -> some View) -> some View {
        let selected = nav.tab == tab
        return screen()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .environment(\.miniPlayerRoom, miniPlayerRoom)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                MiniPlayerSlot(place: .elsewhere, floating: true)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { miniPlayerRoom = $0 }
            }
            .tabItem {
                let iconsOnly = HomeLayout.shared.tabIconsOnly
                let image = TabIcons.image(selected ? tab.selectedIcon : tab.icon, large: iconsOnly)
                // The bar fills every symbol by itself; here only the chosen tab's is filled.
                if iconsOnly {
                    // The icon alone; its name is still read out.
                    image
                        .environment(\.symbolVariants, .none)
                        .accessibilityLabel(tr(tab.labelKey))
                } else {
                    Label { Text(tr(tab.labelKey)) } icon: { image }
                        .environment(\.symbolVariants, .none)
                }
            }
            .tag(tab)
    }
}
