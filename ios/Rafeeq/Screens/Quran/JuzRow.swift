import RafeeqCore
import SwiftUI

/// A juz's row: its name and number.
struct JuzRow: View {
    let juz: Int
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        QuranIndexRow(
            number: juz,
            title: urdu ? JuzNames.urdu[juz - 1] : JuzNames.english[juz - 1],
            subtitle: urdu ? JuzNames.urduOrdinal[juz - 1] : "Juz \(juz)",
            scope: .juz
        ) {
            nav.push(.quranReader(surah: nil, ayah: nil, juz: juz))
        }
    }
}
