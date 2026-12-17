import RafeeqCore
import SwiftUI

/// The reader's title in the bar: the surah or juz alone; a tap opens the list to choose
/// another.
struct ReaderTitle: View {
    let quran: QuranText?
    let section: QuranSection
    let choose: () -> Void
    @Environment(\.appLanguage) private var language

    var body: some View {
        let title = Self.title(quran, section, urdu: language.rtl)
        return Button(action: choose) {
            HStack(spacing: 4) {
                Text(title).settingsFont(.headline).lineLimit(1)
                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.secondary)
            }
            .foregroundStyle(Color.primary)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(tr(section.isJuz ? "chooseJuz" : "chooseSurah"))
    }
}

extension ReaderTitle {
    static func title(_ quran: QuranText?, _ section: QuranSection, urdu: Bool) -> String {
        switch section {
        case .surah(let n): "\(localNumber(n)). " + (urdu ? SurahNames.urdu[n] : quran?.surah(n).englishName ?? "")
        case .juz(let n): urdu ? "\(tr("juz")) \(localNumber(n)) • \(JuzNames.urdu[n - 1])" : "Juz \(n)"
        }
    }
}

extension QuranSection {
    var isJuz: Bool { if case .juz = self { true } else { false } }
}
