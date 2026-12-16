import SwiftUI

/// What the Settings search found, as a section of rows: each with where it lives under its
/// name. Nothing found shows the system's empty view.
struct SettingsSearchResults: View {
    let query: String
    let asmaUnNabi: Bool
    let go: SearchGo

    var body: some View {
        let hits = settingsHits(query, asmaUnNabi: asmaUnNabi)
        if hits.isEmpty {
            ContentUnavailableView(tr("noResultsFound"), systemImage: "magnifyingglass")
                .listRowBackground(Color.clear)
        } else {
            Section {
                ForEach(hits) { hit in
                    Button { hit.open(go) } label: {
                        Label {
                            VStack(alignment: .leading) {
                                Text(hit.title)
                                    .settingsFont(.body)
                                    .foregroundStyle(Color.primary)
                                Text(hit.place)
                                    .settingsFont(.subheadline)
                                    .foregroundStyle(Color.secondary)
                            }
                        } icon: {
                            SettingsIcon(kind: .glyph(hit.icon))
                        }
                    }
                }
            }
        }
    }
}
