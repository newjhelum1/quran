import Foundation

/*
 * Text folding and forgiving matching for the app's searches, as the Android
 * app's data/search/SearchText.kt. Kotlin strings are UTF-16, so this works on
 * UTF-16 code units too: matches and highlight ranges come out the same, and a
 * range is an offset into `String.utf16` (an NSRange).
 */

typealias Units = [UInt16]

extension Array where Element == UInt16 {
    init(_ string: String) { self = Array(string.utf16) }
    var string: String { String(decoding: self, as: UTF16.self) }

    /// The first index of [needle] at or after [from], or nil.
    func index(of needle: [UInt16], from: Int = 0) -> Int? {
        let n = needle.count
        if n == 0 { return from <= count ? from : nil }
        if n > count { return nil }
        let first = needle[0]
        var i = Swift.max(from, 0)
        let last = count - n
        while i <= last {
            if self[i] == first {
                var j = 1
                while j < n && self[i + j] == needle[j] { j += 1 }
                if j == n { return i }
            }
            i += 1
        }
        return nil
    }

    func has(_ needle: [UInt16]) -> Bool { index(of: needle) != nil }
    func begins(with prefix: [UInt16]) -> Bool { count >= prefix.count && self[0..<prefix.count].elementsEqual(prefix) }
}

private let space: UInt16 = 0x20

private func isSurrogate(_ c: UInt16) -> Bool { (0xD800...0xDFFF).contains(c) }

/// Java's Character.toLowerCase for one UTF-16 unit.
func lowercaseUnit(_ c: UInt16) -> UInt16 {
    if c < 0x80 { return (0x41...0x5A).contains(c) ? c + 32 : c }
    if (0x0600...0x06FF).contains(c) || isSurrogate(c) { return c }
    if c == 0x0130 { return 0x69 }
    guard let scalar = Unicode.Scalar(UInt32(c)) else { return c }
    let lower = Array(scalar.properties.lowercaseMapping.utf16)
    return lower.count == 1 ? lower[0] : c
}

/// Java's Character.isLetterOrDigit for one UTF-16 unit.
func isLetterOrDigit(_ c: UInt16) -> Bool {
    if c < 0x80 { return (0x30...0x39).contains(c) || (0x41...0x5A).contains(c) || (0x61...0x7A).contains(c) }
    if isSurrogate(c) { return false }
    guard let scalar = Unicode.Scalar(UInt32(c)) else { return false }
    switch scalar.properties.generalCategory {
    case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter, .decimalNumber: return true
    default: return false
    }
}

public enum SearchText {
    static func isMark(_ c: UInt16) -> Bool {
        (0x064B...0x065F).contains(c) || c == 0x0670 || (0x06D6...0x06ED).contains(c) || c == 0x0640
    }

    static func letter(_ c: UInt16) -> UInt16 {
        switch c {
        case 0x0623, 0x0625, 0x0622, 0x0671, 0x0672, 0x0673: 0x0627 // أ إ آ ٱ ٲ ٳ → ا
        case 0x0649, 0x06CC, 0x06D2, 0x06D0: 0x064A // ى ی ے ې → ي
        case 0x0629, 0x06C3, 0x06C1, 0x06BE: 0x0647 // ة ۃ ہ ھ → ه
        case 0x06A9, 0x06AF: 0x0643 // ک گ → ك
        case 0x0624: 0x0648 // ؤ → و
        case 0x0626: 0x064A // ئ → ي
        case 0x0660...0x0669: c - 0x0660 + 0x30 // Arabic-Indic digits
        case 0x06F0...0x06F9: c - 0x06F0 + 0x30 // Urdu digits
        default: lowercaseUnit(c)
        }
    }

    /// Turns text into what is compared: Arabic and Urdu lose their vowel marks and
    /// Quranic signs and share one form of each letter (so "الرحمن" finds
    /// "ٱلرَّحْمَٰنِ"), Latin is lower-cased, and punctuation becomes single spaces.
    public static func fold(_ text: String) -> String { foldUnits(Units(text), map: nil).string }

    static func foldUnits(_ text: Units, map: UnsafeMutablePointer<[Int]>?) -> Units {
        var out = Units()
        out.reserveCapacity(text.count)
        var spaced = true
        for (i, raw) in text.enumerated() {
            if isMark(raw) { continue }
            let c = letter(raw)
            if isLetterOrDigit(c) {
                out.append(c)
                map?.pointee.append(i)
                spaced = false
            } else if !spaced {
                out.append(space)
                map?.pointee.append(i)
                spaced = true
            }
        }
        if out.last == space {
            out.removeLast()
            map?.pointee.removeLast()
        }
        return out
    }

