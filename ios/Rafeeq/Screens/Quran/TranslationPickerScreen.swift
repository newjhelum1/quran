import RafeeqCore
import SwiftUI

/// Translations grouped by language, English and Urdu first, the one in use ticked; search
/// finds one by name, language or code. With [forPicture] the choice goes to the ayah picture
/// rather than the reader.
struct TranslationPickerScreen: View {
    let forPicture: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.appLanguage) private var language
    @State private var list = EditionList.shared
    @State private var query = ""

    var body: some View {
        let urdu = language.rtl
        let settings = RafeeqCore.Settings.shared
        let selectedId = forPicture ? PicturePick.shared.current.edition : settings.quranView.translationEditionId
        List {
            if let editions = list.editions {
                let q = query.lowercased()
                let matching = editions.filter {
                    q.isEmpty || $0.name.lowercased().contains(q) || $0.englishName.lowercased().contains(q)
                        || $0.identifier.lowercased().contains(q) || languageName($0.language).lowercased().contains(q)
                }
                let groups = Dictionary(grouping: matching) { $0.language.lowercased() }
                let order = ["en": 0, "ur": 1]
                let languages = groups.keys.sorted { (order[$0] ?? 2, languageName($0)) < (order[$1] ?? 2, languageName($1)) }
                if languages.isEmpty {
                    ContentUnavailableView.search(text: query).listRowBackground(Color.clear)
                }
                ForEach(languages, id: \.self) { code in
                    Section {
                        ForEach(groups[code] ?? [], id: \.identifier) { edition in
                            SettingsChoiceRow(title: urdu ? edition.name : edition.englishName, selected: selectedId == edition.identifier) {
                                if forPicture {
                                    PicturePick.shared.edition = edition.identifier
                                } else {
                                    var view = settings.quranView
                                    view.translationEditionId = edition.identifier
                                    settings.setQuranView(view)
                                }
                                dismiss()
                            }
                        }
                    } header: {
                        Text("\(languageName(code))  \(localNumber(groups[code]?.count ?? 0))")
                    }
                }
            } else if list.failed {
                ContentUnavailableView {
                    Label(tr("listLoadFailed"), systemImage: "wifi.exclamationmark")
                } actions: {
                    Button(tr("retry")) { Task { await list.load() } }
                }
                .listRowBackground(Color.clear)
            } else {
                ProgressView().frame(maxWidth: .infinity).listRowBackground(Color.clear)
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: tr("searchTranslations"))
        .settingsPageTitle(tr("selectTranslation"), large: false)
        .task { await list.load() }
    }
}
