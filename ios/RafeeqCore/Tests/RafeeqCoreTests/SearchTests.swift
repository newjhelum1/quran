import Foundation
import Testing
@testable import RafeeqCore

/// As the Android app's SearchTest and AsmaSearchTest.
struct SearchTests {
    func matches(_ query: String, _ names: String...) -> Bool { Fuzzy.score(query, names) >= 64 }

    func cut(_ text: String, _ r: ClosedRange<Int>) -> String {
        let u = Array(text.utf16)
        return String(decoding: u[r], as: UTF16.self)
    }

    @Test func surahNamesInAnySpelling() {
        for q in ["mulk", "Mulk", "mlk", "molk", "al mulk", "al-mulk"] { #expect(matches(q, "Al-Mulk", "The Sovereignty"), "\(q)") }
        #expect(matches("yaseen", "Yaseen"))
        #expect(matches("yasin", "Yaseen"))
        #expect(matches("rahman", "Ar-Rahmaan", "The Beneficent"))
        #expect(matches("sovereignty", "Al-Mulk", "The Sovereignty"))
        #expect(!matches("mulk", "Al-Baqara", "The Cow"))
    }

    @Test func featuresAndPrayers() {
        #expect(matches("faj", "Fajr", "fajr fajar subh"))
        #expect(matches("fajar", "Fajr", "fajr subh"))
        #expect(matches("theme", "App theme", "theme dark light"))
        #expect(matches("asmaul", "Asma ul Husna", "asma ul husna 99"))
        #expect(matches("janaza", "Janaza", "janaza funeral"))
        #expect(matches("thme", "App theme"))
    }

    @Test func arabicFoldsToItsLetters() {
        let uthmani = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
        #expect(SearchText.fold(uthmani).contains(SearchText.fold("الرحمن")))
        #expect(SearchText.fold(uthmani).contains(SearchText.fold("رحیم")))
        #expect(SearchText.fold("In the name of God,") == "in the name of god")
    }

    @Test func highlightCoversTheOriginalLetters() {
        let text = "بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ"
        let r = SearchText.ranges(text, SearchText.fold("الرحمن"))
        #expect(r.count == 1 && cut(text, r[0]) == "ٱلرَّحْمَٰنِ")
        let en = "In the name of God, The Most Gracious"
        let g = SearchText.ranges(en, SearchText.fold("god"))
        #expect(g.count == 1 && cut(en, g[0]) == "God")
    }

    @Test func ayahsByTheirWords() {
        let texts = QuranSearch.Texts([
            .arabic: ["بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ", "ٱلْحَمْدُ لِلَّهِ رَبِّ ٱلْعَٰلَمِينَ"],
            .english: ["In the name of God, The Most Gracious", "All praise is due to God alone"],
            .urdu: ["شروع الله کا نام لے کر", "سب طرح کی تعریف خدا ہی کو"],
            .transliteration: ["Bismillaahir Rahmaanir Raheem", "Alhamdu lillaahi Rabbil 'aalameen"],
        ])
        #expect(QuranSearch.find(texts, "God").first { $0.field == .english }?.total == 2)
        #expect(QuranSearch.find(texts, "الرحمن").first { $0.field == .arabic }?.ayahs == [0])
        #expect(QuranSearch.find(texts, "alhamdu").first { $0.field == .transliteration }?.ayahs == [1])
        #expect(QuranSearch.find(texts, "go").isEmpty)
    }

    @Test func everyWordOfASeveralWordQuery() {
        #expect(matches("namaz janaza", "Janaza", "namaz salah janaza funeral"))
        #expect(matches("eid namaz", "Eid ul-Fitr", "namaz salah eid ul fitr"))
        #expect(!matches("namaz theme", "Janaza", "namaz salah janaza funeral"))
    }

    @Test func transliterationIgnoresSpacesApostrophesAndDoubles() {
        for written in ["Wa qaalat", "wa'qa lat", "Waqaalat", "wa qa lat"] { #expect(SearchText.translitKey(written) == "waqalat", "\(written)") }
        let texts = QuranSearch.Texts([
            .arabic: ["x", "y"], .english: ["a", "b"], .urdu: ["ا", "ب"],
            .transliteration: ["Bismillaahir Rahmaanir Raheem", "Wa qaalatil Yahoodu"],
        ])
        #expect(QuranSearch.find(texts, "waqalat").first { $0.field == .transliteration }?.ayahs == [1])
        let line = "Wa qaalatil Yahoodu"
        let r = SearchText.translitRanges(line, SearchText.translitKey("waqalat"))
        #expect(r.count == 1 && cut(line, r[0]) == "Wa qaalat")
    }

    @Test func theWholeQuranIsSearchedOffline() async throws {
        let quran = try QuranText.load(from: Paths.assets.appendingPathComponent("quran.json"))
        let texts = await QuranSearch.Texts.load(quran: quran, editions: Editions(assets: Paths.assets, cache: FileManager.default.temporaryDirectory))
        let found = QuranSearch.find(texts, "الرحمن الرحيم")
        #expect((found.first { $0.field == .arabic }?.total ?? 0) > 100)
        #expect(QuranSearch.find(texts, "mercy").first { $0.field == .english }?.total == 48)
    }

    // MARK: - The 99 names

    func load(_ file: String, nabi: Bool) -> [AsmaName] { try! AsmaName.load(from: Paths.raw.appendingPathComponent(file), nabi: nabi) }
    var allah: [AsmaName] { load("asma_ul_husna.json", nabi: false) }
    var nabi: [AsmaName] { load("asma_un_nabi.json", nabi: true) }
    func first(_ list: [AsmaName], _ query: String) -> Int? { AsmaSearch.search(list, query).first?.number }

    @Test func spellingsOfTheName() {
        let allah = allah
        #expect(first(allah, "Latif") == 30)
        #expect(first(allah, "lateef") == 30)
        #expect(first(allah, "Al-Lateef") == 30)
        #expect(first(allah, "lateif") == 30)
        #expect(first(allah, "rahman") == 1)
        #expect(first(allah, "rahim") == 2)
        #expect(first(nabi, "muhamad") == 1)
    }

    @Test func arabicAndUrduLetters() {
        #expect(first(allah, "لطیف") == 30)
        #expect(first(allah, "اللطيف") == 30)
        #expect(first(nabi, "محمد") == 1)
    }

    @Test func numbers() {
        #expect(AsmaSearch.search(allah, "56").map(\.number) == [56])
        #expect(AsmaSearch.search(allah, "۵۶").map(\.number) == [56])
    }

    @Test func meanings() {
        #expect(first(allah, "merciful") == 2)
        #expect(first(allah, "mercifull") == 2)
        #expect(first(allah, "مہربان") == 1)
        #expect(first(nabi, "lamp") == 54)
    }

    @Test func nothingForNonsense() {
        #expect(AsmaSearch.search(allah, "zzqx").isEmpty)
    }
}
