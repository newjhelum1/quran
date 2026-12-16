import RafeeqCore
import SwiftUI

/// The ayah reciters, each with a photo and the name in the app's language and in Arabic,
/// the chosen one ticked, found by either name; choosing one carries on from the same ayah.
struct ChooseReciterScreen: View {
    @Environment(\.appLanguage) private var language
    @Environment(\.palette) private var p
    @State private var audio = QuranAudio.shared
    @State private var query = ""

    var body: some View {
        let wanted = query.trimmingCharacters(in: .whitespaces).lowercased()
        let shown = Reciter.allCases.filter {
            wanted.isEmpty || $0.englishName.lowercased().contains(wanted) || $0.nativeName.contains(wanted)
        }
        List {
            if shown.isEmpty {
                ContentUnavailableView.search(text: query).listRowBackground(Color.clear)
            }
            Section {
                ForEach(shown, id: \.self) { reciter in
                    let selected = reciter == audio.selectedReciter
                    Button {
                        Task { await audio.chooseReciter(reciter) }
                    } label: {
                        HStack(spacing: 14) {
                            ReciterPhoto(reciter: reciter, size: 44)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(language.rtl ? reciter.nativeName : reciter.englishName)
                                    .settingsFont(.body).foregroundStyle(Color.primary).lineLimit(1)
                                if !language.rtl {
                                    Text(reciter.nativeName)
                                        .font(AppFont.urdu(13)).foregroundStyle(Color.secondary).lineLimit(1)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            if selected {
                                Image(systemName: "checkmark").bold().foregroundStyle(p.accent)
                            }
                        }
                    }
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: tr("search"))
        .settingsPageTitle(tr("chooseReciter"), large: false)
    }
}
