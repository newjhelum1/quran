import SwiftUI

/// Every country, searchable with the system's search field; the chosen one is ticked.
struct CountryListView: View {
    let selected: Country?
    let pick: (Country) -> Void
    @State private var countries: SheetLoad<[Country]> = .loading
    @State private var query = ""
    @State private var attempt = 0

    var body: some View {
        SheetPickerList(state: countries, query: $query, label: \.name, isSelected: isSelected, retry: { attempt += 1 }, pick: pick)
            .navigationTitle(tr("selectCountry"))
            .navigationBarTitleDisplayMode(.inline)
            .task(id: attempt) {
                countries = .loading
                do { countries = .ready(try await LocationService.shared.allCountries()) } catch { countries = .failed }
            }
    }

    private func isSelected(_ country: Country) -> Bool {
        guard let selected else { return false }
        if !selected.code.isEmpty { return country.code == selected.code }
        return country.name.caseInsensitiveCompare(selected.name) == .orderedSame
    }
}
