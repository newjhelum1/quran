/// A tab's icon: one of the icon fonts', an SF Symbol, Rafeeq's wordmark, or the Qur'an tab's
/// round calligraphy.
enum TabIcon: Hashable {
    case glyph(Glyph)
    case symbol(String)
    case wordmark
    case quranMark
}
