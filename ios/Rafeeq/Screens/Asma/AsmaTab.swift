/// The two pages of a list of names: all of them, and the ones kept.
enum AsmaTab: Int, CaseIterable, Identifiable {
    case all, favourites

    var id: Int { rawValue }
}
