import RafeeqCore
import SwiftUI

/// One thing Home's search found, as a native row: a screen or setting, a prayer and its time
/// today, a surah, a juz, one of the names, or an ayah with the match marked.
struct HomeHitRow: View {
    let hit: Hit
    let query: String
    let quran: QuranText?
    let texts: QuranSearch.Texts?
    let go: SearchGo
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        switch hit {
        case .feature(let entry):
            HomeHitButton(icon: entry.icon, title: entry.title.get, subtitle: entry.place.get) { entry.go(go) }
        case .prayer(let kind):
            HomePrayerHitRow(kind: kind, go: go)
        case .surah(let s, let why):
            HomeHitButton(
                icon: .quranSolid,
                title: "\(localNumber(s.number)). \(urdu ? SurahNames.urdu[s.number] : s.englishName)",
                subtitle: [why?.get, urdu ? nil : s.englishNameTranslation, "\(localNumber(s.ayahs.count)) \(urdu ? "آیات" : "ayahs")"].compactMap { $0 }.joined(separator: " · ")
            ) { go.push(.quranReader(surah: s.number, ayah: nil, juz: nil)) }
        case .juz(let n):
            HomeHitButton(icon: .quranBookSolid, title: "\(urdu ? "پارہ" : "Juz") \(localNumber(n))", subtitle: urdu ? JuzNames.urdu[n - 1] : (n - 1 < JuzNames.english.count ? JuzNames.english[n - 1] : "")) {
                go.push(.quranReader(surah: nil, ayah: nil, juz: n))
            }
        case .quranAyah(let index, let where_):
            if let quran, index < quran.ayahs.count {
                let ayah = quran.ayahs[index]
                let surah = quran.surah(ayah.surahNumber)
                let name = urdu ? SurahNames.urdu[surah.number] : surah.englishName
                let ref = "\(name) \(localNumber(surah.number)):\(localNumber(ayah.numberInSurah))"
                // The card says what the numbers found: which surah, juz or place in the Quran.
                let place: String = switch where_ {
                case .surah:
                    urdu ? "\(name) · سورت \(localNumber(surah.number))، آیت \(localNumber(ayah.numberInSurah))"
                        : "\(name) · Surah \(surah.number), Ayah \(ayah.numberInSurah)"
                case .juz(let juz, let at):
                    urdu ? "پارہ \(localNumber(juz))، آیت \(localNumber(at)) · \(ref)" : "Juz \(juz), Ayah \(at) · \(ref)"
                case .quran(let n):
                    urdu ? "قرآن کی آیت \(localNumber(n)) · \(ref)" : "Ayah \(n) of the Quran · \(ref)"
                }
                let field: QuranSearch.Field = urdu ? .urdu : .english
                let translation = texts?.original[field].flatMap { index < $0.count ? $0[index] : nil }
                HomeVerseRow(
                    place: place, arabic: ayah.text, arabicQuery: "",
                    translation: translation.map { HomeVerseTranslation(text: $0, rtl: urdu, transliteration: false) },
                    query: ""
                ) { go.push(.quranReader(surah: surah.number, ayah: ayah.numberInSurah, juz: nil)) }
            }
        case .name(let n):
            HomeHitButton(icon: n.nabi ? .muhammadSolid : .allahSolid, title: n.transliteration, subtitle: n.meaning(urdu: urdu), trailing: localNumber(n.number)) {
                go.push(.asmaDetail(refs: [n.ref], index: 0))
            }
        case .verse(let index, let field):
            if let quran, index < quran.ayahs.count {
                let ayah = quran.ayahs[index]
                let surah = quran.surah(ayah.surahNumber)
                // An Arabic match shows the translation in the app's language for context.
                let shown: QuranSearch.Field = field == .arabic ? (urdu ? .urdu : .english) : field
                let other = texts?.original[shown].flatMap { index < $0.count ? $0[index] : nil }
                HomeVerseRow(
                    place: "\(urdu ? SurahNames.urdu[surah.number] : surah.englishName) \(localNumber(surah.number)):\(localNumber(ayah.numberInSurah))",
                    arabic: ayah.text,
                    arabicQuery: field == .arabic ? query : "",
                    translation: other.map { HomeVerseTranslation(text: $0, rtl: shown == .urdu, transliteration: shown == .transliteration) },
                    query: query
                ) { go.push(.quranReader(surah: surah.number, ayah: ayah.numberInSurah, juz: nil)) }
            }
        }
    }
}

