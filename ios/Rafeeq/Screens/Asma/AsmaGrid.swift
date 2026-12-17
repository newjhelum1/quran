import RafeeqCore
import SwiftUI

/// A page of names as two (or more, on wide screens) columns of cards; a tap opens a name, to
/// swipe through this page's names from there. Empty, it says why.
struct AsmaGrid: View {
    let list: [AsmaName]
    let searching: Bool
    let favourites: Bool
    @Environment(Navigator.self) private var nav

    var body: some View {
        if list.isEmpty {
            if searching {
                ContentUnavailableView.search
            } else {
                ContentUnavailableView {
                    Label(tr(favourites ? "asmaFavouritesEmpty" : "asmaNoResults"), systemImage: favourites ? "heart" : "magnifyingglass")
                } description: {
                    if favourites { Text(tr("asmaFavouritesHint")) }
                }
            }
        } else {
            let refs = list.map(\.ref)
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12)], spacing: 12) {
                    ForEach(Array(list.enumerated()), id: \.element.ref) { index, name in
                        AsmaCard(item: name) { nav.push(.asmaDetail(refs: refs, index: index)) }
                    }
                }
                .padding(12)
                .frame(maxWidth: ReadableWidth.board)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.immediately)
        }
    }
}
