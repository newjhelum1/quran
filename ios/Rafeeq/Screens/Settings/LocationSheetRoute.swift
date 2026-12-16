/// The pages inside the location sheet: the countries, then a country's cities.
enum LocationSheetRoute: Hashable {
    case countries
    case cities(Country)
}
