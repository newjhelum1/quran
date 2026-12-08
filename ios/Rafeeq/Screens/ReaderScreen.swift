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
    @State private var reader = ReaderState.shared
    @State private var audio = QuranAudio.shared
    @State private var quran: QuranText?
    @State private var items: [ReaderItem] = []
    @State private var started = false
    @State private var fullyVisible: Set<Int> = []
    @State private var lastPlaying: String?

    var body: some View {
        VStack(spacing: 0) {
            ReaderBar(quran: quran, section: reader.section)
            if let quran {
                ScrollViewReader { scroller in
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(items) { item in
                                switch item {
                                case .header(let s):
                                    SurahHeader(surah: s) {
                                        if let first = items.lazy.compactMap({ if case .verse(let a) = $0, a.surahNumber == s.number { a } else { nil } }).first {
                                            playFrom(reader.section, first)
                                        }
                                    }
                                    .id(item.id)
                                case .verse(let a):
                                    AyahCard(ayah: a) { playFrom(reader.section, a) }
                                        .id(item.id)
                                        .onGeometryChange(for: Bool.self) { proxy in
                                            let frame = proxy.frame(in: .scrollView)
                                            guard let visible = proxy.bounds(of: .scrollView) else { return false }
                                            return frame.minY >= visible.minY && frame.maxY <= visible.maxY
                                        } action: { inside in
                                            if inside { fullyVisible.insert(a.number) } else { fullyVisible.remove(a.number) }
                                        }
                                }
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: 760)
                        .frame(maxWidth: .infinity)
                    }
                    // The player floats over the list in glass; the list keeps its room at the end.
                    .safeAreaInset(edge: .bottom, spacing: 0) { MiniPlayerSlot(place: .reader, floating: true) }
                    .onChange(of: reader.jumpTo, initial: true) { jump(scroller) }
                    .onChange(of: items.first?.id) {
                        if reader.jumpTo == nil, let first = items.first { scroller.scrollTo(first.id, anchor: .top) }
                        jump(scroller)
                    }
                    .onChange(of: audio.state.currentAyah?.number) { _, reciting in
                        // Keep the ayah being recited in view.
                        guard let reciting, RafeeqCore.Settings.shared.bool(autoScrollKey, default: true),
                              !fullyVisible.contains(reciting),
                              items.contains(where: { $0.id == "a\(reciting)" }) else { return }
                        withAnimation(Motion.easeOut(0.45)) { scroller.scrollTo("a\(reciting)", anchor: UnitPoint(x: 0.5, y: 0.12)) }
                    }
                }
            } else {
                Spinner(color: p.accent, size: 36, stroke: 3).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(p.background)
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
            }
            quran = text
            items = readerItems(text, reader.section)
        }
        .onChange(of: reader.section) {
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
        .onAppear { lastPlaying = "\(audio.state.scope)\(audio.state.scopeNumber ?? 0)" }
    }

    private func jump(_ scroller: ScrollViewProxy) {
        guard let target = reader.jumpTo, items.contains(where: { $0.id == "a\(target)" }) else { return }
        Task {
            // Once the list is laid out.
            try? await Task.sleep(for: .milliseconds(60))
            withAnimation(Motion.easeOut(0.4)) { scroller.scrollTo("a\(target)", anchor: .top) }
            reader.jumpTo = nil
        }
    }
}

/// Title (tap to choose another surah or juz), the juz as subtitle, and the ayah and settings actions.
private struct ReaderBar: View {
    let quran: QuranText?
    let section: QuranSection
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        let title: String, subtitle: String
        switch section {
        case .surah(let n):
            title = "\(localNumber(n)). " + (urdu ? SurahNames.urdu[n] : quran?.surah(n).englishName ?? "")
            subtitle = quran?.surah(n).ayahs.first.map { "\(tr("juz")) \(localNumber($0.juz))" } ?? tr("quran")
        case .juz(let n):
            title = urdu ? "\(tr("juz")) \(localNumber(n)) • \(JuzNames.urdu[n - 1])" : "Juz \(n)"
            subtitle = tr("quran")
        }
        let isJuz = if case .juz = section { true } else { false }
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                BackArrow { nav.pop() }.frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 0) {
                    Txt(title, 17, p.title, .bold, lines: 1)
                    Txt(subtitle, 12, p.subtitle, lines: 1)
                }
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .pressable { nav.push(.quranSectionPicker(juz: isJuz, audio: false)) }
                Icon(.numberedList, p.title, 24).frame(width: 48, height: 48).pressable(scale: 0.9) { nav.push(.quranAyahPicker(audio: false)) }
                Icon(.tune, p.title, 24).frame(width: 48, height: 48).pressable(scale: 0.9) { nav.push(.quranSettings) }
            }
            .frame(height: 56)
            Rectangle().fill(p.divider).frame(height: 1)
        }
        .background(p.background)
    }
}

