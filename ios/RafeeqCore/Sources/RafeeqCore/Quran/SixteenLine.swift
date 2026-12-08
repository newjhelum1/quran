import Foundation

/*
 * The IndoPak 16 line (Taj Company) mushaf, as the Android app's
 * data/quran/SixteenLine.kt. The layout is from the Quranic Universal Library
 * and the text is QuranWBW's IndoPak v5.4, used with their permission.
 */

/// The end of a ruku, marked with ع in the margin of its line.
public struct RukuEnd: Hashable, Sendable {
    public let numberInSurah: Int
    public let ayahCount: Int
}

/// Words in reading order; ayah end signs are words of their own. Short lines sit in the middle.
public struct AyahLine: Hashable, Sendable {
    public let words: [String]
    public let centered: Bool
    public let ruku: RukuEnd?
}

public enum SixteenLine: Hashable, Sendable {
    /// The decorated banner that opens a surah.
    case surahName(Int)
    case bismillah
    case ayahs(AyahLine)
}

/// A page and, when known, the line on it to point out.
public struct SixteenLinePosition: Hashable, Sendable {
    public let page: Int
    public let line: Int?

    public init(page: Int, line: Int? = nil) {
        self.page = page
        self.line = line
    }
}

/// Where a juz is read in four: its start, rub', nisf and thalatha.
public enum JuzQuarter: Int, CaseIterable, Sendable {
    case start, rub, nisf, thalatha
}

public final class SixteenLineQuran: Sendable {
    /// Page n is pages[n - 1].
    public let pages: [[SixteenLine]]
    public let surahStartPages: [Int]
    public let juzStartPages: [Int]
    /// The bismillah over each surah, word by word.
    public let bismillah: AyahLine
    public let juzQuarters: [SixteenLinePosition]

    /// Which ayah each word belongs to, as surah * 1000 + ayah, by page and line (nil
    /// for banner and bismillah lines). A word belongs to the ayah whose end ring
    /// comes next, which can be on the next page.
    public let wordAyahs: [[[Int]?]]

    /// For a line that ends a ruku, the index of the word (the ring) that ends it, by page and line; -1 otherwise.
    public let rukuRings: [[Int]]

    /// The page each ayah (surah * 1000 + ayah) starts on.
    public let ayahPages: [Int: Int]

    public var pageCount: Int { pages.count }

    init(pages: [[SixteenLine]], surahStartPages: [Int], juzStartPages: [Int], bismillah: AyahLine, juzQuarters: [SixteenLinePosition]) {
        self.pages = pages
        self.surahStartPages = surahStartPages
        self.juzStartPages = juzStartPages
        self.bismillah = bismillah
        self.juzQuarters = juzQuarters

        var words: [[[Int]?]] = pages.map { page in
            page.map { line in
                if case .ayahs(let l) = line { return Array(repeating: 0, count: l.words.count) }
                return nil
            }
        }
        var rings = pages.map { Array(repeating: -1, count: $0.count) }
        var ends: [Int: Int] = [:]
        var pending: [(Int, Int, Int)] = []
        var surah = 1
        // Where each surah's rukus have reached, to find the ayah a ruku ends on.
        var rukuAyah = 0
        for (p, page) in pages.enumerated() {
            for (l, line) in page.enumerated() {
                switch line {
                case .surahName(let number):
                    surah = number
                    rukuAyah = 0
                    pending.removeAll()
                case .ayahs(let ayahLine):
                    var rukuEnd: Int?
                    if let ruku = ayahLine.ruku {
                        rukuAyah += ruku.ayahCount
                        rukuEnd = rukuAyah
                    }
                    for (w, word) in ayahLine.words.enumerated() {
                        pending.append((p, l, w))
                        let ayah: Int?
                        if let key = ringlessEnds[RinglessKey(p, l, w)] {
                            ayah = key % 1000
                        } else if surah == 1 && word.unicodeScalars.contains("\u{F61E}") {
                            // The IndoPak text counts Al-Fatiha without its bismillah (an empty
                            // ring) and ends ayah 6 at "an'amta 'alayhim"; recitation counts the
                            // bismillah as ayah 1, so its rings are one ayah on.
                            ayah = 1
                        } else if surah == 1 {
                            ayah = ayahEndNumber(word).map { $0 < 6 ? $0 + 1 : 7 }
                        } else {
                            ayah = ayahEndNumber(word)
                        }
                        if let ayah {
                            let key = surah * 1000 + ayah
                            ends[key] = pending[0].0 + 1
                            for (pp, ll, ww) in pending { words[pp][ll]![ww] = key }
                            pending.removeAll()
                            if ayah == rukuEnd { rings[p][l] = w }
                        }
                    }
                case .bismillah:
                    break
                }
            }
        }
        wordAyahs = words
        rukuRings = rings
        ayahPages = ends
    }

