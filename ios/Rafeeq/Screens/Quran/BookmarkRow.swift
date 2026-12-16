import RafeeqCore
import SwiftUI

/// A bookmarked ayah, as the surah and juz rows are: its reference in the app's colour, the
/// surah's name and the ayah's number. It opens in place, the system's own way: the ayah in
/// full, as the reader shows it, and its actions.
struct BookmarkRow: View {
    let surah: Surah
    let ayah: Ayah
    @State private var expanded = false
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        DisclosureGroup(isExpanded: $expanded) {
            BookmarkDetail(ayah: ayah)
        } label: {
            Button {
                withAnimation(.snappy(duration: 0.25)) { expanded.toggle() }
            } label: {
                HStack(spacing: 14) {
                    Text("\(localNumber(surah.number)):\(localNumber(ayah.numberInSurah))")
                        .font(.system(.subheadline, design: .rounded, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(p.accent)
                        .frame(minWidth: 26, alignment: .leading)
                        .environment(\.layoutDirection, .leftToRight)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(urdu ? SurahNames.urdu[surah.number] : surah.englishName)
                            .settingsFont(.body).foregroundStyle(Color.primary).lineLimit(1)
                        Text(tr("ayahNumber", localNumber(ayah.numberInSurah)))
                            .settingsFont(.subheadline).foregroundStyle(Color.secondary).lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }
}
