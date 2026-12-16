import RafeeqCore
import SwiftUI

/// Search on Home, in place of Home's cards: a section for each kind of thing found; a
/// spinner while the first search loads the Quran; the system's empty view when nothing matches.
struct HomeSearchResults: View {
    let query: String
    let search: HomeSearch
    let go: SearchGo

    var body: some View {
        if search.resultsFor == nil {
            Section {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
            }
            .listRowBackground(Color.clear)
        } else if search.sections.isEmpty {
            Section {
                ContentUnavailableView.search(text: query)
            }
            .listRowBackground(Color.clear)
        } else {
            // By identity, not position: a newer search can have fewer sections or rows than the
            // one on screen, and indexes into it crashed the app as the results changed.
            ForEach(search.sections) { section in
                Section {
                    ForEach(section.hits, id: \.key) { hit in
                        HomeHitRow(hit: hit, query: search.resultsFor ?? query, quran: search.quran, texts: search.texts, go: go)
                    }
                } header: {
                    HStack {
                        SettingsSectionHeader(title: section.title.get)
                        Spacer()
                        Text(localNumber(section.total)).monospacedDigit()
                    }
                }
            }
        }
    }
}
