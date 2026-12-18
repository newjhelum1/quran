import SwiftUI

/// Explore: what the app holds, two to a row, as Customize Home leaves them.
struct ExploreSection: View {
    @Environment(Navigator.self) private var nav
    @Environment(Features.self) private var features
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var count = 2

    var body: some View {
        let items = exploreCatalog(asmaUnNabi: features.asmaUnNabi).filter { HomeLayout.shared.shows($0.id) }
        Section {
            // Two to a row on a phone; on wider screens as many as fit, up to six.
            let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: count)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(items, id: \.id) { item in
                    ExploreTile(label: tr(exploreTitleKey(item.id)), icon: item.icon) { open(item.id) }
                }
            }
            .onGeometryChange(for: Int.self) { geo in
                sizeClass == .regular ? min(6, max(2, Int((geo.size.width + 10) / 210))) : 2
            } action: { count = $0 }
            // The row's own modifiers come last, or the list wraps the tiles in a card of its own.
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        } header: {
            HomeSectionHeader(title: tr("homeExplore"), edit: customize)
        }
    }

    private func customize() { nav.push(.customizeHome) }

    private func open(_ id: String) {
        if let route = exploreRoute(id) { nav.open(route) } else { nav.tab = .quran }
    }
}

/// The page an Explore item opens; nil for the Qur'an, which is a tab.
func exploreRoute(_ id: String) -> Route? {
    switch id {
    case "quran": nil
    case "prayerTimes": .prayerTimes
    case "dailyPrayerLabel": .namaz(tab: 0)
    case "homeCalendar": .hijriCalendar
    case "homeAllahsNames": .asmaList(nabi: false)
    case "homeProphetsNames": .asmaList(nabi: true)
    case "homeAyahPicture": .ayahPicture(surah: nil, ayah: nil, asma: nil, nabi: false)
    default: .sixteenLine
    }
}
