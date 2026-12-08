import Foundation

/// An ayah of the Uthmani text in quran.json (alquran.cloud's quran-uthmani).
public struct Ayah: Hashable, Sendable {
    /// 1 to 6236 across the Quran.
    public let number: Int
    public let numberInSurah: Int
    public let surahNumber: Int
    public let juz: Int
    public let page: Int
    public let ruku: Int
    public let text: String

    public init(number: Int, numberInSurah: Int, surahNumber: Int, juz: Int, page: Int, ruku: Int, text: String) {
        self.number = number
        self.numberInSurah = numberInSurah
        self.surahNumber = surahNumber
        self.juz = juz
        self.page = page
        self.ruku = ruku
        self.text = text
    }

    /// The ayah's text without the Bismillah that opens the first ayah of 112 surahs
    /// (shown once in the header instead). Fatiha keeps it: there it is the first
    /// ayah. The text spells it two ways (بِسْمِ and بِّسْمِ) and orders the marks on
    /// ٱللَّهِ differently, so this compares the letters of the first two words and
    /// drops all four.
    public var withoutBismillah: String {
        if surahNumber == 1 || numberInSurah != 1 { return text }
        let words = text.split(separator: " ", omittingEmptySubsequences: false).map(String.init)
        if words.count > 4 && letters(words[0]) == "بسم" && letters(words[1]) == "ٱلله" {
            return words.dropFirst(4).joined(separator: " ")
        }
        return text
    }
}

/// The letters of an Arabic word without harakat or Quranic marks, so mark order never matters.
func letters(_ word: String) -> String {
    var scalars = String.UnicodeScalarView()
    for s in word.unicodeScalars {
        let v = s.value
        if (0x064B...0x065F).contains(v) || v == 0x0670 || (0x06D6...0x06ED).contains(v) { continue }
        scalars.append(s)
    }
    return String(scalars)
}

public struct Surah: Hashable, Sendable {
    public let number: Int
    /// The Arabic name, as "سُورَةُ ٱلْفَاتِحَةِ".
    public let name: String
    public let englishName: String
    public let englishNameTranslation: String
    /// "Meccan" or "Medinan".
    public let revelationType: String
    public let ayahs: [Ayah]
}

/// The whole Quran.
public final class QuranText: Sendable {
    public let surahs: [Surah]
    public let ayahs: [Ayah]
    /// The first ayah of each juz.
    public let juzStarts: [Ayah]

    public init(surahs: [Surah]) {
        self.surahs = surahs
        let ayahs = surahs.flatMap(\.ayahs)
        self.ayahs = ayahs
        juzStarts = (1...30).compactMap { j in ayahs.first { $0.juz == j } }
    }

    public func surah(_ number: Int) -> Surah { surahs[number - 1] }

    public func juz(_ number: Int) -> [Ayah] { ayahs.filter { $0.juz == number } }

    /// Reads quran.json.
    public static func load(from url: URL) throws -> QuranText {
        try parse(Data(contentsOf: url))
    }

    static func parse(_ data: Data) throws -> QuranText {
        struct File: Decodable { let data: Body }
        struct Body: Decodable { let surahs: [RawSurah] }
        struct RawSurah: Decodable {
            let name: String
            let englishName: String
            let englishNameTranslation: String
            let revelationType: String
            let ayahs: [RawAyah]
        }
        struct RawAyah: Decodable {
            let number: Int
            let numberInSurah: Int
            let juz: Int
            let page: Int
            let ruku: Int
            let text: String
        }
        let file = try JSONDecoder().decode(File.self, from: data)
        let surahs = file.data.surahs.enumerated().map { index, s in
            let number = index + 1
            return Surah(
                number: number, name: s.name, englishName: s.englishName,
                englishNameTranslation: s.englishNameTranslation, revelationType: s.revelationType,
                ayahs: s.ayahs.map { a in
                    // The first ayah carries a byte order mark in the file.
                    var text = a.text
                    if text.unicodeScalars.first == "\u{FEFF}" { text = String(text.unicodeScalars.dropFirst()) }
                    return Ayah(number: a.number, numberInSurah: a.numberInSurah, surahNumber: number, juz: a.juz, page: a.page, ruku: a.ruku, text: text)
                }
            )
        }
        return QuranText(surahs: surahs)
    }
}
