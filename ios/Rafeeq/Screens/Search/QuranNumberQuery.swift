import RafeeqCore

/// A search for a place in the Quran by its numbers: "23:23" (surah 23 ayah 23, and juz 23's
/// 23rd ayah), "345" (surah, juz, the Quran's 345th ayah, ayah 345 wherever there is one),
/// "ayah 23", "surah 23", "juz 28" or "para 28", "surah 2 ayah 255", "juz 30 ayah 5". Urdu
/// and Arabic digits and words count as well.
struct QuranNumberQuery: Equatable, Sendable {
    enum Kind: Sendable { case any, ayah, surah, juz }

    let kind: Kind
    let first: Int
    let second: Int?

    private static let words: [String: Kind] = [
        "ayah": .ayah, "ayat": .ayah, "aayat": .ayah, "aya": .ayah, "ayaat": .ayah, "ayath": .ayah, "ayahs": .ayah,
        "verse": .ayah, "آیت": .ayah, "ایت": .ayah, "آیۃ": .ayah, "آیات": .ayah,
        "surah": .surah, "sura": .surah, "surat": .surah, "soorah": .surah, "surah's": .surah, "chapter": .surah,
        "سورت": .surah, "سورہ": .surah, "سورة": .surah, "سورۃ": .surah,
        "juz": .juz, "juzz": .juz, "para": .juz, "parah": .juz, "paara": .juz, "sipara": .juz, "siparah": .juz,
        "پارہ": .juz, "پارے": .juz, "جز": .juz, "جزء": .juz, "سپارہ": .juz,
    ]

    static func parse(_ query: String) -> QuranNumberQuery? {
        // Words and runs of digits, any digits as English ones; everything else separates them.
        var tokens: [String] = []
        var current = ""
        var digits = false
        func flush() {
            if !current.isEmpty { tokens.append(current) }
            current = ""
        }
        for ch in query.lowercased() {
            if let value = ch.wholeNumberValue, ch.isNumber {
                if !digits { flush() }
                digits = true
                current += String(value)
            } else if ch.isLetter {
                if digits { flush() }
                digits = false
                current.append(ch)
            } else {
                flush()
            }
        }
        flush()

        var numbers: [Int] = []
        var kinds: [Kind?] = []
        var pending: Kind?
        for token in tokens {
            if let n = Int(token) {
                guard n > 0, n < 100_000 else { return nil }
                numbers.append(n)
                kinds.append(pending)
                pending = nil
            } else if let kind = words[token] {
                pending = kind
            } else {
                return nil
            }
        }
        guard (1...2).contains(numbers.count) else { return nil }
        // "23 ayah": the word after the number says what it is.
        let firstKind = kinds[0] ?? (numbers.count == 1 ? pending : nil)
        if numbers.count == 2 {
            // "ayah 23 surah 2": the surah or juz first.
            if kinds[0] == .ayah { return QuranNumberQuery(kind: kinds[1] == .juz ? .juz : .surah, first: numbers[1], second: numbers[0]) }
            return QuranNumberQuery(kind: firstKind == .juz ? .juz : (firstKind == .surah ? .surah : .any), first: numbers[0], second: numbers[1])
        }
        return QuranNumberQuery(kind: firstKind ?? .any, first: numbers[0], second: nil)
    }
}

/// Where an ayah found by its numbers is, as its card says it.
enum AyahPlace: Sendable, Hashable {
    /// Its surah and its number there.
    case surah
    /// The [index]th ayah of juz [juz].
    case juz(juz: Int, index: Int)
    /// The [number]th ayah of the whole Quran.
    case quran(Int)
}

/// The sections a search by numbers finds, most exact first.
func quranNumberSections(_ query: QuranNumberQuery, _ quran: QuranText) -> [ResultSection] {
    // Each juz's ayahs, as indexes into the Quran.
    var byJuz = Array(repeating: [Int](), count: 31)
    for (i, ayah) in quran.ayahs.enumerated() where (1...30).contains(ayah.juz) { byJuz[ayah.juz].append(i) }
    func index(surah: Int, ayah: Int) -> Int? {
        guard (1...quran.surahs.count).contains(surah) else { return nil }
        let s = quran.surah(surah)
        guard (1...s.ayahs.count).contains(ayah) else { return nil }
        return s.ayahs[ayah - 1].number - 1
    }
    let n = query.first
    var out: [ResultSection] = []

    if let b = query.second {
        if query.kind != .juz, let i = index(surah: n, ayah: b) {
            out.append(ResultSection(Bi("Surah \(n), Ayah \(b)", "سورت \(urduDigits(n))، آیت \(urduDigits(b))"), [.quranAyah(i, .surah)]))
        }
        if query.kind != .surah, (1...30).contains(n), b <= byJuz[n].count {
            out.append(ResultSection(Bi("Juz \(n), Ayah \(b)", "پارہ \(urduDigits(n))، آیت \(urduDigits(b))"), [.quranAyah(byJuz[n][b - 1], .juz(juz: n, index: b))]))
        }
        return out
    }

    let all = query.kind == .any
    if all || query.kind == .surah, (1...quran.surahs.count).contains(n) {
        out.append(ResultSection(Bi("Surah \(n)", "سورت \(urduDigits(n))"), [.surah(quran.surah(n), why: nil)]))
    }
    if all || query.kind == .juz, (1...30).contains(n) {
        out.append(ResultSection(Bi("Juz \(n)", "پارہ \(urduDigits(n))"), [.juz(n)]))
    }
    guard all || query.kind == .ayah else { return out }
    if n <= quran.ayahs.count {
        out.append(ResultSection(Bi("Ayah \(n) of the whole Quran", "پورے قرآن کی آیت \(urduDigits(n))"), [.quranAyah(n - 1, .quran(n))]))
    }
    let surahs = quran.surahs.filter { $0.ayahs.count >= n }
    if !surahs.isEmpty {
        out.append(ResultSection(Bi("Ayah \(n) in each surah", "ہر سورت کی آیت \(urduDigits(n))"),
                                 surahs.prefix(12).map { .quranAyah($0.ayahs[n - 1].number - 1, .surah) }, total: surahs.count))
    }
    let juz = (1...30).filter { byJuz[$0].count >= n }
    if !juz.isEmpty {
        out.append(ResultSection(Bi("Ayah \(n) in each juz", "ہر پارے کی آیت \(urduDigits(n))"),
                                 juz.prefix(12).map { .quranAyah(byJuz[$0][n - 1], .juz(juz: $0, index: n)) }, total: juz.count))
    }
    if all {
        let sized = quran.surahs.filter { $0.ayahs.count == n }
        if !sized.isEmpty {
            out.append(ResultSection(Bi("Surahs with \(n) ayahs", "\(urduDigits(n)) آیات والی سورتیں"), sized.map { .surah($0, why: nil) }))
        }
    }
    return out
}

/// [n] in Urdu digits.
func urduDigits(_ n: Int) -> String {
    let digits = Array("۰۱۲۳۴۵۶۷۸۹")
    return String(String(n).map { $0.wholeNumberValue.map { digits[$0] } ?? $0 })
}
