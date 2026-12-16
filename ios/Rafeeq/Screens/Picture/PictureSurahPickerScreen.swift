import RafeeqCore
import SwiftUI

/// The surah for the picture, as a native list, the chosen one ticked.
struct PictureSurahPickerScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language
    @Environment(\.palette) private var p
    @State private var quran: QuranText?

    var body: some View {
        let urdu = language.rtl
        let current = PicturePick.shared.current.surah
        ScrollViewReader { proxy in
            List(quran?.surahs ?? [], id: \.number) { s in
                Button {
                    PicturePick.shared.surah = s.number
                    nav.pop()
                } label: {
                    HStack {
                        Text(localNumber(s.number))
                            .monospacedDigit()
                            .foregroundStyle(p.accent)
                            .frame(minWidth: 32, alignment: .leading)
                        Text(urdu ? SurahNames.urdu[s.number] : s.englishName)
                            .foregroundStyle(Color.primary)
                        Spacer()
                        if s.number == current {
                            Image(systemName: "checkmark").bold().foregroundStyle(p.accent)
                        }
                    }
                    .settingsFont(.body)
                }
                .id(s.number)
            }
            .listStyle(.insetGrouped)
            .contentMargins(.horizontal, 12, for: .scrollContent)
            .onChange(of: quran == nil) { proxy.scrollTo(current, anchor: .center) }
        }
        .settingsPageTitle(tr("chooseSurah"), large: false)
        .task { quran = try? await AppData.shared.quran() }
    }
}