/// Makkah or Madinah, the meaning and the name, and Play.
private struct SurahHeader: View {
    let surah: Surah
    let play: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        let makki = surah.revelationType.lowercased().contains("meccan")
        VStack(spacing: 0) {
            SceneArtwork(scene: makki ? .makkah : .madinah).frame(height: 150)
            Txt(urdu ? SurahNames.urduMeanings[surah.number] : surah.englishNameTranslation, 14, p.subtitle, align: .center)
                .padding(.top, 12)
            Txt(urdu ? SurahNames.urdu[surah.number] : surah.englishName, 24, p.title, .bold, align: .center)
                .padding(.top, 2)
            HStack(spacing: 8) {
                Icon(.playCircle, p.title, 22)
                Txt(tr("playAudio"), 14, p.title, .semibold)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(p.card, in: Capsule())
            .pressable(scale: 0.95, play)
            .padding(.top, 12)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 28)
    }
}

private struct AyahCard: View {
    let ayah: Ayah
    let play: () -> Void
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var audio = QuranAudio.shared
    @State private var cache = TranslationCache.shared

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let view = settings.quranView
        let urdu = language.rtl
        let state = audio.state
        // The ayah being recited is lit, and tapping it pauses.
        let current = state.currentAyah?.number == ayah.number
        let pausable = current && state.isPlaying
        // On the ayah already chosen, play and pause carry on where it was.
        let tap = current && !state.isComplete ? { audio.togglePlayPause() } : play
        let ink = current ? p.background : p.title
        let translationInk = current ? p.card : p.title
        let edition = view.translationEditionId
        let key = TranslationCache.key(ayah.surahNumber, edition)
        let reference = urdu ? "القرآن \(localNumber(ayah.surahNumber)):\(localNumber(ayah.numberInSurah))" : "\(ayah.surahNumber):\(ayah.numberInSurah)"

        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Txt(reference, 15, ink, .bold)
                QuranArabic(ayah: ayah, size: view.arabicFontSize, color: ink)
                if view.showTranslation {
                    if let value = cache.texts[key]?[ayah.number], !value.isEmpty {
                        TranslationText(text: value, edition: edition, size: view.translationFontSize, color: translationInk)
                    } else if !cache.failed.contains(key) {
                        Rectangle().fill(p.card.opacity(0.25)).frame(height: 2)
                    }
                }
            }
            .padding(12)
            Rectangle().fill(p.card.opacity(0.25)).frame(height: 1)
            HStack(spacing: 0) {
                Icon(pausable ? .cupertinoPause : .cupertinoPlay, ink, 22).frame(width: 48, height: 48).pressable(scale: 0.85, tap)
                BookmarkButton(bookmarked: settings.isBookmarked(surah: ayah.surahNumber, ayah: ayah.numberInSurah), tint: ink) {
                    settings.toggleBookmark(surah: ayah.surahNumber, ayah: ayah.numberInSurah)
                }
                Icon(.cupertinoShare, ink, 22).frame(width: 48, height: 48).pressable(scale: 0.85) {
                    nav.push(.ayahPicture(surah: ayah.surahNumber, ayah: ayah.numberInSurah, asma: nil, nabi: false))
                }
                Spacer()
                if current {
                    Txt(tr(state.isPlaying ? "playing" : "paused"), 12, p.card, .semibold)
                        .id(state.isPlaying)
                        .transition(.opacity)
                        .padding(.trailing, 10)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
        }
        .background(current ? p.highlight : p.card, in: RoundedRectangle(cornerRadius: 12))
        .animation(Motion.easeOut(0.22), value: current)
        .contentShape(Rectangle())
        .pressable(scale: 0.99, tap)
        .padding(.bottom, 14)
        .task(id: view.showTranslation ? key : "") {
            if view.showTranslation { await cache.load(ayah.surahNumber, edition) }
        }
    }
}

