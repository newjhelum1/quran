/// The 16 line index's two pages: the surahs and the juz.
enum SixteenLineTab: Int, CaseIterable, Identifiable {
    case surah, juz

    var id: Int { rawValue }
}
