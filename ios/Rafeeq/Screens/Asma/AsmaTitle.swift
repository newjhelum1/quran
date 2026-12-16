/// The name of a list of names, as on Explore: Asma'ul Husna or Asma'un Nabi.
@MainActor func asmaTitle(nabi: Bool) -> String {
    tr(nabi ? "exploreAsmaUnNabi" : "asmaulhusna")
}