    /// Transliteration as compared: letters only, each run of a letter once, so
    /// "Wa qaalat", "wa'qa lat" and "waqalat" are all "waqalat".
    public static func translitKey(_ text: String) -> String { translitUnits(Units(text), map: nil).string }

    static func translitUnits(_ text: Units, map: UnsafeMutablePointer<[Int]>?) -> Units {
        var out = Units()
        out.reserveCapacity(text.count)
        for (i, raw) in text.enumerated() {
            let c = lowercaseUnit(raw)
            if !(0x61...0x7A).contains(c) { continue }
            if out.last == c { continue }
            out.append(c)
            map?.pointee.append(i)
        }
        return out
    }

    /// Where [key] (a translitKey) occurs in the transliteration [original], as UTF-16 ranges.
    public static func translitRanges(_ original: String, _ key: String, limit: Int = 6) -> [ClosedRange<Int>] {
        let k = Units(key)
        if k.isEmpty { return [] }
        let text = Units(original)
        var map: [Int] = []
        let folded = translitUnits(text, map: &map)
        var found: [ClosedRange<Int>] = []
        var from = 0
        while found.count < limit, let at = folded.index(of: k, from: from) {
            var end = map[at + k.count - 1]
            // Take in the rest of a doubled letter ("aa").
            while end + 1 < text.count && lowercaseUnit(text[end + 1]) == lowercaseUnit(text[end]) { end += 1 }
            found.append(map[at]...end)
            from = at + k.count
        }
        return found
    }

    public static func hasArabic(_ text: String) -> Bool {
        text.utf16.contains { (0x0600...0x06FF).contains($0) || (0x0750...0x077F).contains($0) }
    }

    /// Where [query] (already folded) occurs in [original], as UTF-16 ranges of the
    /// original text. Each range runs on over the vowel marks that follow it.
    public static func ranges(_ original: String, _ query: String, limit: Int = 6) -> [ClosedRange<Int>] {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return [] }
        let q = Units(query)
        let text = Units(original)
        var map: [Int] = []
        let folded = foldUnits(text, map: &map)
        var found: [ClosedRange<Int>] = []
        var from = 0
        while found.count < limit, let at = folded.index(of: q, from: from) {
            let start = map[at]
            var end = map[at + q.count - 1]
            while end + 1 < text.count && isMark(text[end + 1]) { end += 1 }
            found.append(start...end)
            from = at + q.count
        }
        return found
    }
}

/// The key names are compared by: lower case, digits in English, no vowel marks,
/// Arabic letter forms as Urdu ones, no spaces or punctuation, long vowels written
/// either way ("ee" as "i"), doubled letters once, and no final "h".
public func searchKey(_ text: String) -> String { searchKeyUnits(text).string }

func searchKeyUnits(_ text: String) -> Units {
    var key = Units()
    for c in text.lowercased().utf16 {
        var u = c
        if (0x0660...0x0669).contains(u) { u = u - 0x0660 + 0x30 }
        else if (0x06F0...0x06F9).contains(u) { u = u - 0x06F0 + 0x30 }
        // Vowel marks and Quranic signs.
        if (0x064B...0x0670).contains(u) || (0x06D6...0x06ED).contains(u) { continue }
        // Arabic letter forms to their Urdu ones.
        switch u {
        case 0x064A, 0x0649: u = 0x06CC // ي ى → ی
        case 0x0643: u = 0x06A9 // ك → ک
        case 0x0629, 0x0647: u = 0x06C1 // ة ه → ہ
        case 0x0623, 0x0625, 0x0622, 0x0671: u = 0x0627 // أ إ آ ٱ → ا
        default: break
        }
        // Spaces, hyphens and apostrophes.
        guard (0x61...0x7A).contains(u) || (0x30...0x39).contains(u) || (0x0600...0x06FF).contains(u) else { continue }
        key.append(u)
    }
    // Long vowels, written either way.
    key = replacePairs(key, 0x65, 0x69) // ee → i
    key = replacePairs(key, 0x6F, 0x75) // oo → u
    var collapsed = Units()
    collapsed.reserveCapacity(key.count)
    for u in key {
        if (0x61...0x7A).contains(u) && collapsed.last == u { continue }
        collapsed.append(u)
    }
    if collapsed.count > 2 && collapsed.last == 0x68 { collapsed.removeLast() }
    return collapsed
}

