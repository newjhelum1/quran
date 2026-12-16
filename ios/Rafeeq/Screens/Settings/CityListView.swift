import SwiftUI

/// A country's cities, searchable with the system's search field; the saved one is ticked.
struct CityListView: View {
    let country: Country
    let selected: String?
    let pick: (String) -> Void
    @State private var cities: SheetLoad<[String]> = .loading
    @State private var query = ""
    @State private var attempt = 0

    var body: some View {
        SheetPickerList(state: cities, query: $query, label: { $0 }, isSelected: isSelected, retry: { attempt += 1 }, pick: pick)
            .navigationTitle(country.name)
            .navigationBarTitleDisplayMode(.inline)
            .task(id: attempt) { await load() }
    }

    private func isSelected(_ city: String) -> Bool {
        city.caseInsensitiveCompare(selected ?? "") == .orderedSame
    }

    private func load() async {
        cities = .loading
        do {
            // An old location may have the country's name but no code: find it by name.
            var code = country.code
            if code.isEmpty {
                let name = country.name.trimmingCharacters(in: .whitespaces)
                guard let found = try await LocationService.shared.allCountries().first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame })
                else { throw URLError(.unknown) }
                code = found.code
            }
            var list = try await LocationService.shared.cities(code)
            // Keep the saved city even when the list spells it differently.
            if let selected, !list.contains(where: { $0.caseInsensitiveCompare(selected) == .orderedSame }) {
                list.insert(selected, at: 0)
            }
            cities = .ready(list)
        } catch {
            cities = .failed
        }
    }
}
