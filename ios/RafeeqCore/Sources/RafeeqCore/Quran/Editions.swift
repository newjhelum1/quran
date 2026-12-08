import Foundation

/// A translation or transliteration from alquran.cloud.
public struct Edition: Hashable, Sendable {
    public let identifier: String
    public let language: String
    public let name: String
    public let englishName: String
    public let type: String
    public let direction: String?
}

/// A translation search hit.
public struct SearchMatch: Hashable, Sendable {
    public let number: Int
    public let text: String
    public let surahNumber: Int
    public let numberInSurah: Int
}

/// Translations and transliterations, as the Android app's Editions.kt: the copies
/// that ship in the app first, then memory, then the copies saved on the phone,
/// then the network (only once per surah, juz or edition).
public actor Editions {
    public static let totalAyahs = 6236

    /// Editions that ship in the app (search/, one ayah a line, also used by the
    /// app-wide search): they open offline and at once, with no download.
    public static let bundledIDs: Set<String> = ["en.asad", "ur.jalandhry", "en.transliteration"]

    private let base = "https://api.alquran.cloud/v1"
    private let assets: URL
    private let cache: URL
    private let session: URLSession
    private var bundle: [String: [String]] = [:]
    private var memory: [String: [Int: String]] = [:]

    /// [assets] holds search/*.txt; downloads are kept under [cache].
    public init(assets: URL, cache: URL, session: URLSession = .shared) {
        self.assets = assets
        self.cache = cache
        self.session = session
    }

    /// The lines of a bundled edition by ayah (0 to 6235), or nil if [edition] is not bundled.
    public func bundled(_ edition: String) -> [String]? {
        guard Self.bundledIDs.contains(edition) else { return nil }
        if let lines = bundle[edition] { return lines }
        let url = assets.appendingPathComponent("search/\(edition).txt")
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        let lines = text.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
        guard lines.count == Self.totalAyahs else { return nil }
        bundle[edition] = lines
        return lines
    }

    /// Global ayah number to text for a surah of [edition].
    public func surah(_ number: Int, _ edition: String, quran: QuranText) async throws -> [Int: String] {
        try await scope("surah", number, edition, ayahs: quran.surah(number).ayahs)
    }

    /// Global ayah number to text for a juz of [edition].
    public func juz(_ number: Int, _ edition: String, quran: QuranText) async throws -> [Int: String] {
        try await scope("juz", number, edition, ayahs: quran.juz(number))
    }

    private func scope(_ type: String, _ number: Int, _ edition: String, ayahs: [Ayah]) async throws -> [Int: String] {
        let key = "\(type)/\(number)/\(edition)"
        if let hit = memory[key] { return hit }
        if let lines = bundled(edition) {
            let result = Dictionary(uniqueKeysWithValues: ayahs.map { ($0.number, lines[$0.number - 1]) })
            memory[key] = result
            return result
        }
        let file = cacheFile(edition, "\(type)-\(number)")
        if let saved = Self.read(file), !saved.isEmpty {
            memory[key] = saved
            return saved
        }
        let json = try await get("\(base)/\(type)/\(number)/\(edition)")
        guard let data = (json as? [String: Any])?["data"] as? [String: Any] else { throw URLError(.cannotParseResponse) }
        let result = Self.ayahs(data)
        Self.write(result, to: file)
        memory[key] = result
        return result
    }

    /// Every ayah of [edition]; downloads it whole once and keeps it.
    public func full(_ edition: String) async throws -> [Int: String] {
        let key = "full/\(edition)"
        if let hit = memory[key] { return hit }
        if let lines = bundled(edition) {
            let result = Dictionary(uniqueKeysWithValues: lines.enumerated().map { ($0.offset + 1, $0.element) })
            memory[key] = result
            return result
        }
        let file = cacheFile(edition, "full")
        if let saved = Self.read(file), saved.count >= Self.totalAyahs {
            memory[key] = saved
            return saved
        }
        let json = try await get("\(base)/quran/\(edition)")
        guard let surahs = ((json as? [String: Any])?["data"] as? [String: Any])?["surahs"] as? [[String: Any]] else {
            throw URLError(.cannotParseResponse)
        }
        var result: [Int: String] = [:]
        for surah in surahs { result.merge(Self.ayahs(surah)) { _, new in new } }
        Self.write(result, to: file)
        memory[key] = result
        return result
    }

    /// The translations (or transliterations) alquran.cloud offers.
    public func list(type: String = "translation") async throws -> [Edition] {
        let json = try await get("\(base)/edition?type=\(type)&format=text")
        guard let data = (json as? [String: Any])?["data"] as? [[String: Any]] else { throw URLError(.cannotParseResponse) }
        return data.map { e in
            let direction = e["direction"] as? String
            return Edition(
                identifier: e["identifier"] as? String ?? "", language: e["language"] as? String ?? "",
                name: e["name"] as? String ?? "", englishName: e["englishName"] as? String ?? "",
                type: e["type"] as? String ?? "", direction: (direction?.isEmpty ?? true) ? nil : direction
            )
        }
    }

    /// Searches a translation (alquran.cloud's /search); empty when nothing matches.
    public func search(_ query: String, _ edition: String) async throws -> [SearchMatch] {
        // As Java's URLEncoder, with spaces as %20.
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._*")
        let encoded = query.addingPercentEncoding(withAllowedCharacters: allowed) ?? query
        guard let json = try await get("\(base)/search/\(encoded)/all/\(edition)", notFoundIsEmpty: true),
              let matches = ((json as? [String: Any])?["data"] as? [String: Any])?["matches"] as? [[String: Any]]
        else { return [] }
        return matches.compactMap { m in
            guard let number = m["number"] as? Int, let text = m["text"] as? String,
                  let surah = (m["surah"] as? [String: Any])?["number"] as? Int, let inSurah = m["numberInSurah"] as? Int
            else { return nil }
            return SearchMatch(number: number, text: text, surahNumber: surah, numberInSurah: inSurah)
        }
    }

    // MARK: - Internals

    private func cacheFile(_ edition: String, _ name: String) -> URL {
        cache.appendingPathComponent("editions/\(edition)/\(name).json")
    }

    private static func ayahs(_ json: [String: Any]) -> [Int: String] {
        var result: [Int: String] = [:]
        for a in json["ayahs"] as? [[String: Any]] ?? [] {
            if let n = a["number"] as? Int, let t = a["text"] as? String { result[n] = t }
        }
        return result
    }

    private static func read(_ file: URL) -> [Int: String]? {
        guard let data = try? Data(contentsOf: file),
              let raw = try? JSONDecoder().decode([String: String].self, from: data) else { return nil }
        return Dictionary(uniqueKeysWithValues: raw.compactMap { k, v in Int(k).map { ($0, v) } })
    }

    private static func write(_ texts: [Int: String], to file: URL) {
        let raw = Dictionary(uniqueKeysWithValues: texts.map { (String($0.key), $0.value) })
        guard let data = try? JSONEncoder().encode(raw) else { return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
    }

    private func get(_ url: String, notFoundIsEmpty: Bool = false) async throws -> Any? {
        guard let u = URL(string: url) else { throw URLError(.badURL) }
        var request = URLRequest(url: u, timeoutInterval: 60)
        request.httpMethod = "GET"
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 404 && notFoundIsEmpty { return nil }
        guard status == 200 else { throw URLError(.badServerResponse) }
        return try JSONSerialization.jsonObject(with: data)
    }
}
