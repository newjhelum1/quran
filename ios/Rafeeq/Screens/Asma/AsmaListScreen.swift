import RafeeqCore
import SwiftUI

/// Allah's 99 names or the Prophet's ﷺ, under the system bar with its search field: all the
/// names, or the ones kept, chosen with a tap at the top, as a grid of cards.
struct AsmaListScreen: View {
    let nabi: Bool
    @State private var store = AsmaStore.shared
    @State private var tab = AsmaTab.all
    @State private var query = ""

    var body: some View {
        let prefix = nabi ? "n" : "a"
        let favourites = RafeeqCore.Settings.shared.asmaFavourites.filter { $0.hasPrefix(prefix) }
        VStack(spacing: 0) {
            Picker(asmaTitle(nabi: nabi), selection: $tab) {
                Text(tr("asmaAll")).tag(AsmaTab.all)
                Text(favourites.isEmpty ? tr("asmaTabFavourites") : "\(tr("asmaTabFavourites")) (\(localNumber(favourites.count)))")
                    .tag(AsmaTab.favourites)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: ReadableWidth.board + 24)
            if let all = nabi ? store.nabi : store.allah {
                SegmentPager(selection: $tab) { shown in
                    let names = shown == .all ? all : favourites.compactMap(store.find)
                    AsmaGrid(list: AsmaSearch.search(names, query), searching: !query.trimmingCharacters(in: .whitespaces).isEmpty, favourites: shown == .favourites)
                }
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: tr("asmaSearchHint"))
        .settingsPageTitle(asmaTitle(nabi: nabi))
        .task { await store.load() }
    }
}
