import RafeeqCore

/// What the Qur'an tab's search found: surahs (by name in English, Urdu or Arabic, in loose
/// spellings, by meaning, number or ayah count), juz (by number or name), bookmarks, and an
/// ayah given as "2:255".
struct QuranTabFound {
    var ayah: (Surah, Int)?
    var surahs: [Surah] = []
    var juz: [Int] = []
    var bookmarks: [(Surah, Ayah)] = []
    var isEmpty: Bool { ayah == nil && surahs.isEmpty && juz.isEmpty && bookmarks.isEmpty }
}

private let surahWords: Set<String> = ["surah", "surat", "sura", "surha", "soorah", "سورت", "سورہ", "سوره", "سورة"]
private let juzWords: Set<String> = ["juz", "juzz", "para", "parah", "parha", "sipara", "siparah", "پارہ", "پاره", "سپارہ", "جز", "جزء"]
private let ayahWords: Set<String> = ["ayah", "ayahs", "ayat", "ayaat", "ayats", "aayat", "verse", "verses", "آیات", "آیت", "ايات", "آيات"]

@MainActor
func quranTabSearch(_ query: String, _ quran: QuranText) -> QuranTabFound {
    let words = SearchText.fold(query).split(separator: " ").map(String.init)
    if words.isEmpty { return QuranTabFound() }
    let surahOnly = words.contains { surahWords.contains($0) }
    let juzOnly = words.contains { juzWords.contains($0) }
    let byCount = words.contains { ayahWords.contains($0) }
    let rest = words.filter { !surahWords.contains($0) && !juzWords.contains($0) && !ayahWords.contains($0) }
    let numbers = rest.compactMap { Int($0) }
    let marks = bookmarkedAyahs(quran)
    var found = QuranTabFound()

    // "2:255", "2 255": that ayah.
    if numbers.count == 2 && rest.count == 2, (1...114).contains(numbers[0]) {
        let s = quran.surahs[numbers[0] - 1]
        if (1...s.ayahs.count).contains(numbers[1]) { found.ayah = (s, numbers[1]) }
        found.bookmarks = marks.filter { $0.0.number == numbers[0] && $0.1.numberInSurah == numbers[1] }
        return found
    }

    // A number: the surah and juz of that number, and surahs with that many ayahs.
    if numbers.count == 1 && rest.count == 1, let n = numbers.first {
        if !juzOnly && !byCount && (1...114).contains(n) { found.surahs.append(quran.surahs[n - 1]) }
        if !juzOnly { found.surahs += quran.surahs.filter { $0.ayahs.count == n && !found.surahs.contains($0) } }
        if !surahOnly && !byCount && (1...30).contains(n) { found.juz = [n] }
        if !juzOnly && !byCount { found.bookmarks = marks.filter { $0.0.number == n } }
        return found
    }
    if rest.isEmpty {
        // Only "surah", "para" or "ayat": all of that kind.
        if juzOnly { found.juz = Array(1...30) } else { found.surahs = quran.surahs }
        return found
    }

    func names(_ text: String) -> QuranTabFound {
        var f = QuranTabFound()
        let urdu = SearchText.hasArabic(text)
        if !juzOnly {
            f.surahs = quran.surahs
                .map { s in (s, Fuzzy.score(text, s.englishName, s.englishNameTranslation, SurahNames.urdu[s.number], SurahNames.urduMeanings[s.number], s.name)) }
                .filter { $0.1 >= 64 }
                .sorted { $0.1 > $1.1 }
                .map(\.0)
        }
        if !surahOnly {
            f.juz = (1...30).filter { j in
                Fuzzy.score(text, JuzNames.urdu[j - 1], j - 1 < JuzNames.english.count ? JuzNames.english[j - 1] : "") >= 75
            }
        }
        if !juzOnly {
            // Bookmarks: by their surah's name, or the words of the ayah itself.
            let ids = Set(f.surahs.map(\.number))
            let folded = SearchText.fold(text)
            f.bookmarks = marks.filter { m in
                ids.contains(m.0.number) || (urdu && folded.count >= 2 && SearchText.fold(m.1.text).contains(folded))
            }
        }
        return f
    }
    let text = rest.joined(separator: " ")
    found = names(text)
    // Nothing for the words together: what each word finds on its own ("surat maida", "mulk tilawat").
    if found.isEmpty && rest.count > 1 {
        for word in rest {
            let f = names(word)
            found.surahs += f.surahs.filter { s in !found.surahs.contains(s) }
            found.juz += f.juz.filter { !found.juz.contains($0) }
            found.bookmarks += f.bookmarks.filter { b in !found.bookmarks.contains { $0.1.number == b.1.number } }
        }
    }
    return found
}

/// The ayahs bookmarked, in mushaf order.
@MainActor
func bookmarkedAyahs(_ quran: QuranText) -> [(Surah, Ayah)] {
    RafeeqCore.Settings.shared.bookmarks
        .compactMap { b -> (Surah, Ayah)? in
            guard b.surah >= 1, b.surah <= quran.surahs.count else { return nil }
            let s = quran.surah(b.surah)
            return s.ayahs.first { $0.numberInSurah == b.ayah }.map { (s, $0) }
        }
        .sorted { ($0.0.number, $0.1.numberInSurah) < ($1.0.number, $1.1.numberInSurah) }
}
