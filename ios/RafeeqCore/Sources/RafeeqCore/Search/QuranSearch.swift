import Foundation

/// Finds ayahs by their Arabic text and by the three translations that ship in the
/// app (search/: Asad's English, Jalandhari's Urdu and the transliteration, one
/// ayah a line), so it works offline for every ayah. As the Android app's QuranSearch.kt.
public enum QuranSearch {
    public enum Field: CaseIterable, Sendable {
        case arabic, english, urdu, transliteration
    }

    /// Every text by ayah (0 to 6235), as written and folded.
    public final class Texts: Sendable {
        public let original: [Field: [String]]
        let folded: [Field: [Units]]

        public init(_ original: [Field: [String]]) {
            self.original = original
            folded = original.reduce(into: [:]) { result, entry in
                let (field, lines) = entry
                result[field] = lines.map { field == .transliteration ? SearchText.translitUnits(Units($0), map: nil) : SearchText.foldUnits(Units($0), map: nil) }
            }
        }

        /// The texts the app ships: the Quran's Arabic and the bundled editions.
        public static func load(quran: QuranText, editions: Editions) async -> Texts {
            Texts([
                .arabic: quran.ayahs.map(\.text),
                .english: await editions.bundled("en.asad") ?? [],
                .urdu: await editions.bundled("ur.jalandhry") ?? [],
                .transliteration: await editions.bundled("en.transliteration") ?? [],
            ])
        }
    }

    /// Ayahs whose [field] holds the query: the first few in Quran order, and how many in all.
    public struct Found: Sendable {
        public let field: Field
        public let ayahs: [Int]
        public let total: Int
    }

    /// The ayahs matching [query]: Arabic and Urdu for Arabic-script queries, English
    /// and transliteration for Latin ones. Short queries are skipped, since they would
    /// match nearly everything.
    public static func find(_ texts: Texts, _ query: String, keep: Int = 40) -> [Found] {
        let q = SearchText.foldUnits(Units(query), map: nil)
        let arabic = SearchText.hasArabic(query)
        if q.count < (arabic ? 2 : 3) || q.allSatisfy({ (0x30...0x39).contains($0) }) { return [] }
        let fields: [Field] = arabic ? [.arabic, .urdu] : [.english, .transliteration]
        return fields.compactMap { field in
            guard let lines = texts.folded[field] else { return nil }
            // Transliteration ignores spaces, apostrophes and doubled letters.
            let key = field == .transliteration ? SearchText.translitUnits(Units(query), map: nil) : q
            if key.count < 3 && !arabic { return nil }
            func scan(_ test: (Units) -> Bool) -> Found? {
                var hits: [Int] = []
                var total = 0
                for (i, line) in lines.enumerated() where test(line) {
                    total += 1
                    if hits.count < keep { hits.append(i) }
                }
                return total == 0 ? nil : Found(field: field, ayahs: hits, total: total)
            }
            // The phrase as typed; failing that, ayahs holding every word (in transliteration too).
            if let found = scan({ $0.has(key) }) { return found }
            if field == .transliteration {
                // Its words anywhere in the ayah, each written as loosely as the phrase.
                let parts = query.split(whereSeparator: \.isWhitespace)
                    .map { SearchText.translitUnits(Units(String($0)), map: nil) }
                    .filter { $0.count >= 3 }
                if parts.count < 2 { return nil }
                return scan { line in parts.allSatisfy { line.has($0) } }
            }
            let words = q.split(separator: 0x20).map(Array.init).filter { $0.count >= (arabic ? 2 : 3) }
            if words.count < 2 { return nil }
            return scan { line in words.allSatisfy { line.has($0) } }
        }
    }
}
