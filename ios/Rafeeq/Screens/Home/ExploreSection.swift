import SwiftUI

/// Explore: what the app holds, two to a row, as Customize Home leaves them.
struct ExploreSection: View {
    @Environment(Navigator.self) private var nav
    @Environment(Features.self) private var features
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let items = exploreCatalog(asmaUnNabi: features.asmaUnNabi).filter { HomeLayout.shared.shows($0.id) }
        Section {
            // Four to a row on a wide screen.
            let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: sizeClass == .regular ? 4 : 2)
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(items, id: \.id) { item in
                    ExploreTile(label: tr(exploreTitleKey(item.id)), icon: item.icon) { open(item.id) }
                }
            }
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
