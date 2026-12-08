import SwiftUI

/**
 * The four tabs (Rafeeq, Qur'an, Qibla, Settings) in the system tab bar: Liquid Glass,
 * floating over the content, on iOS 26, the standard bar before it. The mini player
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
            tab(.home, nil, nil, "appTitle") { HomeScreen() }
            tab(.quran, .quran, .quranSolid, "quran") { QuranHomeScreen() }
            tab(.qibla, .qibla, .qiblaSolid, "qibla") { QiblaScreen() }
            tab(.settings, .settings, .settingsSolid, "settings") { SettingsScreen() }
        }
        .tint(p.accent)
        .background(p.background)
        .firstLaunchNote(onHome: nav.tab == .home && nav.path.isEmpty)
    }

    private func tab(_ tab: Navigator.Tab, _ icon: Glyph?, _ selectedIcon: Glyph?, _ label: String, @ViewBuilder screen: () -> some View) -> some View {
        let selected = nav.tab == tab
        return screen()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .environment(\.miniPlayerRoom, miniPlayerRoom)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                MiniPlayerSlot(place: .elsewhere, floating: true)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { miniPlayerRoom = $0 }
            }
            .tabItem {
                Label {
                    Text(tr(label))
                } icon: {
                    Image(uiImage: TabIcons.image(selected ? selectedIcon : icon))
                }
            }
            .tag(tab)
    }
}

/// The app's own tab icons (and the calligraphy for Rafeeq) as template images for the system bar.
@MainActor
private enum TabIcons {
    private static var cache: [Glyph?: UIImage] = [:]

    static func image(_ glyph: Glyph?) -> UIImage {
        if let image = cache[glyph] { return image }
        let size: CGFloat = 25
        let view = Group {
            if let glyph {
                Icon(glyph, .black, size)
            } else {
                CalligraphyMark(color: .black).frame(width: size * 1.4, height: size)
            }
        }
        let renderer = ImageRenderer(content: view)
        renderer.scale = 3
        let image = (renderer.uiImage ?? UIImage()).withRenderingMode(.alwaysTemplate)
        cache[glyph] = image
        return image
    }
}
