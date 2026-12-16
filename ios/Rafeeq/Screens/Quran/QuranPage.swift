/// What the Qur'an tab lists, chosen in the segmented control under its title.
enum QuranPage: Int, CaseIterable, Identifiable {
    case surahs, juz, bookmarks

    var id: Int { rawValue }

    var labelKey: String {
        switch self {
        case .surahs: "surah"
        case .juz: "juz"
        case .bookmarks: "bookmarks"
        }
    }
}
