import RafeeqCore
import SwiftUI

/// A surah or a juz.
enum QuranSection: Hashable { case surah(Int), juz(Int) }

/// What the open reader shows. The section and ayah pickers change it and go back.
@MainActor @Observable
final class ReaderState {
    static let shared = ReaderState()
    var section = QuranSection.surah(1)
    /// A global ayah number to scroll to, consumed by the reader.
    var jumpTo: Int?
    /// The ayah opened from elsewhere (the ayah of the day, search), lit for a moment once in view.
    var lit: Int?
}

/// On unless turned off, as the Android app's isQuranAutoScrollEnabled.
private let autoScrollKey = "isQuranAutoScrollEnabled"

let rtlLanguages: Set<String> = ["ar", "ur", "fa", "he", "ps", "sd", "ug", "dv", "ku", "yi"]

/// Translations per surah, loaded once per edition and kept while the app runs.
@MainActor @Observable
final class TranslationCache {
    static let shared = TranslationCache()
    private(set) var texts: [String: [Int: String]] = [:]
    private(set) var failed: Set<String> = []
    @ObservationIgnored private var loading: Set<String> = []

    static func key(_ surah: Int, _ edition: String) -> String { "\(surah)/\(edition)" }

    func load(_ surah: Int, _ edition: String) async {
        let key = Self.key(surah, edition)
        guard texts[key] == nil, !loading.contains(key) else { return }
        loading.insert(key)
        defer { loading.remove(key) }
        do {
            let quran = try await AppData.shared.quran()
            texts[key] = try await AppData.shared.editions.surah(surah, edition, quran: quran)
            failed.remove(key)
        } catch {
            failed.insert(key)
        }
    }
}

/// The IndoPak text of every ayah, built once from the 16 line mushaf.
@MainActor @Observable
final class IndoPakStore {
    static let shared = IndoPakStore()
    private(set) var text: [Int: String]?

    func load() async {
        guard text == nil else { return }
        text = try? await AppData.shared.indoPakText()
    }
}

/// An ayah in the IndoPak script South Asia reads from print. Until the IndoPak text has
/// loaded (a moment, once), the Uthmani stands in.
struct QuranArabic: View {
    let ayah: Ayah
    let size: CGFloat
    let color: Color
    var lines: Int?
    @State private var store = IndoPakStore.shared

    /// AlQuran Neo draws smaller than PDMS Saleem at the same size; this evens them out.
    private static let scale: CGFloat = 1.08

    var body: some View {
        let text = store.text?[ayah.surahNumber * 1000 + ayah.numberInSurah] ?? ayah.withoutBismillah
        let size = size * Self.scale
        Text(verbatim: text)
            .font(AppFont.indopak(size))
            .foregroundStyle(color)
            .lineSpacing(size * 0.45)
            .lineLimit(lines)
            // In a right-to-left layout, leading is the right-hand edge.
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, .rightToLeft)
            .task { await store.load() }
    }
}

/// A translation, in its language's direction and font.
struct TranslationText: View {
    let text: String
    let edition: String
    let size: CGFloat
    let color: Color

    var body: some View {
        let language = edition.split(separator: ".").first.map { $0.lowercased() } ?? ""
        let urdu = language == "ur"
        Text(verbatim: text)
            .font(urdu ? AppFont.urdu(size) : AppFont.sans(size))
            .foregroundStyle(color)
            .lineSpacing(urdu ? size * 0.3 : size * 0.35)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, rtlLanguages.contains(language) ? .rightToLeft : .leftToRight)
    }
}

private enum ReaderItem: Identifiable {
    case header(Surah)
    case verse(Ayah)

    var id: String {
        switch self {
        case .header(let s): "h\(s.number)"
        case .verse(let a): "a\(a.number)"
        }
    }
}

private func readerItems(_ quran: QuranText, _ section: QuranSection) -> [ReaderItem] {
    switch section {
    case .surah(let n):
        let s = quran.surah(n)
        return [.header(s)] + s.ayahs.map { .verse($0) }
    case .juz(let n):
        var items: [ReaderItem] = []
        var previous: Int?
        for ayah in quran.juz(n) {
            if ayah.surahNumber != previous {
                items.append(.header(quran.surah(ayah.surahNumber)))
                previous = ayah.surahNumber
            }
            items.append(.verse(ayah))
        }
        return items
    }
}

