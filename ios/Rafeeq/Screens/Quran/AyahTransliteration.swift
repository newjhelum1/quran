import RafeeqCore
import SwiftUI

/// An ayah's transliteration, when the Qur'an settings show it: the Latin pronunciation at
/// its own size. It only draws; the view holding it loads it (loadsTransliteration), as a
/// view with nothing to draw yet never starts its own task.
struct AyahTransliteration: View {
    let ayah: Ayah
    let color: Color
    @State private var cache = TranslationCache.shared

    var body: some View {
        let view = RafeeqCore.Settings.shared.quranView
        let key = TranslationCache.key(ayah.surahNumber, view.transliterationEditionId)
        if view.showTransliteration, let value = cache.texts[key]?[ayah.number], !value.isEmpty {
            Text(verbatim: value)
                .font(.system(size: view.transliterationFontSize))
                .foregroundStyle(color)
                .lineSpacing(view.transliterationFontSize * 0.3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .leftToRight)
        }
    }
}

/// Loads the transliteration of [surah] while the settings show it.
private struct LoadsTransliteration: ViewModifier {
    let surah: Int

    func body(content: Content) -> some View {
        let view = RafeeqCore.Settings.shared.quranView
        let edition = view.transliterationEditionId
        content.task(id: view.showTransliteration ? TranslationCache.key(surah, edition) : "") {
            if view.showTransliteration { await TranslationCache.shared.load(surah, edition) }
        }
    }
}

extension View {
    func loadsTransliteration(of surah: Int) -> some View { modifier(LoadsTransliteration(surah: surah)) }
}
