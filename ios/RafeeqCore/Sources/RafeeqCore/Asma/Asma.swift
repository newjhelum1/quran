import Foundation

/// One of Allah's 99 names or the Prophet's ﷺ, from asma_ul_husna.json and asma_un_nabi.json.
public struct AsmaName: Hashable, Sendable {
    public let number: Int
    public let name: String
    public let transliteration: String
    public let meaning: String
    public let desc: String
    public let urduMeaning: String
    public let nabi: Bool

    public init(number: Int, name: String, transliteration: String, meaning: String, desc: String, urduMeaning: String, nabi: Bool = false) {
        self.number = number
        self.name = name
        self.transliteration = transliteration
        self.meaning = meaning
        self.desc = desc
        self.urduMeaning = urduMeaning
        self.nabi = nabi
    }

    /// Favourites and routes refer to a name by this: "a12", "n5".
    public var ref: String { Self.ref(nabi: nabi, number: number) }

    public static func ref(nabi: Bool, number: Int) -> String { "\(nabi ? "n" : "a")\(number)" }

    public func meaning(urdu: Bool) -> String { urdu && !urduMeaning.isEmpty ? urduMeaning : meaning }

    /// Reads one of the names files.
    public static func load(from url: URL, nabi: Bool) throws -> [AsmaName] {
        struct Raw: Decodable {
            let number: Int
            let name: String
            let transliteration: String
            let meaning: String
            let desc: String
            let urduMeaning: String
        }
        return try JSONDecoder().decode([Raw].self, from: Data(contentsOf: url)).map {
            AsmaName(number: $0.number, name: $0.name, transliteration: $0.transliteration, meaning: $0.meaning, desc: $0.desc, urduMeaning: $0.urduMeaning, nabi: nabi)
        }
    }
}

/// Forgiving search over the 99 names, as the Android app's AsmaSearch.kt. A query
/// finds a name by its number ("56", "۵۶"), its transliteration however it is spelt
/// ("Latif", "lateef", "al-latif") with a letter or two off in longer words, its
/// Arabic typed in Arabic or Urdu letters, or its meaning or explanation. Best first.
public enum AsmaSearch {
    private static let articles: Set<String> = ["al", "ar", "as", "ash", "at", "ad", "adh", "az", "an", "ath", "ul", "ur", "us", "ush", "ut", "ud", "un", "uz"]

    public static func search(_ names: [AsmaName], _ query: String) -> [AsmaName] {
        let q = searchKeyUnits(query)
        if q.isEmpty { return names }
        return names.map { ($0, score($0, q)) }
            .filter { $0.1 > 0 }
            .sorted { $0.1 != $1.1 ? $0.1 > $1.1 : $0.0.number < $1.0.number }
            .map(\.0)
    }

    /// How well [name] matches the search key [q]; 0 for not at all.
    static func score(_ name: AsmaName, _ q: Units) -> Int {
        if let n = Int(q.string) { return n == name.number ? 1000 : 0 }
        let words = name.transliteration.split(whereSeparator: { $0 == " " || $0 == "-" }).map { searchKeyUnits(String($0)) }.filter { !$0.isEmpty }
        let core = words.filter { !articles.contains($0.string) }
        var seen = Set<Units>()
        let keys = (core + [core.flatMap { $0 }, words.flatMap { $0 }]).filter { seen.insert($0).inserted }
        var best = 0
        func hit(_ score: Int) { if score > best { best = score } }

        if keys.contains(q) { hit(950) }
        if keys.contains(where: { $0.begins(with: q) }) { hit(900) }
        if keys.contains(where: { $0.has(q) }) { hit(800) }
        if searchKeyUnits(name.name).has(q) { hit(850) }
        // Typos: compare with each word, and with the start of each word while still typing.
        if q.count >= 4 {
            let allowed = q.count >= 7 ? 2 : 1
            let d = keys.map { min(editDistance(q, $0), editDistance(q, Array($0.prefix(q.count)))) }.min()!
            if d <= allowed { hit(700 - d * 100) }
        }

        let meanings = [name.meaning, name.urduMeaning].map(searchKeyUnits)
        if meanings.contains(where: { $0.has(q) }) { hit(600) }
        if q.count >= 5 {
            let english = name.meaning.split(whereSeparator: { $0 == " " || $0 == "/" || $0 == "," })
            let urdu = name.urduMeaning.split(separator: " ")
            let meaningWords = (english + urdu).map { searchKeyUnits(String($0)) }.filter { $0.count >= 4 }
            if meaningWords.contains(where: { editDistance(q, $0) <= 1 }) { hit(450) }
        }
        if q.count >= 4 && searchKeyUnits(name.desc).has(q) { hit(200) }
        return best
    }
}