/// A row as Settings' are: the icon, the name, where it is or what it is under it, and a
/// value at the end.
struct HomeHitButton: View {
    let icon: Glyph
    let title: String
    let subtitle: String?
    var trailing: String?
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            HStack {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .settingsFont(.body)
                            .foregroundStyle(Color.primary)
                            .lineLimit(1)
                        if let subtitle, !subtitle.isEmpty {
                            Text(subtitle)
                                .settingsFont(.subheadline)
                                .foregroundStyle(Color.secondary)
                                .lineLimit(1)
                        }
                    }
                } icon: {
                    SettingsIcon(kind: .glyph(icon))
                }
                Spacer(minLength: 8)
                if let trailing {
                    Text(trailing)
                        .settingsFont(.body)
                        .monospacedDigit()
                        .foregroundStyle(p.accent)
                }
            }
            .contentShape(.rect)
        }
    }
}

/// A prayer and its time today; without a location, a way to set one.
private struct HomePrayerHitRow: View {
    let kind: PrayerKind
    let go: SearchGo
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        let s = RafeeqCore.Settings.shared
        let at: String? = s.location.map { location in
            let day = PrayerDay.of(location, .today(), s.calcMethod, s.asrMethod, s.highLatitude)
            let t = day.today
            let value: LocalDateTime = switch kind {
            case .fajr: day.local(t.fajr)
            case .sunrise: day.local(t.sunrise)
            case .noon: day.local(t.dhuhr).plusMinutes(-10)
            case .dhuhr: day.local(t.dhuhr)
            case .asr: day.local(t.asr)
            case .sunset: day.local(t.maghrib).plusMinutes(-15)
            case .maghrib, .iftar: day.local(t.maghrib)
            case .isha: day.local(t.isha)
            case .sehri: day.local(t.fajr).plusMinutes(-1)
            case .tahajjud: day.tahajjudStart
            }
            return time(value)
        }
        HomeHitButton(
            icon: kind.icon, title: kind.title.get,
            subtitle: s.location == nil ? (urdu ? "مقام منتخب کریں" : "Set your location to see the time") : (urdu ? "آج" : "Today"),
            trailing: at
        ) { if s.location == nil { LocationSheet.shared.show() } else { go.push(.prayerTimes) } }
    }
}

struct HomeVerseTranslation {
    let text: String
    let rtl: Bool
    let transliteration: Bool
}

/// An ayah: where it is, its Arabic (match marked) and a translation (match marked), as a row.
struct HomeVerseRow: View {
    let place: String
    let arabic: String
    let arabicQuery: String
    let translation: HomeVerseTranslation?
    let query: String
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Text(place)
                    .settingsFont(.footnote)
                    .bold()
                    .foregroundStyle(p.accent)
                Text(marked(arabic, SearchText.fold(arabicQuery)))
                    .font(AppFont.quran(22))
                    .foregroundStyle(Color.primary)
                    .lineSpacing(22 * 0.3)
                    .lineLimit(3)
                    // In a right-to-left layout, leading is the right-hand edge.
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .environment(\.layoutDirection, .rightToLeft)
                if let translation {
                    let text = translation.transliteration
                        ? marked(translation.text, SearchText.translitRanges(translation.text, SearchText.translitKey(query)))
                        : marked(translation.text, SearchText.fold(query))
                    Text(text)
                        .font(translation.rtl ? AppFont.urdu(16) : .subheadline)
                        .foregroundStyle(Color.secondary)
                        .lineSpacing(translation.rtl ? 2 : 2)
                        .lineLimit(4)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, translation.rtl ? .rightToLeft : .leftToRight)
                }
            }
            .padding(.vertical, 4)
            .contentShape(.rect)
        }
    }

    /// [text] with every match of the folded [query] marked: the phrase, or else each of its words.
    private func marked(_ text: String, _ query: String) -> AttributedString {
        if query.trimmingCharacters(in: .whitespaces).isEmpty { return AttributedString(text) }
        var ranges = SearchText.ranges(text, query)
        if ranges.isEmpty {
            ranges = query.split(separator: " ").filter { $0.count >= 2 }.flatMap { SearchText.ranges(text, String($0)) }.sorted { $0.lowerBound < $1.lowerBound }
        }
        return marked(text, ranges)
    }

    /// Ranges are UTF-16 offsets, inclusive.
    private func marked(_ text: String, _ ranges: [ClosedRange<Int>]) -> AttributedString {
        if ranges.isEmpty { return AttributedString(text) }
        let units = Array(text.utf16)
        func piece(_ from: Int, _ to: Int) -> String { String(decoding: units[from..<to], as: UTF16.self) }
        var out = AttributedString()
        var at = 0
        for r in ranges where r.lowerBound >= at && r.upperBound < units.count {
            out += AttributedString(piece(at, r.lowerBound))
            var hit = AttributedString(piece(r.lowerBound, r.upperBound + 1))
            hit.foregroundColor = p.accent
            hit.backgroundColor = p.accent.opacity(0.16)
            out += hit
            at = r.upperBound + 1
        }
        out += AttributedString(piece(at, units.count))
        return out
    }
}
