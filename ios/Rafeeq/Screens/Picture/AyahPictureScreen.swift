import RafeeqCore
import SwiftUI
import UIKit

/// Choices made in the picture maker's pickers, read back when it shows again.
@MainActor @Observable
final class PicturePick {
    static let shared = PicturePick()
    var surah: Int?
    var ayah: Int?
    var edition: String?
    /// The ones the pickers mark as chosen.
    var current = (surah: 1, ayah: 1, edition: "")
}

private let shareText = Brand.quran
    ? "Shared From Quran: Qibla & Prayer Times.\n\nYou Can Also Install The App: \(Links.store)"
    : "Shared From Rafeeq - Muslim Companion, Islamic App For Muslims.\n\nYou Can Also Install The App: \(Links.website)"

/// Makes a square picture of an ayah, or of one of the names, to share: the picture held in
/// the top half, so every change shows as it is made, and under it, scrolling on their own,
/// its style, what it shows and which ayah and translation. Share is in the system bar. The
/// picture is laid out the way its translation reads (right to left for Urdu and the like).
struct AyahPictureScreen: View {
    let asmaNumber: Int?
    let nabi: Bool
    @Environment(\.appLanguage) private var language
    @State private var pick = PicturePick.shared
    @State private var indoPak = IndoPakStore.shared
    @State private var asmaStore = AsmaStore.shared
    @State private var list = EditionList.shared
    @State private var surah: Int
    @State private var ayahNumber: Int
    @State private var showArabic = true
    @State private var showTranslation = true
    @State private var editionId: String?
    @State private var quran: QuranText?
    @State private var translation: [Int: String]?
    @State private var loadingTranslation = false
    @State private var shared: SharedPicture?
    @AppStorage("pictureStyle") private var style = PictureStyle.paper
    @AppStorage("pictureRatio") private var ratio = PictureRatio.square

    init(surah: Int?, ayah: Int?, asma: Int?, nabi: Bool) {
        asmaNumber = asma
        self.nabi = nabi
        _surah = State(initialValue: surah ?? 1)
        _ayahNumber = State(initialValue: ayah ?? 1)
    }

