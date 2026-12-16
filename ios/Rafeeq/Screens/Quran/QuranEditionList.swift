import RafeeqCore
import SwiftUI

/// Translations from alquran.cloud, loaded once per run.
@MainActor @Observable
final class EditionList {
    static let shared = EditionList()
    private(set) var editions: [Edition]?
    private(set) var failed = false

    func load() async {
        guard editions == nil else { return }
        failed = false
        do { editions = try await AppData.shared.editions.list() } catch { failed = true }
    }

    func find(_ id: String) -> Edition? { editions?.first { $0.identifier == id } }
}

/// Al-Fatiha's first ayah at the chosen size, in Arabic or the chosen translation.
struct AyahPreview: View {
    let arabic: Bool
    @Environment(\.palette) private var p
    @State private var quran: QuranText?
    @State private var cache = TranslationCache.shared

    var body: some View {
        let view = RafeeqCore.Settings.shared.quranView
        let edition = view.translationEditionId
        Group {
            if let ayah = quran?.ayahs.first {
                if arabic {
                    QuranArabic(ayah: ayah, size: view.arabicFontSize, color: Color.primary, lines: 2)
                } else if let text = cache.texts[TranslationCache.key(1, edition)]?[1] {
                    TranslationText(text: text, edition: edition, size: view.translationFontSize, color: Color.secondary).lineLimit(3)
                } else {
                    ProgressView()
                }
            } else {
                ProgressView().frame(maxWidth: .infinity).frame(height: 86)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: edition) {
            quran = try? await AppData.shared.quran()
            if !arabic { await cache.load(1, edition) }
        }
    }
}


private let languageNames: [String: String] = [
    "en": "English", "ar": "Arabic", "ur": "Urdu", "id": "Indonesian", "tr": "Turkish", "fr": "French",
    "de": "German", "es": "Spanish", "it": "Italian", "pt": "Portuguese", "ru": "Russian", "zh": "Chinese",
    "ja": "Japanese", "ko": "Korean", "hi": "Hindi", "bn": "Bengali", "ms": "Malay", "fa": "Persian",
    "uz": "Uzbek", "sq": "Albanian", "az": "Azerbaijani", "bs": "Bosnian", "dv": "Divehi", "ha": "Hausa",
    "kk": "Kazakh", "ku": "Kurdish", "ml": "Malayalam", "nl": "Dutch", "pl": "Polish", "ro": "Romanian",
    "sd": "Sindhi", "so": "Somali", "sw": "Swahili", "ta": "Tamil", "tg": "Tajik", "th": "Thai",
    "tt": "Tatar", "ug": "Uyghur", "ps": "Pashto",
]

func languageName(_ code: String) -> String { languageNames[code.lowercased()] ?? code.uppercased() }

