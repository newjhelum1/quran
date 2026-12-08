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

private let shareText = "Shared From Rafeeq - Muslim Companion, Islamic App For Muslims.\n\nYou Can Also Install The App: \(Links.website)"

/// Makes a square picture of an ayah, or of one of the 99 names, to share.
struct AyahPictureScreen: View {
    let asmaNumber: Int?
    let nabi: Bool
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var pick = PicturePick.shared
    @State private var indoPak = IndoPakStore.shared
    @State private var asmaStore = AsmaStore.shared
    @State private var list = EditionList.shared
    @State private var surah: Int
    @State private var ayahNumber: Int
    @State private var showArabic = true
    @State private var showTranslation = true
    @State private var useUrdu = RafeeqCore.Settings.shared.language.rtl
    @State private var editionId: String?
    @State private var quran: QuranText?
    @State private var translation: [Int: String]?
    @State private var loadingTranslation = false
    @State private var shared: SharedPicture?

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
        VStack(spacing: 0) {
            AppBar(title: title, onBack: { nav.pop() }) {
                Icon(.cupertinoShare, p.accent, 24).frame(width: 48, height: 48).pressable(scale: 0.85) {
                    if let card { share(card) }
                }
            }
            if let card {
                GeometryReader { geo in
                    let side = min(geo.size.width, 760, geo.size.height * 0.65)
                    VStack(spacing: 0) {
                        card.frame(width: side, height: side)
                        ScrollView {
                            VStack(spacing: 8) { options(asma: asma, ayah: ayah, edition: edition) }
                                .padding(12)
                                .padding(.bottom, screenBottomPadding)
                                .frame(maxWidth: 760)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            } else {
                Spinner(color: p.accent, size: 36, stroke: 3).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(p.background)
        .task {
            if asmaNumber != nil {
                await asmaStore.load()
            } else {
                quran = try? await AppData.shared.quran()
                await indoPak.load()
                await list.load()
                if editionId == nil { editionId = firstEdition(useUrdu) }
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
            ActivityView(items: [picture.image, shareText]).presentationDetents([.medium, .large])
        }
    }

    /// Each language mode starts from its first translation.
    private func firstEdition(_ urdu: Bool) -> String? {
        list.editions?.first { $0.language.lowercased() == (urdu ? "ur" : "en") }?.identifier
    }

    private func pictureCard(asma: AsmaName?, ayah: Ayah?, edition: String) -> PictureCard? {
        if let asma {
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
                indoPak: false
            )
        }
        guard let ayah else { return nil }
        let ref = "\(ayah.surahNumber):\(ayah.numberInSurah)"
        let language = edition.split(separator: ".").first.map { $0.lowercased() } ?? ""
        return PictureCard(
            arabic: indoPak.text?[ayah.surahNumber * 1000 + ayah.numberInSurah] ?? ayah.withoutBismillah,
            translation: translation?[ayah.number],
            translationRtl: rtlLanguages.contains(language),
            reference: useUrdu ? "القرآن \(localDigits(ref, urdu: true))" : "Qur'an \(ref)",
            showArabic: showArabic,
            showTranslation: showTranslation,
            loading: showTranslation && loadingTranslation,
            urduMode: useUrdu,
            indoPak: true
        )
    }

    @ViewBuilder
    private func options(asma: AsmaName?, ayah: Ayah?, edition: String) -> some View {
        let urdu = language.rtl
        // One of Arabic and translation always stays on.
        SettingsCard(icon: .textFields, title: tr("showArabic"), subtitle: tr(asma != nil ? "includeArabicName" : "includeArabicAyah"), toggle: showArabic) {
            if !showArabic || showTranslation { showArabic.toggle() }
        }
        SettingsCard(
            icon: .translateRounded,
            title: tr(asma != nil ? "showMeaning" : "showTranslation"),
            subtitle: tr(asma != nil ? "includeNameMeaning" : "includeTranslation"),
            toggle: showTranslation
        ) { if !showTranslation || showArabic { showTranslation.toggle() } }
        let sub = asma != nil ? (useUrdu ? "showingMeaningInUrdu" : "showMeaningInUrdu") : (useUrdu ? "usingUrduPictureLayout" : "useUrduPictureLayout")
        SettingsCard(icon: .translate, title: tr("urduMode"), subtitle: tr(sub), toggle: useUrdu) {
            useUrdu.toggle()
            if asma == nil, let first = firstEdition(useUrdu) { editionId = first }
        }
        if asma == nil, let ayah, let quran {
            if showArabic {
                PickerTile(
                    title: urdu ? "\(localNumber(surah)) - \(SurahNames.urdu[surah])" : "\(surah) - \(quran.surah(surah).englishName)",
                    selected: false, subtitle: tr("chooseSurah")
                ) { nav.push(.pictureSurahPicker) }
                PickerTile(title: tr("ayahNumber", localNumber(ayah.numberInSurah)), selected: false, subtitle: tr("jumpToAyah")) {
                    nav.push(.pictureAyahPicker)
                }
            }
            if showTranslation {
                let name = list.find(edition).map { urdu ? $0.name : $0.englishName } ?? edition
                PickerTile(title: name, selected: false, subtitle: tr("translationEdition")) { nav.push(.translationPicker(forPicture: true)) }
            }
        }
    }

    private func share(_ card: PictureCard) {
        let side: CGFloat = 400
        let renderer = ImageRenderer(content: card
            .frame(width: side, height: side)
            .environment(\.palette, p)
            .environment(\.appLanguage, language))
        renderer.scale = 1080 / side
        if let image = renderer.uiImage { shared = SharedPicture(image: image) }
    }
}

private struct SharedPicture: Identifiable {
    let id = UUID()
    let image: UIImage
}

/// The system share sheet.
struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// The square card: Arabic and translation sized to fit, the reference in a top corner
/// and the Rafeeq mark in the opposite bottom one. It is laid out the same way in
/// either app language.
private struct PictureCard: View {
    let arabic: String
    let translation: String?
    let translationRtl: Bool
    let reference: String
    let showArabic: Bool
    let showTranslation: Bool
    let loading: Bool
    let urduMode: Bool
    let indoPak: Bool
    @Environment(\.palette) private var p

    var body: some View {
        let hasArabic = showArabic && !arabic.trimmingCharacters(in: .whitespaces).isEmpty
        let hasTranslation = showTranslation && !(translation ?? "").trimmingCharacters(in: .whitespaces).isEmpty
        GeometryReader { geo in
            let inner = geo.size.height - 80
            let arabicMax = min(max(inner * 0.13, 22), 42)
            let translationMax = min(max(inner * 0.065, 12), 20) + (translationRtl ? 3 : 0)
            ZStack {
                p.card
                Group {
                    if loading {
                        Spinner(color: p.accent, size: 24)
                    } else {
                        // Space shared by how much each has to say.
                        let arabicLoad = Double(arabic.count) * 1.25
                        let translationLoad = Double(translation?.count ?? 0)
                        let arabicShare = hasArabic && hasTranslation
                            ? min(max((arabicLoad / (arabicLoad + translationLoad) * 10).rounded(), 3), 7) / 10 : 1
                        SharedColumn(firstShare: hasArabic && hasTranslation ? arabicShare : 1, spacing: 8) {
                            if hasArabic {
                                Text(verbatim: arabic)
                                    .font(indoPak ? AppFont.indopak(arabicMax * 1.08) : AppFont.quran(arabicMax))
                                    .foregroundStyle(p.title)
                                    .lineSpacing(arabicMax * 0.35)
                                    .multilineTextAlignment(.center)
                                    .minimumScaleFactor(0.1)
                                    .environment(\.layoutDirection, .rightToLeft)
                            }
                            if hasTranslation, let translation {
                                Text(verbatim: translation)
                                    .font(translationRtl ? AppFont.urdu(translationMax) : AppFont.sans(translationMax))
                                    .foregroundStyle(p.subtitle)
                                    .lineSpacing(translationMax * (translationRtl ? 0.2 : 0.3))
                                    .multilineTextAlignment(.center)
                                    .minimumScaleFactor(0.1)
                                    .environment(\.layoutDirection, translationRtl ? .rightToLeft : .leftToRight)
                            }
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 32)
                .padding(.bottom, 48)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(.easeOut(duration: 0.26), value: "\(arabic.count)\(translation?.count ?? 0)\(hasArabic)\(hasTranslation)\(loading)")
            }
            .overlay(alignment: urduMode ? .topTrailing : .topLeading) {
                Txt(reference, urduMode ? 15 : 12, p.subtitle, .semibold, family: urduMode ? .urdu : .sans).padding(12)
            }
            .overlay(alignment: urduMode ? .bottomLeading : .bottomTrailing) {
                CalligraphyMark(color: p.title).aspectRatio(contentMode: .fit).frame(width: 24, height: 24).padding(12)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// The surah for the picture.
struct PictureSurahPickerScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language
    @State private var quran: QuranText?

    var body: some View {
        let urdu = language.rtl
        PushedScreen(title: tr("chooseSurah")) {
            ForEach(quran?.surahs ?? [], id: \.number) { s in
                PickerTile(
                    title: urdu ? "\(localNumber(s.number)) - \(SurahNames.urdu[s.number])" : "\(s.number) - \(s.englishName)",
                    selected: s.number == PicturePick.shared.current.surah
                ) {
                    PicturePick.shared.surah = s.number
                    nav.pop()
                }
            }
        }
        .task { quran = try? await AppData.shared.quran() }
    }
}

/// The ayah of the chosen surah for the picture.
struct PictureAyahPickerScreen: View {
    @Environment(Navigator.self) private var nav
    @State private var quran: QuranText?

    var body: some View {
        let current = PicturePick.shared.current
        PushedScreen(title: tr("jumpToAyah")) {
            ForEach(quran?.surah(current.surah).ayahs ?? [], id: \.number) { a in
                PickerTile(title: tr("ayahNumber", localNumber(a.numberInSurah)), selected: a.numberInSurah == current.ayah) {
                    PicturePick.shared.ayah = a.numberInSurah
                    nav.pop()
                }
            }
        }
        .task { quran = try? await AppData.shared.quran() }
    }
}

/// Stacks the Arabic over the translation, the pair centred together. Each gets its
/// share of the height to fit in, and room one leaves unused goes to the other.
private struct SharedColumn: Layout {
    let firstShare: CGFloat
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    private func heights(_ width: CGFloat, _ height: CGFloat, _ subviews: Subviews) -> [CGFloat] {
        guard subviews.count == 2 else {
            return subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: height)).height }
        }
        let room = height - spacing
        let first = subviews[0].sizeThatFits(ProposedViewSize(width: width, height: room * firstShare)).height
        let second = subviews[1].sizeThatFits(ProposedViewSize(width: width, height: room - first)).height
        // The first may grow into what the second left.
        let grown = subviews[0].sizeThatFits(ProposedViewSize(width: width, height: room - second)).height
        return [grown, second]
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let sizes = heights(bounds.width, bounds.height, subviews)
        let total = sizes.reduce(0, +) + spacing * CGFloat(max(0, sizes.count - 1))
        var y = bounds.midY - total / 2
        for (view, height) in zip(subviews, sizes) {
            view.place(at: CGPoint(x: bounds.midX, y: y), anchor: .top, proposal: ProposedViewSize(width: bounds.width, height: height))
            y += height + spacing
        }
    }
}
