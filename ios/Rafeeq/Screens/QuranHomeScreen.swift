import RafeeqCore
import SwiftUI

/// The Qur'an tab: surahs, juz and bookmarks.
struct QuranHomeScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @State private var quran: QuranText?
    @State private var failed = false
    @State private var searching = false
    @State private var query = ""
    @State private var page = 0
    /// The tab's room at the bottom (the tab bar, and the mini player while it shows).
    @State private var bottomRoom: CGFloat = 0
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 0) {
            // App bar: the title, or the search field while searching.
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    BackArrow { nav.tab = .home }
                    ZStack(alignment: .leading) {
                        if searching {
                            TextField("", text: $query, prompt: Text(tr("searchQuranHint")).foregroundStyle(p.subtitle))
                                .font(AppFont.sans(16))
                                .foregroundStyle(p.title)
                                .focused($focused)
                                .submitLabel(.search)
                                .autocorrectionDisabled()
                                .onAppear { focused = true }
                                .transition(.opacity)
                        } else {
                            Txt(tr("quran"), 18, p.title, .semibold, lines: 1).transition(.opacity)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .animation(.easeInOut(duration: 0.15), value: searching)
                    Icon(searching ? .close : .search, p.title, 23)
                        .frame(width: 48, height: 48)
                        .pressable(scale: 0.9) {
                            searching.toggle()
                            if !searching { query = "" }
                        }
                        .padding(.trailing, 2)
                }
                .frame(height: 56)
                if !searching {
                    Tabs(labels: [tr("surah"), tr("juz"), tr("bookmarks")], selected: page) { i in withAnimation { page = i } }
                }
                Rectangle().fill(p.divider).frame(height: 1)
                CountdownStrip()
            }
            .background(p.background)

            if let quran {
                if searching {
                    SurahList(quran: quran, query: query)
                } else {
                    // The pages run under the tab bar, so the lists scroll behind its glass;
                    // each list still gets the bar's room at its end from the safe area.
                    TabView(selection: $page) {
                        SurahList(quran: quran, query: "").tag(0)
                        JuzList().tag(1)
                        BookmarksList(quran: quran).tag(2)
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                    .environment(\.bottomRoom, bottomRoom)
                    .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { bottomRoom = $0 }
                    .ignoresSafeArea(edges: .bottom)
                }
            } else if failed {
                Txt(tr("errorLoadingQuranData"), 14, p.title).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Spinner(color: p.accent, size: 36, stroke: 3).frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(p.background)
        .task {
            if quran == nil {
                do { quran = try await AppData.shared.quran() } catch { failed = true }
            }
        }
    }
}

/// Two digits: "07", "۰۷".
@MainActor private func index(_ n: Int) -> String { (n < 10 ? localNumber(0) : "") + localNumber(n) }

private struct SurahList: View {
    let quran: QuranText
    let query: String
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        let surahs = q.isEmpty ? quran.surahs : quran.surahs.filter {
            String($0.number) == q || $0.name.contains(q) || $0.englishName.lowercased().contains(q)
                || $0.englishNameTranslation.lowercased().contains(q) || SurahNames.urdu[$0.number].contains(q)
        }
        IndexList {
            ForEach(surahs, id: \.number) { surah in
                IndexCard(
                    index: index(surah.number),
                    title: urdu ? SurahNames.urdu[surah.number] : surah.englishName,
                    subtitle: urdu ? SurahNames.urduMeanings[surah.number] : surah.englishNameTranslation,
                    open: { nav.push(.quranReader(surah: surah.number, ayah: nil, juz: nil)) },
                    playback: Playback(scope: .surah, number: surah.number) {
                        nav.push(.quranReader(surah: surah.number, ayah: nil, juz: nil))
                        Task { await QuranAudio.shared.playSurah(surah.number) }
                    }
                )
            }
        }
    }
}

private struct JuzList: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        IndexList {
            ForEach(1...30, id: \.self) { juz in
                IndexCard(
                    index: index(juz),
                    title: urdu ? JuzNames.urdu[juz - 1] : JuzNames.english[juz - 1],
                    subtitle: urdu ? JuzNames.urduOrdinal[juz - 1] : "Juz \(juz)",
                    open: { nav.push(.quranReader(surah: nil, ayah: nil, juz: juz)) },
                    playback: Playback(scope: .juz, number: juz) {
                        nav.push(.quranReader(surah: nil, ayah: nil, juz: juz))
                        Task { await QuranAudio.shared.playJuz(juz) }
                    }
                )
            }
        }
    }
}

extension EnvironmentValues {
    /// The Qur'an tab's room at the bottom, for its pages, which run under the tab bar.
    @Entry var bottomRoom: CGFloat = 0
}