    public func juzQuarter(_ juz: Int, _ quarter: JuzQuarter) -> SixteenLinePosition {
        juzQuarters[(juz - 1) * 4 + quarter.rawValue]
    }

    /// The banner that opens [surah].
    public func surahStart(_ surah: Int) -> SixteenLinePosition {
        let page = surahStartPages[surah - 1]
        let line = pages[page - 1].firstIndex { $0 == .surahName(surah) }
        return SixteenLinePosition(page: page, line: line)
    }

    public func juzForPage(_ page: Int) -> Int { lastStartAtOrBefore(juzStartPages, page) }

    /// The surah being read at the top of [page].
    public func surahForPage(_ page: Int) -> Int {
        if case .surahName(let number) = pages[page - 1].first { return number }
        // A surah can start lower on the page, so look for the previous start.
        var surah = 1
        for (i, start) in surahStartPages.enumerated() where start < page { surah = i + 1 }
        return surah
    }

    private func lastStartAtOrBefore(_ starts: [Int], _ page: Int) -> Int {
        var number = 1
        for (i, start) in starts.enumerated() where start <= page { number = i + 1 }
        return number
    }

    /// Reads quran_16_line.json.
    public static func load(from url: URL) throws -> SixteenLineQuran { try parse(Data(contentsOf: url)) }

    static func parse(_ data: Data) throws -> SixteenLineQuran {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let rawPages = json["pages"] as? [[[Any]]],
              let surahStart = json["surahStart"] as? [Int],
              let juzStart = json["juzStart"] as? [Int],
              let bismillah = json["bismillah"] as? [String],
              let quarters = json["quarters"] as? [[Int]]
        else { throw CocoaError(.fileReadCorruptFile) }
        let pages: [[SixteenLine]] = try rawPages.map { page in
            try page.map { line in
                switch line.first as? String {
                case "s":
                    guard let number = line[1] as? Int else { throw CocoaError(.fileReadCorruptFile) }
                    return .surahName(number)
                case "b":
                    return .bismillah
                default:
                    guard line.count >= 3, let centered = line[1] as? Int, let words = line[2] as? [String] else {
                        throw CocoaError(.fileReadCorruptFile)
                    }
                    var ruku: RukuEnd?
                    if line.count > 3, let r = (line[3] as? [[Int]])?.first, r.count >= 2 {
                        ruku = RukuEnd(numberInSurah: r[0], ayahCount: r[1])
                    }
                    return .ayahs(AyahLine(words: words, centered: centered == 1, ruku: ruku))
                }
            }
        }
        return SixteenLineQuran(
            pages: pages,
            surahStartPages: surahStart,
            juzStartPages: juzStart,
            bismillah: AyahLine(words: bismillah, centered: true, ruku: nil),
            juzQuarters: quarters.map { SixteenLinePosition(page: $0[0], line: $0[1]) }
        )
    }
}

/// Whether [word] ends an ayah: the text marks it with a private-use character,
/// U+F500 for ayah 1 to U+F61D for ayah 286, which the font draws as the numbered
/// ring. U+F61E is the bismillah's empty ring.
public func isAyahEnd(_ word: String) -> Bool {
    word.unicodeScalars.contains { (0xF500...0xF61E).contains($0.value) }
}

