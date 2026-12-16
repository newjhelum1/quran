import SwiftUI

/// Explore: what the app holds, two to a row, as Customize Home leaves them.
struct ExploreSection: View {
    @Environment(Navigator.self) private var nav
    @Environment(Features.self) private var features

    var body: some View {
        let items = exploreCatalog(asmaUnNabi: features.asmaUnNabi).filter { HomeLayout.shared.shows($0.id) }
        Section {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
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
        switch id {
        case "quran": nav.tab = .quran
        case "prayerTimes": nav.push(.prayerTimes)
        case "dailyPrayerLabel": nav.push(.namaz(tab: 0))
        case "homeCalendar": nav.push(.hijriCalendar)
        case "homeAllahsNames": nav.push(.asmaList(nabi: false))
        case "homeProphetsNames": nav.push(.asmaList(nabi: true))
        case "homeAyahPicture": nav.push(.ayahPicture(surah: nil, ayah: nil, asma: nil, nabi: false))
        default: nav.push(.sixteenLine)
        }
    }
}
