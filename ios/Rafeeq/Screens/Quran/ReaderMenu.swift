import SwiftUI

/// The reader's menu: where to go (an ayah, a surah, a juz) and how it reads (the view
/// settings, the translation and the reciter). Showing the translation or transliteration
/// and the reset live in the view settings.
struct ReaderMenu: View {
    let section: QuranSection
    let open: (ReaderSheet) -> Void

    var body: some View {
        Menu {
            Section {
                Button(tr("jumpToAyah"), systemImage: "list.number") { open(.ayah) }
                Button(tr("chooseSurah"), systemImage: "book.closed") { open(.surah) }
                Button(tr("chooseJuz"), systemImage: "square.stack") { open(.juz) }
            }
            Section {
                Button(tr("viewSettings"), systemImage: "textformat.size") { open(.settings) }
                Button(tr("translationEdition"), systemImage: "books.vertical") { open(.translation) }
                Button(tr("changeReciter"), systemImage: "person.wave.2") { open(.reciter) }
            }
        } label: {
            Label(tr("moreOptions"), systemImage: "ellipsis")
        }
    }
}
