import Foundation
import RafeeqCore

/// The data that ships in the app, read once and kept: the Quran, the 16 line
/// mushaf, the names, the translations and the search texts.
actor AppData {
    static let shared = AppData()

    private let assets = Bundle.main.resourceURL!
    let editions: Editions
    private var quranText: QuranText?
    private var sixteenLine: SixteenLineQuran?
    private var indoPak: [Int: String]?
    private var searchTexts: QuranSearch.Texts?
    private var names: (allah: [AsmaName], nabi: [AsmaName])?

    private init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        editions = Editions(assets: Bundle.main.resourceURL!, cache: support)
    }

    func quran() throws -> QuranText {
        if let quranText { return quranText }
        let loaded = try QuranText.load(from: assets.appendingPathComponent("quran.json"))
        quranText = loaded
        return loaded
    }

    func sixteenLineQuran() throws -> SixteenLineQuran {
        if let sixteenLine { return sixteenLine }
        let loaded = try SixteenLineQuran.load(from: assets.appendingPathComponent("quran_16_line.json"))
        sixteenLine = loaded
        return loaded
    }

    /// The reader's IndoPak text by surah * 1000 + ayah.
    func indoPakText() throws -> [Int: String] {
        if let indoPak { return indoPak }
        let built = IndoPakText.build(try sixteenLineQuran())
        indoPak = built
        return built
    }

    func quranSearch() async throws -> QuranSearch.Texts {
        if let searchTexts { return searchTexts }
        let loaded = await QuranSearch.Texts.load(quran: try quran(), editions: editions)
        searchTexts = loaded
        return loaded
    }

    /// Allah's 99 names and the Prophet's ﷺ.
    func asma() throws -> (allah: [AsmaName], nabi: [AsmaName]) {
        if let names { return names }
        let loaded = (
            try AsmaName.load(from: assets.appendingPathComponent("asma_ul_husna.json"), nabi: false),
            try AsmaName.load(from: assets.appendingPathComponent("asma_un_nabi.json"), nabi: true)
        )
        names = loaded
        return loaded
    }
}

extension AppData {
    /// Reads the Quran and builds the search texts in the background at launch, so the
    /// first search is quick.
    func warmUp() async {
        _ = try? quran()
        _ = try? await quranSearch()
    }
}