/// The ayah number on [word]'s end ring (1 to 286), or nil when it does not end an ayah.
public func ayahEndNumber(_ word: String) -> Int? {
    guard let s = word.unicodeScalars.first(where: { (0xF500...0xF61D).contains($0.value) }) else { return nil }
    return Int(s.value) - 0xF500 + 1
}

private struct RinglessKey: Hashable {
    let page: Int, line: Int, word: Int
    init(_ page: Int, _ line: Int, _ word: Int) {
        self.page = page
        self.line = line
        self.word = word
    }
}

/// Ayah ends the text marks with a sajdah ring or a bare sign instead of a numbered
/// ring, found by android/scripts/sixteen_line_ayah_ends.py: page index, line,
/// word to surah * 1000 + ayah.
private let ringlessEnds: [RinglessKey: Int] = [
    RinglessKey(64, 14, 2): 3171,
    RinglessKey(100, 15, 5): 5031,
    RinglessKey(118, 3, 6): 6036,
    RinglessKey(145, 8, 4): 7091,
    RinglessKey(158, 8, 2): 7206,
    RinglessKey(225, 2, 6): 13015,
    RinglessKey(244, 7, 6): 16050,
    RinglessKey(263, 7, 2): 17109,
    RinglessKey(276, 0, 2): 19031,
    RinglessKey(277, 14, 6): 19058,
    RinglessKey(300, 6, 9): 22018,
    RinglessKey(306, 10, 1): 22077,
    RinglessKey(327, 12, 1): 25058,
    RinglessKey(327, 15, 2): 25060,
    RinglessKey(337, 10, 5): 26208,
    RinglessKey(340, 8, 11): 27026,
    RinglessKey(374, 2, 4): 32015,
    RinglessKey(374, 5, 8): 32018,
    RinglessKey(383, 6, 1): 33060,
    RinglessKey(408, 10, 3): 38024,
    RinglessKey(420, 4, 4): 40006,
    RinglessKey(426, 11, 9): 40069,
    RinglessKey(431, 15, 8): 41038,
    RinglessKey(447, 4, 4): 44044,
    RinglessKey(470, 1, 1): 51054,
    RinglessKey(474, 13, 9): 53062,
    RinglessKey(534, 7, 4): 84021,
    RinglessKey(539, 7, 1): 91011,
    RinglessKey(541, 15, 4): 96019,
]

/// Each ayah in the IndoPak script, from the 16 line Quran's words (the Android
/// app's IndoPakText.kt): by surah * 1000 + ayah, without the ayah's own end ring.
public enum IndoPakText {
    public static func build(_ quran: SixteenLineQuran) -> [Int: String] {
        var words: [Int: [String]] = [:]
        for (p, page) in quran.pages.enumerated() {
            for (l, line) in page.enumerated() {
                guard let keys = quran.wordAyahs[p][l], case .ayahs(let ayahLine) = line else { continue }
                for (w, word) in ayahLine.words.enumerated() { words[keys[w], default: []].append(word) }
            }
        }
        return words.mapValues { withoutEndRing($0).joined(separator: " ") }
    }

    /// Drops the end ring, the last word's numbered circle (and sajdah variants), keeping any sign with it.
    static func withoutEndRing(_ words: [String]) -> [String] {
        guard let last = words.last else { return words }
        let kept = String(String.UnicodeScalarView(last.unicodeScalars.filter { !(0xF500...0xF6FF).contains($0.value) }))
        let hasLetters = last.unicodeScalars.contains { (0x0600...0x06FF).contains($0.value) }
        if hasLetters { return words } // a word that ends the ayah with no ring of its own
        if kept.trimmingCharacters(in: .whitespaces).isEmpty { return Array(words.dropLast()) }
        return Array(words.dropLast()) + [kept]
    }
}
