import RafeeqCore
import SwiftUI

/// The ayah of the day, as a list row: where it is in the Quran, its meaning in the app's
/// language (no Arabic), and Read, which opens the reader at it.
struct DailyAyahCard: View {
    let date: LocalDate
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var text: String?
    @State private var surah: String?

    var body: some View {
        let pick = DailyAyah.of(date)
        let rtl = language.rtl
        Button(action: read) {
            VStack(alignment: .leading, spacing: 12) {
                Label {
                    Text(surah.map { "\(DailyAyah.reference(pick, language)) · \($0)" } ?? DailyAyah.reference(pick, language))
                        .bold()
                } icon: {
                    Image(systemName: "book.closed.fill")
                }
                .settingsFont(.subheadline)
                .foregroundStyle(p.accent)
                .lineLimit(1)
                Text(text ?? " ")
                    .settingsFont(rtl ? .title3 : .body)
                    .foregroundStyle(Color.primary)
                    .lineSpacing(rtl ? 8 : 4)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .topLeading)
                    .opacity(text == nil ? 0 : 1)
                    .animation(.smooth, value: text)
                Divider()
                LabeledContent {
                    Image(systemName: "chevron.forward")
                        .font(.footnote)
                        .bold()
                } label: {
                    Text(tr("dailyAyahRead")).bold()
                }
                .settingsFont(.subheadline)
                .foregroundStyle(p.accent)
            }
            .padding(.vertical, 8)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .task(id: "\(pick.index)|\(language.rawValue)") { await load(pick) }
    }

    private func read() {
        let pick = DailyAyah.of(date)
        nav.push(.quranReader(surah: pick.surah, ayah: pick.ayah, juz: nil))
    }

    private func load(_ pick: DailyAyah.Pick) async {
        text = await DailyAyah.text(pick, language)
        if language == .urdu {
            surah = SurahNames.urdu[pick.surah]
        } else {
            surah = (try? await AppData.shared.quran())?.surah(pick.surah).englishName
        }
    }
}