/// Fills with a pop when an ayah is bookmarked.
private struct BookmarkButton: View {
    let bookmarked: Bool
    let tint: Color
    let action: () -> Void
    @State private var pop: CGFloat = 1

    var body: some View {
        Icon(bookmarked ? .cupertinoBookmarkFill : .cupertinoBookmark, tint, 22)
            .scaleEffect(pop)
            .frame(width: 48, height: 48)
            .pressable(scale: 0.85) {
                let adding = !bookmarked
                action()
                if adding {
                    pop = 0.6
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) { pop = 1 }
                }
            }
    }
}

// ---------- Pickers ----------

/// Choose a surah or a juz for the open reader, or, with [audio], for the recitation.
struct QuranSectionPickerScreen: View {
    let juz: Bool
    let audio: Bool
    @Environment(Navigator.self) private var nav
    @State private var quran: QuranText?

    var body: some View {
        let playing = QuranAudio.shared.state
        let current: QuranSection? = !audio ? ReaderState.shared.section
            : playing.scopeNumber.map { playing.scope == .juz ? .juz($0) : .surah($0) }
        PushedScreen(title: juz ? "Choose Juz" : "Choose Surah") {
            if juz {
                ForEach(1...30, id: \.self) { n in
                    PickerTile(title: "Juz \(n)", selected: current == .juz(n)) { choose(.juz(n)) }
                }
            } else {
                ForEach(quran?.surahs ?? [], id: \.number) { s in
                    PickerTile(title: "\(s.number) - \(s.englishName)", selected: current == .surah(s.number)) { choose(.surah(s.number)) }
                }
            }
        }
        .task { quran = try? await AppData.shared.quran() }
    }

    private func choose(_ section: QuranSection) {
        if audio {
            Task {
                switch section {
                case .juz(let n): await QuranAudio.shared.playJuz(n)
                case .surah(let n): await QuranAudio.shared.playSurah(n)
                }
            }
        } else {
            ReaderState.shared.section = section
        }
        nav.pop()
    }
}

/// Jump to an ayah of the open section. While the reader is playing it plays on from
/// there; with [audio], from Ayah Focus, it moves the recitation to the ayah.
struct QuranAyahPickerScreen: View {
    let audio: Bool
    @Environment(Navigator.self) private var nav
    @State private var quran: QuranText?

    var body: some View {
        let section = ReaderState.shared.section
        let player = QuranAudio.shared
        let ayahs: [Ayah] = if audio {
            player.state.ayahs
        } else if let quran {
            switch section {
            case .surah(let n): quran.surah(n).ayahs
            case .juz(let n): quran.juz(n)
            }
        } else {
            []
        }
        let many = Set(ayahs.map(\.surahNumber)).count > 1
        PushedScreen(title: tr("jumpToAyah")) {
            ForEach(ayahs, id: \.number) { ayah in
                let title = many ? "\(quran?.surah(ayah.surahNumber).englishName ?? "") - Ayah \(ayah.numberInSurah)" : "Ayah \(ayah.numberInSurah)"
                PickerTile(title: title, selected: audio && ayah.number == player.state.currentAyah?.number) {
                    if audio {
                        player.jumpTo(globalAyah: ayah.number)
                    } else {
                        ReaderState.shared.jumpTo = ayah.number
                        if player.state.isPlaying { playFrom(section, ayah) }
                    }
                    nav.pop()
                }
            }
        }
        .task { quran = try? await AppData.shared.quran() }
    }
}

// ---------- Ayah focus and reciters ----------

