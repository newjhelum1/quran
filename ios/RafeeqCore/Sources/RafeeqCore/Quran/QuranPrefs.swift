import Foundation

/// The reader's backgrounds, stored by index as the Flutter AyahViewMode.
public enum AyahViewMode: Int, CaseIterable, Sendable {
    case `default`, paperLight, paperCream, paperDark, paperWood, paperAged, gradientBlue, gradientPurple, gradientGreen

    public static func of(_ index: Int?) -> AyahViewMode { AyahViewMode(rawValue: index ?? 0) ?? .default }
}

/// The Quran reader's settings, with the Flutter app's defaults.
public struct QuranViewSettings: Hashable, Sendable {
    public var arabicFontSize: Double = 28
    public var translationFontSize: Double = 16
    public var transliterationFontSize: Double = 14
    public var showTranslation = true
    public var showTransliteration = false
    public var translationEditionId = "en.asad"
    public var transliterationEditionId = "en.transliteration"
    public var arabicFontFamily = "PDMS Saleem Quran"
    public var translationFontFamily = "GoogleSans"
    public var viewMode = AyahViewMode.default
    public var continueToNextSurah = false
    public var surahRepeat = false
    public var autoHidePlayerControls = false

    public init() {}
}

/// A bookmarked ayah, stored as "surah:ayah".
public struct Bookmark: Hashable, Sendable {
    public let surah: Int
    public let ayah: Int

    public init(surah: Int, ayah: Int) {
        self.surah = surah
        self.ayah = ayah
    }

    public var key: String { "\(surah):\(ayah)" }

    public static func of(_ key: String) -> Bookmark? {
        let parts = key.split(separator: ":", omittingEmptySubsequences: false)
        guard parts.count == 2, let s = Int(parts[0]), let a = Int(parts[1]) else { return nil }
        return Bookmark(surah: s, ayah: a)
    }
}

/// The ayah-by-ayah reciters, in the Android app's order: the first is the default.
public enum Reciter: String, CaseIterable, Sendable {
    case abdullahbasfar = "ar.abdullahbasfar"
    case abdurrahmaansudais = "ar.abdurrahmaansudais"
    case abdulsamad = "ar.abdulsamad"
    case shaatree = "ar.shaatree"
    case ahmedajamy = "ar.ahmedajamy"
    case alafasy = "ar.alafasy"
    case hanirifai = "ar.hanirifai"
    case husary = "ar.husary"
    case husarymujawwad = "ar.husarymujawwad"
    case hudhaify = "ar.hudhaify"
    case ibrahimakhbar = "ar.ibrahimakhbar"
    case mahermuaiqly = "ar.mahermuaiqly"
    case muhammadayyoub = "ar.muhammadayyoub"
    case muhammadjibreel = "ar.muhammadjibreel"
    case saoodshuraym = "ar.saoodshuraym"
    case parhizgar = "ar.parhizgar"
    case aymanswoaid = "ar.aymanswoaid"
    case yasserAlDousaryAyahs = "ar.yasseraldousary"

    public var identifier: String { rawValue }

    private var info: (native: String, english: String, bitrate: Int) {
        switch self {
        case .abdullahbasfar: ("عبد الله بصفر", "Abdullah Basfar", 64)
        case .abdurrahmaansudais: ("عبدالرحمن السديس", "Abdurrahmaan As-Sudais", 64)
        case .abdulsamad: ("عبدالباسط عبدالصمد", "Abdul Samad", 64)
        case .shaatree: ("أبو بكر الشاطري", "Abu Bakr Ash-Shaatree", 64)
        case .ahmedajamy: ("أحمد بن علي العجمي", "Ahmed ibn Ali al-Ajamy", 64)
        case .alafasy: ("مشاري العفاسي", "Alafasy", 64)
        case .hanirifai: ("هاني الرفاعي", "Hani Rifai", 64)
        case .husary: ("محمود خليل الحصري", "Husary", 64)
        case .husarymujawwad: ("محمود خليل الحصري (المجود)", "Husary (Mujawwad)", 64)
        case .hudhaify: ("علي بن عبدالرحمن الحذيفي", "Hudhaify", 64)
        case .ibrahimakhbar: ("إبراهيم الأخضر", "Ibrahim Akhdar", 32)
        case .mahermuaiqly: ("ماهر المعيقلي", "Maher Al Muaiqly", 64)
        case .muhammadayyoub: ("محمد أيوب", "Muhammad Ayyoub", 128)
        case .muhammadjibreel: ("محمد جبريل", "Muhammad Jibreel", 128)
        case .saoodshuraym: ("سعود الشريم", "Saood bin Ibraaheem Ash-Shuraym", 64)
        case .parhizgar: ("شهریار پرهیزگار", "Parhizgar", 48)
        case .aymanswoaid: ("أيمن سويد", "Ayman Sowaid", 64)
        case .yasserAlDousaryAyahs: ("ياسر الدوسري", "Yasser Al Dousary", 64)
        }
    }

    public var nativeName: String { info.native }
    public var englishName: String { info.english }
    public var bitrate: Int { info.bitrate }

    /// The recording of one ayah ([ayah] is 1 to 6236 across the Quran).
    public func ayahLink(ayah: Int, surah: Int, ayahInSurah: Int) -> URL {
        let link = self == .yasserAlDousaryAyahs
            ? "https://the-quran-project.github.io/Quran-Audio/Data/4/\(surah)_\(ayahInSurah).mp3"
            : "https://cdn.islamic.network/quran/audio/\(bitrate)/\(identifier)/\(ayah).mp3"
        return URL(string: link)!
    }

    public static func of(_ identifier: String?) -> Reciter { allCases.first { $0.identifier == identifier } ?? .abdullahbasfar }
}