private struct IndexList<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var audio = QuranAudio.shared
    @Environment(\.bottomRoom) private var bottomRoom
    /// The room the page itself is given (the tab bar's, from UIKit). The mini player's is
    /// lost on the way into the pages, so the list adds what is missing.
    @State private var ownRoom: CGFloat = 0

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8, content: content)
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, tabBottomPadding + max(0, bottomRoom - ownRoom))
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.immediately)
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { ownRoom = $0 }
    }
}

/// A row's surah or juz, and what its play button starts when it is not the one playing.
private struct Playback {
    let scope: PlaybackScope
    let number: Int
    let start: () -> Void
}

/// A surah or juz row: number, name, meaning, and the play button.
private struct IndexCard: View {
    let index: String
    let title: String
    let subtitle: String
    let open: () -> Void
    let playback: Playback
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 0) {
            Txt(index, 16, p.accent, .semibold, tabular: true)
                .environment(\.layoutDirection, .leftToRight)
                .frame(width: 32, alignment: .leading)
            VStack(alignment: .leading, spacing: 3) {
                Txt(title, 16, p.title, .semibold, lines: 1)
                Txt(subtitle, 14, p.subtitle, lines: 1)
            }
            .padding(.leading, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            PlayAction(playback: playback).padding(.leading, 12)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .card(p.card)
        .pressable(open)
    }
}

/// Bookmarked ayahs in mushaf order.
private struct BookmarksList: View {
    let quran: QuranText
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        let settings = RafeeqCore.Settings.shared
        let marks: [(Surah, Ayah)] = settings.bookmarks
            .compactMap { b -> (Surah, Ayah)? in
                guard b.surah >= 1, b.surah <= quran.surahs.count else { return nil }
                let s = quran.surah(b.surah)
                return s.ayahs.first { $0.numberInSurah == b.ayah }.map { (s, $0) }
            }
            .sorted { ($0.0.number, $0.1.numberInSurah) < ($1.0.number, $1.1.numberInSurah) }
        if marks.isEmpty {
            VStack(spacing: 0) {
                Icon(.bookmarkBorder, p.subtitle.opacity(0.6), 48)
                Txt(tr("noBookmarksYet"), 17, p.title, .semibold, align: .center).padding(.top, 16)
                Txt(tr("bookmarkAyahsPrompt"), 14, p.subtitle, align: .center).padding(.top, 6)
            }
            .padding(32)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            IndexList {
                ForEach(marks, id: \.1.number) { surah, ayah in
                    VStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 0) {
                            (Text(urdu ? SurahNames.urdu[surah.number] : surah.englishName).foregroundColor(p.title)
                                + Text("  ·  " + tr("ayahNumber", localNumber(ayah.numberInSurah))).foregroundColor(p.subtitle))
                                .font(urdu ? AppFont.urdu(15) : AppFont.sans(15))
                                .lineLimit(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Icon(.bookmark, p.accent, 22)
                                .frame(width: 48, height: 48)
                                .pressable(scale: 0.85) { settings.toggleBookmark(surah: surah.number, ayah: ayah.numberInSurah) }
                        }
                        QuranArabic(ayah: ayah, size: 22, color: p.title, lines: 2).padding(.trailing, 8)
                    }
                    .padding(.leading, 12)
                    .padding(.top, 6)
                    .padding(.trailing, 4)
                    .padding(.bottom, 12)
                    .card(p.card)
                    .pressable { nav.push(.quranReader(surah: surah.number, ayah: ayah.numberInSurah, juz: nil)) }
                }
            }
        }
    }
}

/// The card's play button. On the surah or juz playing it pauses and resumes, shows
/// a wave while reciting, and offers the next one once it has ended.
private struct PlayAction: View {
    let playback: Playback
    @State private var audio = QuranAudio.shared
    @Environment(\.palette) private var p

    var body: some View {
        let state = audio.state
        let active = state.isVisible && state.scope == playback.scope && state.scopeNumber == playback.number
        let showNext = active && state.isComplete && state.canPlayNextSelection
        let look = showNext ? 3 : active && (state.isLoading || state.isBuffering) ? 2 : active && state.isPlaying ? 1 : 0
        ZStack {
            switch look {
            case 3:
                VStack(spacing: 0) {
                    Icon(.skipNext, p.title, 19)
                    Txt("Next", 10, p.title, .semibold, family: .sans, lines: 1)
                }
                .transition(.scale(scale: 0.5).combined(with: .opacity))
            case 2: Spinner(color: p.accent, size: 18, stroke: 1.8).transition(.opacity)
            case 1: PlayingWave(color: p.accent).transition(.scale(scale: 0.5).combined(with: .opacity))
            default: Icon(.play, p.accent.opacity(0.75), 26).transition(.scale(scale: 0.5).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: look)
        .frame(width: 48, height: 48)
        .contentShape(Rectangle())
        .pressable(scale: 0.85) {
            if !active {
                playback.start()
            } else if showNext {
                Task { await audio.playAdjacent(1) }
            } else {
                audio.togglePlayPause()
            }
        }
    }
}
