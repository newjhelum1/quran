/// One choice on a settings sheet, with an optional second line (a Hijri correction's date).
struct SheetOption: Identifiable {
    let id: String
    let title: String
    var subtitle: String?
    let apply: @MainActor () -> Void
}
