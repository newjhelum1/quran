import RafeeqCore
import SwiftUI

/// Home's search: everything the app holds (screens and settings, prayer times, surahs, juz,
/// ayahs in Arabic, Urdu, English and transliteration, the names). Home owns it, so it runs
/// whether or not any results are on screen yet.
@MainActor @Observable final class HomeSearch {
    private(set) var quran: QuranText?
    private(set) var texts: QuranSearch.Texts?
    private var names: (allah: [AsmaName], nabi: [AsmaName])?
    private var loaded = false
    private(set) var sections: [ResultSection] = []
    /// The query the sections are for; nil until the first search is done.
    private(set) var resultsFor: String?

    /// Searches for [query] after a short pause, loading the Quran and the names the first time.
    func find(_ query: String, asmaUnNabi: Bool) async {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else {
            sections = []
            resultsFor = nil
            return
        }
        try? await Task.sleep(for: .milliseconds(80))
        if Task.isCancelled { return }
        if !loaded {
            names = try? await AppData.shared.asma()
            quran = try? await AppData.shared.quran()
            texts = try? await AppData.shared.quranSearch()
            loaded = true
            if Task.isCancelled { return }
        }
        let entries = appEntries(asmaUnNabi: asmaUnNabi)
        let allah = names?.allah ?? [], nabi = asmaUnNabi ? (names?.nabi ?? []) : []
        let quran = quran, texts = texts
        let found = await Task.detached(priority: .userInitiated) {
            searchEverything(query, entries, quran, texts, allah, nabi)
        }.value
        if Task.isCancelled { return }
        sections = found
        resultsFor = query
    }
}