    var body: some View {
        let asma = asmaNumber.flatMap { n in (nabi ? asmaStore.nabi : asmaStore.allah)?.first { $0.number == n } }
        let edition = editionId ?? RafeeqCore.Settings.shared.quranView.translationEditionId
        let ayah: Ayah? = quran.map { q in
            let ayahs = q.surah(min(max(surah, 1), 114)).ayahs
            return ayahs.first { $0.numberInSurah == ayahNumber } ?? ayahs[0]
        }
        let title = tr(asmaNumber == nil ? "homeAyahPicture" : nabi ? "asmaunnabiPicture" : "asmaPicture")
        let card = pictureCard(asma: asma, ayah: ayah, edition: edition)
        Group {
            if let card {
                GeometryReader { geo in
                    let size = ratio.fit(in: CGSize(width: max(min(geo.size.width - 48, 520), 120), height: max(geo.size.height * 0.46, 120)))
                    VStack(spacing: 0) {
                        // A torn sheet is drawn on nothing, with its own shadow; the rest are cards.
                        card
                            .clipShape(.rect(cornerRadius: style.transparent ? 0 : 20, style: .continuous))
                            .shadow(color: .black.opacity(style.transparent ? 0 : 0.14), radius: 16, y: 6)
                            .frame(width: size.width, height: size.height)
                            .padding(.top, 8)
                            .padding(.bottom, 14)
                            .frame(maxWidth: .infinity)
                            .animation(.smooth, value: style)
                            .animation(.smooth, value: ratio)
                            .haptic(.selection, trigger: ratio)
                        List {
                            Section {
                                PictureStylePicker(style: $style)
                            } header: {
                                SettingsSectionHeader(title: tr("pictureStyle"))
                            }
                            Section {
                                Picker(tr("pictureSize"), selection: $ratio.animation(.smooth)) {
                                    ForEach(PictureRatio.allCases) { Text($0.label).tag($0) }
                                }
                                .pickerStyle(.segmented)
                                .labelsHidden()
                                .listRowInsets(EdgeInsets())
                                .listRowBackground(Color.clear)
                            } header: {
                                SettingsSectionHeader(title: tr("pictureSize"))
                            }
                            options(asma: asma, ayah: ayah, edition: edition)
                        }
                        .listStyle(.insetGrouped)
                        .listSectionSpacing(.compact)
                        .contentMargins(.horizontal, 12, for: .scrollContent)
                        .contentMargins(.top, 0, for: .scrollContent)
                        // The list runs under a soft edge rather than a hard cut below the picture.
                        .mask {
                            VStack(spacing: 0) {
                                LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom).frame(height: 14)
                                Color.black
                            }
                        }
                    }
                }
                .background(Color(uiColor: .systemGroupedBackground))
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .settingsPageTitle(title, large: false)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(tr("share"), systemImage: "square.and.arrow.up") {
                    if let card { share(card) }
                }
                .disabled(card == nil)
            }
        }
        .task {
            if asmaNumber != nil {
                await asmaStore.load()
            } else {
                quran = try? await AppData.shared.quran()
                await indoPak.load()
                await list.load()
            }
        }
        .task(id: "\(surah)/\(edition)") {
            guard asmaNumber == nil else { return }
            loadingTranslation = true
            if let q = try? await AppData.shared.quran() {
                translation = try? await AppData.shared.editions.surah(surah, edition, quran: q)
            }
            loadingTranslation = false
        }
        .onAppear {
            // Picks made while away.
            if let s = pick.surah { surah = s; ayahNumber = 1 }
            if let a = pick.ayah { ayahNumber = a }
            if let e = pick.edition { editionId = e }
            pick.surah = nil
            pick.ayah = nil
            pick.edition = nil
        }
        .onChange(of: "\(surah)/\(ayahNumber)/\(edition)", initial: true) {
            pick.current = (surah, ayahNumber, edition)
        }
        .sheet(item: $shared) { picture in
            ActivityView(items: [picture.file, shareText]) { Insights.shared.countPicture() }.presentationDetents([.medium, .large])
        }
    }

    private func pictureCard(asma: AsmaName?, ayah: Ayah?, edition: String) -> PictureCard? {
        if let asma {
            // A name's meaning is in the app's language.
            let useUrdu = language.rtl
            return PictureCard(
                arabic: asma.name,
                translation: [asma.meaning(urdu: useUrdu), asma.description(urdu: useUrdu)].filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.joined(separator: "\n\n"),
                translationRtl: useUrdu,
                reference: useUrdu
                    ? "\(asma.nabi ? "اسماء النبی ﷺ" : "اسماء الحسنیٰ") \(localDigits(String(asma.number), urdu: true))"
                    : "\(asma.nabi ? "Asma un Nabi ﷺ" : "Asma'ul Husna") \(asma.number)",
                showArabic: showArabic,
                showTranslation: showTranslation,
                loading: false,
                urduMode: useUrdu,
                indoPak: false,
                style: style,
                ratio: ratio
            )
        }
        guard let ayah else { return nil }
        let ref = "\(ayah.surahNumber):\(ayah.numberInSurah)"
        let language = edition.split(separator: ".").first.map { $0.lowercased() } ?? ""
        // An ayah's picture is laid out the way its translation reads.
        let useUrdu = rtlLanguages.contains(language)
        return PictureCard(
            arabic: indoPak.text?[ayah.surahNumber * 1000 + ayah.numberInSurah] ?? ayah.withoutBismillah,
            translation: translation?[ayah.number],
            translationRtl: rtlLanguages.contains(language),
            reference: useUrdu ? "القرآن \(localDigits(ref, urdu: true))" : "Qur'an \(ref)",
            showArabic: showArabic,
            showTranslation: showTranslation,
            loading: showTranslation && loadingTranslation,
            urduMode: useUrdu,
            indoPak: true,
            style: style,
            ratio: ratio
        )
    }

    @ViewBuilder
    private func options(asma: AsmaName?, ayah: Ayah?, edition: String) -> some View {
        let urdu = language.rtl
        Section {
            // One of Arabic and translation always stays on.
            SettingsToggleRow(title: tr("showArabic"), subtitle: tr(asma != nil ? "includeArabicName" : "includeArabicAyah"),
                              icon: .symbol("character.textbox"), isOn: { showArabic }) { on in
                if on || showTranslation { withAnimation(.smooth) { showArabic = on } }
            }
            SettingsToggleRow(title: tr(asma != nil ? "showMeaning" : "showTranslation"), subtitle: tr(asma != nil ? "includeNameMeaning" : "includeTranslation"),
                              icon: .symbol("text.quote"), isOn: { showTranslation }) { on in
                if on || showArabic { withAnimation(.smooth) { showTranslation = on } }
            }
        } header: {
            SettingsSectionHeader(title: tr("pictureShow"))
        }
        if asma == nil, let ayah, let quran {
            Section {
                if showArabic {
                    NavigationLink(value: Route.pictureSurahPicker) {
                        SettingsRowLabel(title: tr("chooseSurah"), icon: .symbol("book"),
                                         value: urdu ? "\(localNumber(surah)) - \(SurahNames.urdu[surah])" : "\(surah) - \(quran.surah(surah).englishName)")
                    }
                    NavigationLink(value: Route.pictureAyahPicker) {
                        SettingsRowLabel(title: tr("jumpToAyah"), icon: .symbol("number"), value: localNumber(ayah.numberInSurah))
                    }
                }
                if showTranslation {
                    let name = list.find(edition).map { urdu ? $0.name : $0.englishName } ?? edition
                    NavigationLink(value: Route.translationPicker(forPicture: true)) {
                        SettingsRowLabel(title: tr("translationEdition"), icon: .symbol("globe"), value: name, stacked: true)
                    }
                }
            } header: {
                SettingsSectionHeader(title: tr("pictureAyahSection"))
            }
        }
    }

    /// Draws the picture with its shortest side 1080 pixels and shares it as a PNG, so a torn
    /// sheet keeps its see-through edges.
    private func share(_ card: PictureCard) {
        let short: CGFloat = 400
        let size = ratio.value >= 1 ? CGSize(width: short * ratio.value, height: short) : CGSize(width: short, height: short / ratio.value)
        let renderer = ImageRenderer(content: card
            .frame(width: size.width, height: size.height)
            .environment(\.appLanguage, language))
        renderer.scale = 1080 / short
        renderer.isOpaque = !style.transparent
        guard let image = renderer.uiImage, let png = image.pngData() else { return }
        let url = FileManager.default.temporaryDirectory.appending(path: "\(Brand.quran ? "Quran" : "Rafeeq") Picture.png")
        try? png.write(to: url)
        shared = SharedPicture(file: url)
    }
}

