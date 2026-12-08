import RafeeqCore
import SwiftUI

/// Picks a place to open in the 16 line Quran: a surah, a juz or one of its quarters,
/// or a page number typed into the search.
struct SixteenLineIndexScreen: View {
    let currentPage: Int
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @State private var quran: SixteenLineQuran?
    @State private var text: QuranText?
    @State private var search = ""
    @State private var tab = 0
    @State private var quarters: Int?

    var body: some View {
        VStack(spacing: 0) {
            AppBar(tr("sixteenLineGoTo"), onBack: { nav.pop() }, divider: false)
            Tabs(labels: [tr("surah"), tr("juz")], selected: tab) { i in withAnimation(Motion.easeOut(0.25)) { tab = i } }
            Rectangle().fill(p.divider).frame(height: 1)
            if let quran, let text {
                let query = IndexQuery(search, pageCount: quran.pageCount)
                SearchField(text: $search, hint: tr("sixteenLineSearchHint"))
                    .onSubmit { if let page = query.page { open(SixteenLinePosition(page: page)) } }
                    .padding([.horizontal, .top], 12)
                TabView(selection: $tab) {
                    surahResults(quran, text, query).tag(0)
                    juzResults(quran, query).tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
            } else {
                Spinner(color: p.accent, size: 36, stroke: 3).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            Txt(tr("sixteenLineCredit"), 12, p.subtitle, align: .center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 12)
        }
        .background(p.background)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: Binding(get: { quarters.map(JuzPick.init) }, set: { quarters = $0?.juz })) { pick in
            if let quran {
                QuarterSheet(quran: quran, juz: pick.juz) { position in
                    quarters = nil
                    open(position)
                }
                .presentationDetents([.height(380)])
                .presentationCornerRadius(20)
                .blursBehind()
            }
        }
        .task {
            text = try? await AppData.shared.quran()
            quran = try? await AppData.shared.sixteenLineQuran()
        }
    }

    private func open(_ position: SixteenLinePosition) {
        SixteenLineJump.shared.to = position
        nav.pop()
    }

    @ViewBuilder
    private func results(_ query: IndexQuery, count: Int, @ViewBuilder items: @escaping () -> some View) -> some View {
        if query.page == nil && count == 0 {
            Txt(tr("sixteenLineNoMatch", query.text), 15, p.subtitle, align: .center)
                .frame(maxWidth: .infinity)
                .padding(24)
                .frame(maxHeight: .infinity, alignment: .top)
        } else {
            ScrollView {
                LazyVStack(spacing: 8) {
                    if let page = query.page {
                        PickerTile(title: tr("sixteenLineGoToPageNumber", localNumber(page)), selected: false) {
                            open(SixteenLinePosition(page: page))
                        }
                    }
                    items()
                }
                .padding(12)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.immediately)
        }
    }

    private func surahResults(_ quran: SixteenLineQuran, _ text: QuranText, _ query: IndexQuery) -> some View {
        let urdu = RafeeqCore.Settings.shared.language.rtl
        let current = quran.surahForPage(currentPage)
        let surahs = text.surahs.filter {
            query.matches($0.number, [$0.englishName, $0.englishNameTranslation, $0.name, SurahNames.urdu[$0.number]])
        }
        return results(query, count: surahs.count) {
            ForEach(surahs, id: \.number) { surah in
                PickerTile(
                    title: "\(localNumber(surah.number)). \(urdu ? SurahNames.urdu[surah.number] : surah.englishName)",
                    selected: surah.number == current,
                    subtitle: tr("sixteenLinePageNumber", localNumber(quran.surahStartPages[surah.number - 1]))
                ) { open(quran.surahStart(surah.number)) }
            }
        }
    }

    private func juzResults(_ quran: SixteenLineQuran, _ query: IndexQuery) -> some View {
        let urdu = RafeeqCore.Settings.shared.language.rtl
        let current = quran.juzForPage(currentPage)
        let juzs = (1...quran.juzStartPages.count).filter {
            query.matches($0, [JuzNames.english[$0 - 1], JuzNames.urdu[$0 - 1], JuzNames.arabic[$0 - 1]])
        }
        return results(query, count: juzs.count) {
            ForEach(juzs, id: \.self) { juz in
                PickerTile(
                    title: "\(localNumber(juz)). \(urdu ? JuzNames.urdu[juz - 1] : JuzNames.english[juz - 1])",
                    selected: juz == current,
                    subtitle: tr("sixteenLinePageNumber", localNumber(quran.juzStartPages[juz - 1]))
                ) { quarters = juz }
            }
        }
    }
}

private struct JuzPick: Identifiable {
    let juz: Int
    var id: Int { juz }
}

/// What was typed, ready to match against names and numbers.
private struct IndexQuery {
    let text: String
    let key: String
    /// Set when only a number was typed.
    let number: Int?
    /// [number], when there is such a page.
    let page: Int?

    init(_ raw: String, pageCount: Int) {
        text = raw.trimmingCharacters(in: .whitespaces)
        key = searchKey(raw)
        number = Int(key)
        page = number.flatMap { (1...pageCount).contains($0) ? $0 : nil }
    }

    func matches(_ itemNumber: Int, _ names: [String]) -> Bool {
        if key.isEmpty { return true }
        if let number { return itemNumber == number }
        return names.contains { searchKey($0).contains(key) }
    }
}

/// The juz's start, quarter, half and three quarter marks, each with its page.
private struct QuarterSheet: View {
    let quran: SixteenLineQuran
    let juz: Int
    let pick: (SixteenLinePosition) -> Void
    @Environment(\.palette) private var p

    var body: some View {
        let urdu = RafeeqCore.Settings.shared.language.rtl
        VStack(spacing: 8) {
            Txt("\(tr("juz")) \(localNumber(juz)) · \(urdu ? JuzNames.urdu[juz - 1] : JuzNames.english[juz - 1])", 17, p.title, .semibold, align: .center)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 6)
            ForEach(JuzQuarter.allCases, id: \.self) { quarter in
                let position = quran.juzQuarter(juz, quarter)
                let title = switch quarter {
                case .start: "sixteenLineJuzStart"
                case .rub: "sixteenLineJuzRub"
                case .nisf: "sixteenLineJuzNisf"
                case .thalatha: "sixteenLineJuzSalasa"
                }
                PickerTile(title: tr(title), selected: false, subtitle: tr("sixteenLinePageNumber", localNumber(position.page))) { pick(position) }
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 24)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(p.background)
    }
}
