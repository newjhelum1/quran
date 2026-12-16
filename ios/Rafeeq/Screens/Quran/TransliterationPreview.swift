import RafeeqCore
import SwiftUI

/// Al-Fatiha's first ayah in transliteration, at the chosen size.
struct TransliterationPreview: View {
    @State private var quran: QuranText?
    @State private var cache = TranslationCache.shared

    var body: some View {
        let edition = RafeeqCore.Settings.shared.quranView.transliterationEditionId
        VStack {
            if let ayah = quran?.ayahs.first, cache.texts[TranslationCache.key(1, edition)] != nil {
                AyahTransliteration(ayah: ayah, color: Color.secondary)
            } else {
                ProgressView().frame(maxWidth: .infinity)
            }
        }
        .task { quran = try? await AppData.shared.quran() }
        .loadsTransliteration(of: 1)
    }
}
