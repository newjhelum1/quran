import RafeeqCore
import SwiftUI

/// Location, as an iOS sheet with its own navigation: where the app is now, the phone's own
/// position, or a country and city picked from searchable lists pushed inside the sheet.
struct NativeLocationSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.palette) private var p
    @State private var path: [LocationSheetRoute] = []
    /// The country for the manual choice: the saved one until another is picked.
    @State private var country: Country?
    @State private var locating = false
    @State private var saving = false
    /// Why locating or saving failed, in an alert.
    @State private var problem = ""
    @State private var showingProblem = false

    var body: some View {
        let location = RafeeqCore.Settings.shared.location
        let manual = location?.source == "manual"
        NavigationStack(path: $path) {
            List {
                Section {
                    LabeledContent {
                        if location != nil {
                            Text(tr(manual ? "locationSourceManual" : "locationSourceAutomatic"))
                                .settingsFont(.body)
                        }
                    } label: {
                        Label {
                            Text(locationLabel()).settingsFont(.body)
                        } icon: {
                            Image(systemName: "mappin.and.ellipse").foregroundStyle(p.accent)
                        }
                    }
                }

                Section {
                    Button(action: locate) {
                        LabeledContent {
                            if locating {
                                ProgressView()
                            } else if location != nil && !manual {
                                Image(systemName: "checkmark").foregroundStyle(p.accent).bold()
                            }
                        } label: {
                            Label {
                                Text(tr("allowLocation")).settingsFont(.body).foregroundStyle(Color.primary)
                            } icon: {
                                Image(systemName: "location").foregroundStyle(p.accent)
                            }
                        }
                    }
                    .disabled(locating)
                } footer: {
                    Text(tr("allowLocationDescription")).settingsFont(.footnote)
                }

                Section {
                    NavigationLink(value: LocationSheetRoute.countries) {
                        LabeledContent {
                            Text(country?.name ?? tr("selectCountry")).settingsFont(.body)
                        } label: {
                            Text(tr("country")).settingsFont(.body)
                        }
                    }
                    NavigationLink(value: country.map { LocationSheetRoute.cities($0) }) {
                        LabeledContent {
                            if saving {
                                ProgressView()
                            } else {
                                Text(cityShown(location) ?? tr("selectCity")).settingsFont(.body)
                            }
                        } label: {
                            Text(tr("city")).settingsFont(.body)
                        }
                    }
                    .disabled(country == nil || saving)
                } header: {
                    Text(tr("manualLocation")).settingsFont(.footnote)
                } footer: {
                    Text(tr("manualLocationDescription")).settingsFont(.footnote)
                }
            }
            .contentMargins(.horizontal, 12, for: .scrollContent)
            .navigationTitle(tr("location"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("done")) { dismiss() }
                }
            }
            .navigationDestination(for: LocationSheetRoute.self) { route in
                switch route {
                case .countries:
                    CountryListView(selected: country) { picked in
                        country = picked
                        // Straight on to its cities.
                        path = [.cities(picked)]
                    }
                case .cities(let chosen):
                    CityListView(country: chosen, selected: cityShown(location)) { city in save(chosen, city) }
                }
            }
            .alert(problem, isPresented: $showingProblem) {}
        }
        .tint(p.accent)
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .followsAppSettings()
        .onAppear {
            guard country == nil, let saved = location?.country else { return }
            country = Country(name: saved, code: location?.countryCode ?? "")
        }
    }

    /// The saved city, while the country shown is still the saved one.
    private func cityShown(_ location: UserLocation?) -> String? {
        guard let location, location.country == country?.name else { return nil }
        return location.city
    }

    private func locate() {
        // Turned off for good: the system no longer asks, so open the app's settings.
        if LocationService.shared.status == .denied {
            if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            return
        }
        locating = true
        Task {
            let result = await LocationService.shared.locate().value
            locating = false
            if result == .updated {
                let saved = RafeeqCore.Settings.shared.location
                country = saved?.country.map { Country(name: $0, code: saved?.countryCode ?? "") }
            } else {
                problem = result.message
                showingProblem = true
            }
        }
    }

    private func save(_ chosen: Country, _ city: String) {
        path = []
        saving = true
        Task {
            let updated = await LocationService.shared.setManual(chosen, city)
            saving = false
            if !updated {
                problem = tr("locationNotFound")
                showingProblem = true
            }
        }
    }
}