/// The ayah being recited, large, with its translation.
struct AyahFocusScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var audio = QuranAudio.shared
    @State private var cache = TranslationCache.shared

    var body: some View {
        let state = audio.state
        let view = RafeeqCore.Settings.shared.quranView
        let urdu = language.rtl
        let ayah = state.currentAyah
        let juz = state.scope == .juz ? state.scopeNumber : nil
        let title: String = if juz != nil {
            playingTitle(state)
        } else if let surah = state.surahNumber, !state.surahName.isEmpty {
            "\(localNumber(surah)). \(urdu ? SurahNames.urdu[surah] : state.surahName)"
        } else {
            tr("quran")
        }
        let subtitle: String = if let ayah, !state.ayahs.isEmpty {
            juz != nil ? "\(localNumber(state.currentIndex + 1))/\(localNumber(state.ayahs.count))"
                : "\(localNumber(ayah.numberInSurah))/\(localNumber(state.ayahs.count))"
        } else {
            tr("noAyahPlaying")
        }
        VStack(spacing: 0) {
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    BackArrow { nav.pop() }.frame(width: 56, height: 56)
                    VStack(alignment: .leading, spacing: 0) {
                        Txt(title, 17, p.title, .bold, lines: 1)
                        Txt(subtitle, 12, p.subtitle, lines: 1)
                    }
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .pressable { if state.scopeNumber != nil { nav.push(.quranSectionPicker(juz: juz != nil, audio: true)) } }
                    Icon(.numberedList, p.title, 24).frame(width: 48, height: 48).pressable(scale: 0.9) {
                        if !state.ayahs.isEmpty { nav.push(.quranAyahPicker(audio: true)) }
                    }
                    Icon(.tune, p.title, 24).frame(width: 48, height: 48).pressable(scale: 0.9) { nav.push(.quranSettings) }
                }
                .frame(height: 56)
            }
            .background(p.card)
            ZStack(alignment: .top) {
                if let ayah {
                    let edition = view.translationEditionId
                    let key = TranslationCache.key(ayah.surahNumber, edition)
                    // Each ayah rises in as the recitation reaches it.
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            QuranArabic(ayah: ayah, size: view.arabicFontSize + 8, color: p.title)
                            if view.showTranslation, let value = cache.texts[key]?[ayah.number] {
                                TranslationText(text: value, edition: edition, size: view.translationFontSize + 4, color: p.subtitle)
                            }
                        }
                        .padding(12)
                        .frame(maxWidth: 760)
                        .frame(maxWidth: .infinity)
                    }
                    .id(ayah.number)
                    .transition(still ? .opacity : .asymmetric(
                        insertion: .offset(y: 40).combined(with: .opacity),
                        removal: .offset(y: -40).combined(with: .opacity)
                    ))
                    .task(id: view.showTranslation ? key : "") {
                        if view.showTranslation { await cache.load(ayah.surahNumber, edition) }
                    }
                } else {
                    Txt(tr("noQuranAudioPlaying"), 15, p.subtitle).frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(Motion.easeOut(0.32), value: ayah?.number)
            // The player floats in glass; the ayah scrolls up behind it.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if !state.ayahs.isEmpty { ExpandedPlayer() }
            }
        }
        .background(p.card)
    }
}

/// The ayah reciters; choosing one carries on from the same ayah.
struct ChooseReciterScreen: View {
    @Environment(\.appLanguage) private var language
    @State private var audio = QuranAudio.shared

    var body: some View {
        PushedScreen(title: tr("chooseReciter")) {
            ForEach(Reciter.allCases, id: \.self) { reciter in
                ReciterTile(reciter: reciter, selected: reciter == audio.selectedReciter) {
                    Task { await audio.chooseReciter(reciter) }
                }
            }
        }
    }
}

/// A reciter to choose: photo, name in the app's language and in Arabic, and a tick on the chosen one.
private struct ReciterTile: View {
    let reciter: Reciter
    let selected: Bool
    let action: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        HStack(spacing: 12) {
            ReciterPhoto(reciter: reciter, size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Txt(language.rtl ? reciter.nativeName : reciter.englishName, 15, selected ? p.selectedTitle : p.title, .semibold, lines: 1)
                if !language.rtl {
                    Txt(reciter.nativeName, 13, selected ? p.selectedSubtitle : p.subtitle, family: .urdu, lines: 1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if selected {
                Icon(.checkMark, p.selectedCard, 14)
                    .frame(width: 22, height: 22)
                    .background(p.selectedTitle, in: Circle())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(selected ? p.selectedCard : p.card, in: RoundedRectangle(cornerRadius: 12))
        .contentShape(Rectangle())
        .pressable(action)
    }
}
