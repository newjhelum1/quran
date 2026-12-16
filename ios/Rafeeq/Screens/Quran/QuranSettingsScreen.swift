import RafeeqCore
import SwiftUI

/// The Qur'an's view settings, as an iOS settings list: the Arabic's size, the translation
/// (shown or not, its size and edition), the transliteration (shown or not, its size), the
/// reciter, and a reset that asks first. Each size has a preview beside it.
struct QuranSettingsScreen: View {
    @Environment(\.appLanguage) private var language
    @State private var list = EditionList.shared
    @State private var audio = QuranAudio.shared
    @State private var askReset = false

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let view = settings.quranView
        let urdu = language.rtl
        let editionName = list.find(view.translationEditionId).map { urdu ? $0.name : $0.englishName } ?? view.translationEditionId
        let reciter = audio.selectedReciter
        List {
            Section {
                QuranSliderRow(title: tr("arabicFontSize"), icon: "textformat.size", value: view.arabicFontSize, range: 20...40) { size in
                    change { $0.arabicFontSize = size }
                }
                AyahPreview(arabic: true)
            }

            Section {
                SettingsToggleRow(title: tr("showTranslation"), icon: .symbol("character.book.closed"), isOn: { settings.quranView.showTranslation }) { on in
                    change { $0.showTranslation = on }
                }
                if view.showTranslation {
                    QuranSliderRow(title: tr("translationFontSize"), icon: "textformat.size", value: view.translationFontSize, range: 12...36) { size in
                        change { $0.translationFontSize = size }
                    }
                    NavigationLink {
                        TranslationPickerScreen(forPicture: false)
                    } label: {
                        SettingsRowLabel(title: tr("translationEdition"), icon: .symbol("books.vertical"), value: editionName, stacked: true)
                    }
                    AyahPreview(arabic: false)
                }
            }

            Section {
                SettingsToggleRow(title: tr("showTransliteration"), subtitle: tr("transliterationSubtitle"), icon: .symbol("character.phonetic"), isOn: { settings.quranView.showTransliteration }) { on in
                    change { $0.showTransliteration = on }
                }
                if view.showTransliteration {
                    QuranSliderRow(title: tr("transliterationFontSize"), icon: "textformat.size", value: view.transliterationFontSize, range: 10...30) { size in
                        change { $0.transliterationFontSize = size }
                    }
                    TransliterationPreview()
                }
            }

            Section {
                NavigationLink {
                    ChooseReciterScreen()
                } label: {
                    SettingsRowLabel(title: tr("changeReciter"), icon: .symbol("person.wave.2"), value: urdu ? reciter.nativeName : reciter.englishName, stacked: true)
                }
            }

            Section {
                Button(role: .destructive) { askReset = true } label: {
                    Label(tr("resetToDefault"), systemImage: "arrow.counterclockwise")
                        .settingsFont(.body)
                        .foregroundStyle(.red)
                }
            } footer: {
                Text(tr("resetToDefaultSubtitle")).settingsFont(.footnote)
            }
        }
        .contentMargins(.horizontal, 12, for: .scrollContent)
        .settingsPageTitle(tr("viewSettings"), large: false)
        .task { await list.load() }
        .confirmationDialog(tr("resetSettingsTitle"), isPresented: $askReset, titleVisibility: .visible) {
            Button(tr("reset"), role: .destructive) {
                settings.setQuranView(QuranViewSettings())
                Toast.show(tr("settingsResetSuccess"))
            }
            Button(tr("cancel"), role: .cancel) {}
        } message: {
            Text(tr("resetSettingsMessage"))
        }
    }

    private func change(_ edit: (inout QuranViewSettings) -> Void) {
        var view = RafeeqCore.Settings.shared.quranView
        edit(&view)
        RafeeqCore.Settings.shared.setQuranView(view)
    }
}
