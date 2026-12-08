import RafeeqCore
import SwiftUI

private let redAccent = Color(hex: 0xFF5252)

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

/// Font sizes, translation, reciter and reset.
struct QuranSettingsScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language
    @State private var list = EditionList.shared
    @State private var audio = QuranAudio.shared
    @State private var askReset = false

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let view = settings.quranView
        let urdu = language.rtl
        let editionName = list.find(view.translationEditionId).map { urdu ? $0.name : $0.englishName }
            ?? (list.failed || list.editions != nil ? view.translationEditionId : "Loading...")
        PushedScreen(title: tr("quranViewSettings")) {
            SliderCard(icon: .formatSize, title: tr("arabicFontSize"), value: view.arabicFontSize, range: 20...40) {
                var v = settings.quranView
                v.arabicFontSize = $0
                settings.setQuranView(v)
            } preview: { AyahPreview(arabic: true) }
            SettingsCard(icon: .translateRounded, title: tr("showTranslation"), subtitle: tr("toggleTranslationVisibility"), toggle: view.showTranslation) {
                var v = settings.quranView
                v.showTranslation.toggle()
                settings.setQuranView(v)
            }
            if view.showTranslation {
                SliderCard(icon: .textFields, title: tr("translationFontSize"), value: view.translationFontSize, range: 12...36) {
                    var v = settings.quranView
                    v.translationFontSize = $0
                    settings.setQuranView(v)
                } preview: { AyahPreview(arabic: false) }
                SettingsCard(icon: .menuBook, title: tr("translationEdition"), subtitle: editionName) { nav.push(.translationPicker(forPicture: false)) }
            }
            let reciter = audio.selectedReciter
            SettingsCard(icon: .recordVoice, title: tr("changeReciter"), subtitle: urdu ? reciter.nativeName : reciter.englishName) { nav.push(.chooseReciter) }
            SettingsCard(icon: .restartAlt, title: tr("resetToDefault"), subtitle: tr("resetToDefaultSubtitle"), foreground: redAccent) { askReset = true }
        }
        .task { await list.load() }
        .alert(tr("resetSettingsTitle"), isPresented: $askReset) {
            Button(tr("cancel"), role: .cancel) {}
            Button(tr("reset"), role: .destructive) {
                settings.setQuranView(QuranViewSettings())
                Toast.show(tr("settingsResetSuccess"))
            }
        } message: {
            Text(tr("resetSettingsMessage"))
        }
    }
}

/// A setting with a slider and a preview of what it changes.
private struct SliderCard<Preview: View>: View {
    let icon: Glyph
    let title: String
    let value: Double
    let range: ClosedRange<Double>
    let change: (Double) -> Void
    @ViewBuilder let preview: () -> Preview
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Icon(icon, p.accent, 22).frame(width: 24)
                VStack(alignment: .leading, spacing: 4) {
                    Txt(title, 14, p.title, .semibold, lines: 2)
                    Txt(localNumber(Int(value)), 14, p.subtitle)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            preview().padding(.vertical, 8)
            Slider(value: Binding(get: { value }, set: { change($0.rounded()) }), in: range, step: 1)
                .tint(p.accent)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 14)
        .background(p.card, in: RoundedRectangle(cornerRadius: 12))
    }
}

/// Al-Fatiha's first ayah at the chosen size, in Arabic or the chosen translation.
private struct AyahPreview: View {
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
                    QuranArabic(ayah: ayah, size: view.arabicFontSize, color: p.title, lines: 2)
                } else if let text = cache.texts[TranslationCache.key(1, edition)]?[1] {
                    TranslationText(text: text, edition: edition, size: view.translationFontSize, color: p.subtitle).lineLimit(3)
                } else {
                    Txt("Loading translation…", 12, p.subtitle, family: .sans)
                }
            } else {
                Spinner(color: p.accent).frame(maxWidth: .infinity).frame(height: 86)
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

private func languageName(_ code: String) -> String { languageNames[code.lowercased()] ?? code.uppercased() }

/// Translations grouped by language, English and Urdu first. With [forPicture] the
/// choice goes to the ayah picture rather than the reader.
struct TranslationPickerScreen: View {
    let forPicture: Bool
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var list = EditionList.shared
    @State private var query = ""

    var body: some View {
        let urdu = language.rtl
        let settings = RafeeqCore.Settings.shared
        let selectedId = forPicture ? PicturePick.shared.current.edition : settings.quranView.translationEditionId
        VStack(spacing: 0) {
            AppBar(tr("selectTranslation"), onBack: { nav.pop() })
            SearchField(text: $query, hint: tr("searchTranslations"))
            if let editions = list.editions {
                let q = query.lowercased()
                let matching = editions.filter {
                    q.isEmpty || $0.name.lowercased().contains(q) || $0.englishName.lowercased().contains(q)
                        || $0.identifier.lowercased().contains(q) || languageName($0.language).lowercased().contains(q)
                }
                let groups = Dictionary(grouping: matching) { $0.language.lowercased() }
                let order = ["en": 0, "ur": 1]
                let languages = groups.keys.sorted { (order[$0] ?? 2, languageName($0)) < (order[$1] ?? 2, languageName($1)) }
                if languages.isEmpty {
                    Txt(tr("noResultsFound"), 14, p.subtitle, family: .sans).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            ForEach(languages, id: \.self) { code in
                                let group = groups[code] ?? []
                                HStack(spacing: 8) {
                                    Txt(languageName(code), 14, p.accent, .semibold, family: code == "ur" ? .urdu : .sans)
                                    Txt("(\(group.count))", 12, p.subtitle, family: .sans)
                                }
                                .padding(.horizontal, 8)
                                .padding(.top, 16)
                                .padding(.bottom, 8)
                                ForEach(group, id: \.identifier) { edition in
                                    TranslationRow(
                                        title: urdu ? edition.name : edition.englishName,
                                        urduFont: edition.language.lowercased() == "ur",
                                        selected: selectedId == edition.identifier
                                    ) {
                                        if forPicture {
                                            PicturePick.shared.edition = edition.identifier
                                        } else {
                                            var v = settings.quranView
                                            v.translationEditionId = edition.identifier
                                            settings.setQuranView(v)
                                        }
                                        nav.pop()
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, 8)
                        .padding(.bottom, screenBottomPadding)
                        .frame(maxWidth: 760)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollDismissesKeyboard(.immediately)
                }
            } else if list.failed {
                Txt(tr("noResultsFound"), 14, p.subtitle, family: .sans).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Spinner(color: p.accent, size: 36, stroke: 3).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(p.background)
        .task { await list.load() }
    }
}

private struct TranslationRow: View {
    let title: String
    let urduFont: Bool
    let selected: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 12) {
            Txt(title, 16, p.title, .semibold, family: urduFont ? .urdu : .sans, lines: 1).frame(maxWidth: .infinity, alignment: .leading)
            if selected {
                Icon(.checkMark, p.checkForeground, 15).frame(width: 24, height: 24).background(p.accent, in: Circle())
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 56)
        .contentShape(Rectangle())
        .pressable(action)
    }
}
