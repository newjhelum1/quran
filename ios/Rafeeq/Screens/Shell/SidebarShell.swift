import SwiftUI

/// A page the sidebar opens besides the tabs: Explore's pages and Insights.
struct SidebarPage: Identifiable {
    let id: String
    let route: Route
    let icon: TabIcon

    /// All of them, Asma'un Nabi only while it is switched on.
    @MainActor static var all: [SidebarPage] {
        var pages = exploreCatalog(asmaUnNabi: Features.shared.asmaUnNabi).compactMap { item -> SidebarPage? in
            guard let route = exploreRoute(item.id) else { return nil }
            let icon: TabIcon = switch item.icon {
            case .symbol(let name): .symbol(name)
            case .glyph(let glyph): .glyph(glyph)
            case .mark: .symbol("square")
            }
            return SidebarPage(id: item.id, route: route, icon: icon)
        }
        pages.append(SidebarPage(id: "insights", route: .insights, icon: .symbol("chart.bar.xaxis")))
        return pages
    }

    @MainActor var title: String { tr(exploreTitleKey(id)) }
}

/**
 * The app on a wide screen (iPad, Mac): a sidebar with the tabs, every page of Explore and
 * Settings, so all of the app is one click away; the chosen one fills the rest, with the
 * screens pushed over it. On a narrow window the tab bar (AppShell) takes over.
 */
struct SidebarShell<Destination: View>: View {
    @Environment(Navigator.self) private var nav
    @Environment(Features.self) private var features
    @Environment(\.palette) private var p
    @State private var columns = NavigationSplitViewVisibility.all

    let destination: (Route) -> Destination
    /// Whether a page sits under the system bar (RootView.systemBar).
    let systemBar: (Route) -> Bool
    /// Whether the mini player shows under the page (the reader places its own).
    let showPlayer: Bool

    var body: some View {
        @Bindable var nav = nav
        NavigationSplitView(columnVisibility: $columns) {
            List(selection: selection) {
                Section {
                    row(.tab(.home), tr(Navigator.Tab.home.labelKey), Navigator.Tab.home.icon)
                    row(.tab(.quran), tr(Navigator.Tab.quran.labelKey), Navigator.Tab.quran.icon)
                    row(.tab(.qibla), tr(Navigator.Tab.qibla.labelKey), Navigator.Tab.qibla.icon)
                }
                Section {
                    ForEach(SidebarPage.all) { page in
                        row(.page(page.route), page.title, page.icon)
                    }
                } header: {
                    Text(tr("homeExplore"))
                }
                Section {
                    row(.tab(.settings), tr(Navigator.Tab.settings.labelKey), Navigator.Tab.settings.icon)
                }
            }
            .listStyle(.sidebar)
            .navigationTitle(Brand.quran ? "Quran" : "Rafeeq")
            .navigationSplitViewColumnWidth(min: 210, ideal: 240, max: 320)
            .tint(p.accent)
        } detail: {
            NavigationStack(path: $nav.path) {
                start
                    .navigationDestination(for: Route.self) { route in
                        destination(route)
                            .toolbar(systemBar(route) ? .visible : .hidden, for: .navigationBar)
                            .background(p.background.ignoresSafeArea())
                    }
            }
            // A new start: the screens pushed over the last one go with it.
            .id(nav.place)
            // The player under the page, a player's width in its middle, not the window's.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                MiniPlayerSlot(place: .elsewhere, show: showPlayer, floating: true, maxWidth: 620)
            }
        }
        .navigationSplitViewStyle(.balanced)
        .tint(p.accent)
        .haptic(.selection, trigger: nav.place)
        // The note shown once on first reaching Home, as with the tabs.
        .firstLaunchNote(onHome: nav.place == .tab(.home) && nav.path.isEmpty)
    }

    /// The tab or page the sidebar has open.
    @ViewBuilder
    private var start: some View {
        switch nav.place {
        case .tab(let tab):
            Group {
                switch tab {
                case .home: HomeScreen()
                case .quran: QuranHomeScreen()
                case .qibla: QiblaScreen()
                case .settings: SettingsScreen()
                }
            }
            // The Mac's window title: the open page's, not one left from a screen before.
            .macTitle(tr(tab.labelKey))
            .toolbar(.hidden, for: .navigationBar)
            .background(p.background.ignoresSafeArea())
        case .page(let route):
            destination(route)
                .toolbar(systemBar(route) ? .visible : .hidden, for: .navigationBar)
                .background(p.background.ignoresSafeArea())
        }
    }

    private var selection: Binding<Navigator.Place?> {
        Binding(get: { nav.place }, set: { if let place = $0 { nav.go(place) } })
    }

    private func row(_ place: Navigator.Place, _ title: String, _ icon: TabIcon) -> some View {
        Label {
            Text(title)
        } icon: {
            TabIcons.image(icon, large: false)
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 18, height: 18)
        }
        .tag(place)
    }
}

