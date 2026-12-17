import RafeeqCore
import SwiftUI

/// Picks a place to open in the 16 line Quran, as a native page under the system bar: a
/// surah, a juz or one of its quarters, chosen at the top or swiped between; the search finds
/// them by name or number, or a page by its number.
struct SixteenLineIndexScreen: View {
    let currentPage: Int
    @Environment(Navigator.self) private var nav
    @State private var quran: SixteenLineQuran?
    @State private var text: QuranText?
    @State private var search = ""
    @State private var tab = SixteenLineTab.surah
    @State private var quarters: Int?

    var body: some View {
        VStack(spacing: 0) {
            Picker(tr("sixteenLineGoTo"), selection: $tab) {
                Text(tr("surah")).tag(SixteenLineTab.surah)
                Text(tr("juz")).tag(SixteenLineTab.juz)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: ReadableWidth.list + 24)
            if let quran, let text {
                let query = IndexQuery(search, pageCount: quran.pageCount)
                SegmentPager(selection: $tab) { shown in
                    List {
                        if let page = query.page {
                            Section {
                                Button {
                                    open(SixteenLinePosition(page: page))
                                } label: {
                                    Label(tr("sixteenLineGoToPageNumber", localNumber(page)), systemImage: "arrow.turn.down.right")
                                }
                            }
                        }
                        switch shown {
                        case .surah: surahRows(quran, text, query)
                        case .juz: juzRows(quran, query)
                        }
                    }
                    .listStyle(.insetGrouped)
                    .listSectionSpacing(.compact)
                    .readableMargins()
                    .scrollDismissesKeyboard(.immediately)
                    .overlay {
                        if query.page == nil && count(shown, quran, text, query) == 0 {
                            ContentUnavailableView.search(text: query.text)
                        }
                    }
                }
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: tr("sixteenLineSearchHint"))
        .onSubmit(of: .search) {
            if let quran, let page = IndexQuery(search, pageCount: quran.pageCount).page { open(SixteenLinePosition(page: page)) }
        }
        .settingsPageTitle(tr("sixteenLineGoTo"), large: false)
        .sheet(item: Binding(get: { quarters.map(JuzPick.init) }, set: { quarters = $0?.juz })) { pick in
            if let quran {
                QuarterSheet(quran: quran, juz: pick.juz) { position in
                    quarters = nil
                    open(position)
                }
                .presentationDetents([.medium])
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

    private func surahs(_ text: QuranText, _ query: IndexQuery) -> [Surah] {
        text.surahs.filter {
            query.matches($0.number, [$0.englishName, $0.englishNameTranslation, $0.name, SurahNames.urdu[$0.number]])
        }
    }

    private func juzs(_ quran: SixteenLineQuran, _ query: IndexQuery) -> [Int] {
        (1...quran.juzStartPages.count).filter {
            query.matches($0, [JuzNames.english[$0 - 1], JuzNames.urdu[$0 - 1], JuzNames.arabic[$0 - 1]])
        }
    }

    private func count(_ tab: SixteenLineTab, _ quran: SixteenLineQuran, _ text: QuranText, _ query: IndexQuery) -> Int {
        tab == .surah ? surahs(text, query).count : juzs(quran, query).count
    }

    private func surahRows(_ quran: SixteenLineQuran, _ text: QuranText, _ query: IndexQuery) -> some View {
        let urdu = RafeeqCore.Settings.shared.language.rtl
        let current = quran.surahForPage(currentPage)
        return Section {
            ForEach(surahs(text, query), id: \.number) { surah in
                SixteenLineIndexRow(
                    number: surah.number,
                    title: urdu ? SurahNames.urdu[surah.number] : surah.englishName,
                    page: quran.surahStartPages[surah.number - 1],
                    current: surah.number == current
                ) { open(quran.surahStart(surah.number)) }
            }
        } footer: {
            Text(tr("sixteenLineCredit")).settingsFont(.footnote)
        }
    }

    private func juzRows(_ quran: SixteenLineQuran, _ query: IndexQuery) -> some View {
        let urdu = RafeeqCore.Settings.shared.language.rtl
        let current = quran.juzForPage(currentPage)
        return Section {
            ForEach(juzs(quran, query), id: \.self) { juz in
                SixteenLineIndexRow(
                    number: juz,
                    title: urdu ? JuzNames.urdu[juz - 1] : JuzNames.english[juz - 1],
                    page: quran.juzStartPages[juz - 1],
                    current: juz == current
                ) { quarters = juz }
            }
        } footer: {
            Text(tr("sixteenLineCredit")).settingsFont(.footnote)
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

/// The juz's start, quarter, half and three quarter marks, each with its page, as a native sheet.
private struct QuarterSheet: View {
    let quran: SixteenLineQuran
    let juz: Int
    let pick: (SixteenLinePosition) -> Void

    var body: some View {
        let urdu = RafeeqCore.Settings.shared.language.rtl
        NavigationStack {
            List {
                ForEach(JuzQuarter.allCases, id: \.self) { quarter in
                    let position = quran.juzQuarter(juz, quarter)
                    let title = switch quarter {
                    case .start: "sixteenLineJuzStart"
                    case .rub: "sixteenLineJuzRub"
                    case .nisf: "sixteenLineJuzNisf"
                    case .thalatha: "sixteenLineJuzSalasa"
                    }
                    Button { pick(position) } label: {
                        LabeledContent(tr(title), value: tr("sixteenLinePageNumber", localNumber(position.page)))
                            .settingsFont(.body)
                            .foregroundStyle(Color.primary)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("\(tr("juz")) \(localNumber(juz)) · \(urdu ? JuzNames.urdu[juz - 1] : JuzNames.english[juz - 1])")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