/// The Quran reader: a surah or juz, ayah by ayah, with its translation.
struct ReaderScreen: View {
    let surah: Int?
    let ayah: Int?
    let juz: Int?
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var reader = ReaderState.shared
    @State private var audio = QuranAudio.shared
    @State private var quran: QuranText?
    @State private var items: [ReaderItem] = []
    @State private var started = false
    @State private var fullyVisible: Set<Int> = []
    @State private var lastPlaying: String?
    @State private var sheet: ReaderSheet?
    /// Whether the reader keeps the ayah being recited in view. Scrolling away stops it;
    /// Follow Along, playing from the page or jumping to an ayah starts it again.
    @State private var following = true
    /// Where each laid out ayah sits against the follow line.
    @State private var placements: [Int: RecitingPlacement] = [:]

    /// Where the ayah being recited sits; one never laid out is judged by the ayahs in view.
    private var placement: RecitingPlacement {
        guard let reciting = audio.state.currentAyah?.number else { return .aligned }
        if let known = placements[reciting] { return known }
        return reciting < (fullyVisible.min() ?? .max) ? .above : .below
    }

    var body: some View {
        VStack(spacing: 0) {
            if quran != nil {
                ScrollViewReader { scroller in
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(items) { item in
                                switch item {
                                case .header(let s):
                                    SurahHeader(surah: s, ayahs: s.ayahs.count) {
                                        if let first = items.lazy.compactMap({ if case .verse(let a) = $0, a.surahNumber == s.number { a } else { nil } }).first {
                                            following = true
                                            playFrom(reader.section, first)
                                        }
                                    }
                                    .id(item.id)
                                case .verse(let a):
                                    AyahCard(ayah: a) {
                                        following = true
                                        Insights.shared.touch()
                                        playFrom(reader.section, a)
                                    }
                                        .id(item.id)
                                        .onGeometryChange(for: Bool.self) { proxy in
                                            let frame = proxy.frame(in: .scrollView)
                                            guard let visible = proxy.bounds(of: .scrollView) else { return false }
                                            return frame.minY >= visible.minY && frame.maxY <= visible.maxY
                                        } action: { inside in
                                            if inside { fullyVisible.insert(a.number) } else { fullyVisible.remove(a.number) }
                                        }
                                        .onGeometryChange(for: RecitingPlacement.self) { proxy in
                                            guard let visible = proxy.bounds(of: .scrollView) else { return .below }
                                            return RecitingPlacement.of(proxy.frame(in: .scrollView), in: visible)
                                        } action: { where_ in
                                            placements[a.number] = where_
                                        }
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: ReadableWidth.reading)
                        .frame(maxWidth: .infinity)
                    }
                    .modifier(UserScrollWatch {
                        // Let go where the recitation is: follow it again; anywhere else: stay.
                        following = placement == .aligned
                    })
                    .overlay(alignment: .bottom) {
                        if !following, let reciting = audio.state.currentAyah?.number, !audio.state.isComplete,
                           items.contains(where: { $0.id == "a\(reciting)" }) {
                            FollowAlongButton(up: placement == .above) {
                                following = true
                                withAnimation(.smooth(duration: 0.6)) {
                                    scroller.scrollTo("a\(reciting)", anchor: UnitPoint(x: 0.5, y: RecitingPlacement.line))
                                }
                            }
                            .padding(.bottom, 12)
                            .transition(.move(edge: .bottom).combined(with: .opacity).combined(with: .scale(scale: 0.9)))
                        }
                    }
                    .animation(.smooth(duration: 0.35), value: following)
                    // The player floats over the list in glass; the list keeps its room at the end.
                    .safeAreaInset(edge: .bottom, spacing: 0) { MiniPlayerSlot(place: .reader, floating: true) }
                    .onChange(of: reader.jumpTo, initial: true) { jump(scroller) }
                    .onChange(of: items.first?.id) {
                        if reader.jumpTo == nil, let first = items.first { scroller.scrollTo(first.id, anchor: .top) }
                        jump(scroller)
                    }
                    .onChange(of: audio.state.currentAyah?.number) { _, reciting in
                        // Keep the ayah being recited in view, unless the reader has scrolled away.
                        guard let reciting, following, RafeeqCore.Settings.shared.bool(autoScrollKey, default: true),
                              !fullyVisible.contains(reciting),
                              items.contains(where: { $0.id == "a\(reciting)" }) else { return }
                        withAnimation(.smooth(duration: 0.6)) { scroller.scrollTo("a\(reciting)", anchor: UnitPoint(x: 0.5, y: RecitingPlacement.line)) }
                    }
                }
            } else {
                ProgressView().controlSize(.large).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(p.background)
        .navigationBarTitleDisplayMode(.inline)
        .macTitle(ReaderTitle.title(quran, reader.section, urdu: language.rtl))
        .toolbar {
            ToolbarItem(placement: .principal) {
                ReaderTitle(quran: quran, section: reader.section) { sheet = .section }
            }
            ToolbarItem(placement: .topBarTrailing) {
                ReaderMenu(section: reader.section) { sheet = $0 }
            }
        }
        .sheet(item: $sheet) { which in
            ReaderSheetFrame {
                switch which {
                case .section:
                    let isJuz = if case .juz = reader.section { true } else { false }
                    QuranSectionPickerScreen(juz: isJuz, audio: false)
                case .surah: QuranSectionPickerScreen(juz: false, audio: false)
                case .juz: QuranSectionPickerScreen(juz: true, audio: false)
                case .ayah: QuranAyahPickerScreen(audio: false)
                case .settings: QuranSettingsScreen()
                case .translation: TranslationPickerScreen(forPicture: false)
                case .reciter: ChooseReciterScreen()
                }
            }
        }
        .task {
            if !started {
                // Opening the route sets the section and the ayah to show first.
                started = true
                reader.section = juz.map { .juz($0) } ?? .surah(surah ?? 1)
                reader.jumpTo = nil
            }
            guard let text = try? await AppData.shared.quran() else { return }
            if quran == nil, let surah, let ayah {
                reader.jumpTo = text.surah(surah).ayahs.first { $0.numberInSurah == ayah }?.number
                reader.lit = reader.jumpTo
            }
            quran = text
            items = readerItems(text, reader.section)
        }
        .onChange(of: reader.section) {
            placements = [:]
            if let quran { items = readerItems(quran, reader.section) }
        }
        .onChange(of: "\(audio.state.scope)\(audio.state.scopeNumber ?? 0)") { _, playing in
            // The reader follows the recitation into the next surah or juz.
            defer { lastPlaying = playing }
            guard lastPlaying != nil, let number = audio.state.scopeNumber else { return }
            let next: QuranSection = audio.state.scope == .juz ? .juz(number) : .surah(number)
            if next != reader.section {
                reader.jumpTo = audio.state.currentAyah?.number
                reader.section = next
            }
        }
        // Insights counts reading while the reader is on screen and in use.
        .onAppear { Insights.shared.readerShown(true) }
        .onDisappear { Insights.shared.readerShown(false) }
        .onAppear { lastPlaying = "\(audio.state.scope)\(audio.state.scopeNumber ?? 0)" }
    }

    private func jump(_ scroller: ScrollViewProxy) {
        guard let target = reader.jumpTo, items.contains(where: { $0.id == "a\(target)" }) else { return }
        following = true
        Task {
            // Once the list is laid out.
            try? await Task.sleep(for: .milliseconds(60))
            // An ayah opened from elsewhere sits in the middle, easy to find.
            let opened = reader.lit == target
            withAnimation(.smooth(duration: opened ? 0.6 : 0.45)) { scroller.scrollTo("a\(target)", anchor: opened ? .center : .top) }
            reader.jumpTo = nil
            if opened {
                try? await Task.sleep(for: .milliseconds(1500))
                if reader.lit == target { reader.lit = nil }
            }
        }
    }
}
