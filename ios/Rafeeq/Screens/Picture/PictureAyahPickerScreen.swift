import RafeeqCore
import SwiftUI

/// The ayah of the chosen surah for the picture, as a native list, the chosen one ticked.
struct PictureAyahPickerScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @State private var quran: QuranText?

    var body: some View {
        let current = PicturePick.shared.current
        ScrollViewReader { proxy in
            List(quran?.surah(current.surah).ayahs ?? [], id: \.number) { a in
                Button {
                    PicturePick.shared.ayah = a.numberInSurah
                    nav.pop()
                } label: {
                    HStack {
                        Text(tr("ayahNumber", localNumber(a.numberInSurah)))
                            .foregroundStyle(Color.primary)
                        Spacer()
                        if a.numberInSurah == current.ayah {
                            Image(systemName: "checkmark").bold().foregroundStyle(p.accent)
                        }
                    }
                    .settingsFont(.body)
                }
                .id(a.numberInSurah)
            }
            .listStyle(.insetGrouped)
            .contentMargins(.horizontal, 12, for: .scrollContent)
            .onChange(of: quran == nil) { proxy.scrollTo(current.ayah, anchor: .center) }
        }
        .settingsPageTitle(tr("jumpToAyah"), large: false)
        .task { quran = try? await AppData.shared.quran() }
    }
}