private func replacePairs(_ units: Units, _ letter: UInt16, _ with: UInt16) -> Units {
    var out = Units()
    out.reserveCapacity(units.count)
    var i = 0
    while i < units.count {
        if units[i] == letter && i + 1 < units.count && units[i + 1] == letter {
            out.append(with)
            i += 2
        } else {
            out.append(units[i])
            i += 1
        }
    }
    return out
}

/// Levenshtein distance over UTF-16 units.
func editDistance(_ a: Units, _ b: Units) -> Int {
    if a == b { return 0 }
    var prev = Array(0...b.count)
    if a.isEmpty { return b.count }
    for i in 1...a.count {
        var cur = Array(repeating: 0, count: b.count + 1)
        cur[0] = i
        if !b.isEmpty {
            for j in 1...b.count {
                cur[j] = Swift.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1))
            }
        }
        prev = cur
    }
    return prev[b.count]
}

/// Forgiving matching of names (surahs, features, settings, prayers): how well a
/// query matches, 0 for not at all. It uses the names' searchKey and adds the
/// consonant skeleton, so "mlk", "molk" and "mulk" all find Mulk.
public enum Fuzzy {
    private static let articles: Set<String> = ["al", "an", "ar", "as", "ash", "at", "ad", "adh", "az", "ath", "ul", "un", "ur", "us", "ut", "e"]
    private static let separators: Set<Character> = [" ", "-", "'", "’", "(", ")", ",", "/"]
    private static let vowels: Set<UInt16> = Set("aeiouyw".utf16)

    private static func skeleton(_ key: Units) -> Units { key.filter { !vowels.contains($0) } }

    private static func keys(_ text: String) -> [Units] {
        let words = text.split(whereSeparator: { separators.contains($0) }).map { searchKeyUnits(String($0)) }.filter { !$0.isEmpty }
        let core = words.filter { !articles.contains($0.string) }
        // Names of up to four words are also matched written together ("asmaulhusna").
        let joined: [Units] = words.count <= 4 ? [core.flatMap { $0 }, words.flatMap { $0 }] : []
        var seen = Set<Units>()
        return (words + core + joined).filter { !$0.isEmpty && seen.insert($0).inserted }
    }

    /// How well [query] matches [texts]. A query of several words also matches when
    /// every word matches on its own ("namaz janaza").
    public static func score(_ query: String, _ texts: String...) -> Int { score(query, texts) }

    public static func score(_ query: String, _ texts: [String]) -> Int {
        let whole = scoreWhole(query, texts)
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init).filter { !searchKeyUnits($0).isEmpty }
        if words.count < 2 { return whole }
        let each = words.map { scoreWhole($0, texts) }
        return each.allSatisfy { $0 >= 64 } ? Swift.max(whole, each.min()!) : whole
    }

    private static func scoreWhole(_ query: String, _ texts: [String]) -> Int {
        let q = searchKeyUnits(query)
        if q.isEmpty { return 0 }
        var best = 0
        func hit(_ s: Int) { if s > best { best = s } }
        let latin = q.allSatisfy { (0x61...0x7A).contains($0) }
        for text in texts {
            let ks = keys(text)
            if ks.isEmpty { continue }
            if ks.contains(q) { hit(100) }
            if ks.contains(where: { $0.begins(with: q) }) { hit(q.count >= 2 ? 90 : 40) }
            if q.count >= 3 && ks.contains(where: { $0.has(q) }) { hit(75) }
            if latin && q.count >= 3 {
                let sq = skeleton(q)
                if sq.count >= 2 && ks.contains(where: { skeleton($0) == sq }) { hit(82) }
                else if sq.count >= 3 && ks.contains(where: { skeleton($0).begins(with: sq) }) { hit(68) }
            }
            if q.count >= 4 {
                let allowed = q.count >= 7 ? 2 : 1
                let d = ks.map { Swift.min(editDistance(q, $0), editDistance(q, Array($0.prefix(q.count)))) }.min()!
                if d <= allowed { hit(64 - 8 * d) }
            }
        }
        return best
    }

    /// Levenshtein distance.
    public static func distance(_ a: String, _ b: String) -> Int { editDistance(Units(a), Units(b)) }
}
