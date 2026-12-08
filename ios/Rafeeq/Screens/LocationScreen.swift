import RafeeqCore
import SwiftUI

/// The manual choice while the location screen and its pickers are open:
/// the pickers fill it in, and choosing a city saves it.
@MainActor @Observable
final class LocationDraft {
    static let shared = LocationDraft()
    var country: Country?
    var city: String?
    var manualExpanded = false
    var updatingManual = false

    func reset() {
        let saved = RafeeqCore.Settings.shared.location
        country = saved?.country.map { Country(name: $0, code: saved?.countryCode ?? "") }
        city = saved?.city
        manualExpanded = saved?.source == "manual"
        updatingManual = false
    }
}

/// Automatic or manual location.
struct LocationScreen: View {
    @State private var draft = LocationDraft.shared
    @State private var updatingAutomatic = false
    @Environment(\.openURL) private var openURL

    var body: some View {
        let location = RafeeqCore.Settings.shared.location
        PushedScreen(title: tr("location")) {
            LocationOptionCard(
                icon: .myLocation,
                title: tr("allowLocation"),
                description: tr("allowLocationDescription"),
                selected: location?.source == "automatic",
                loading: updatingAutomatic
            ) {
                guard !updatingAutomatic else { return }
                // Denied for good: the system no longer asks, so open the app's settings.
                if LocationService.shared.status == .denied {
                    Toast.show(tr("locationPermissionDenied"))
                    openURL(URL(string: UIApplication.openSettingsURLString)!)
                    return
                }
                updatingAutomatic = true
                Task {
                    let result = await LocationService.shared.locate().value
                    updatingAutomatic = false
                    if result == .updated { draft.reset() }
                    Toast.show(result.message)
                }
            }
            ManualLocationCard(draft: draft, selected: location?.source == "manual")
        }
        .onAppear { if !draft.updatingManual { draft.reset() } }
    }
}

/// The manual option: a country and a city, chosen from lists.
struct ManualLocationCard: View {
    let draft: LocationDraft
    let selected: Bool
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p

    var body: some View {
        LocationOptionCard(
            icon: .locationSlash,
            title: tr("manualLocation"),
            description: tr("manualLocationDescription"),
            selected: selected,
            action: { withAnimation(Motion.easeOut(Motion.page)) { draft.manualExpanded.toggle() } }
        ) {
            if draft.manualExpanded {
                VStack(alignment: .leading, spacing: 0) {
                    Txt(tr("selectLocation"), 15, selected ? p.selectedTitle : p.title, .semibold)
                        .padding(.top, 16)
                        .padding(.bottom, 12)
                    ManualLocationField(value: draft.country?.name, placeholder: tr("selectCountry"), onSelectedSurface: selected) {
                        nav.push(.countryPicker)
                    }
                    ManualLocationField(
                        value: draft.city, placeholder: tr("selectCity"), onSelectedSurface: selected,
                        enabled: draft.country != nil && !draft.updatingManual, loading: draft.updatingManual
                    ) { nav.push(.cityPicker) }
                        .padding(.top, 8)
                }
                .transition(.opacity)
            }
        }
    }
}

struct LocationOptionCard<Expanded: View>: View {
    let icon: Glyph
    let title: String
    let description: String
    let selected: Bool
    var loading = false
    let action: () -> Void
    @ViewBuilder var expanded: () -> Expanded
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Icon(icon, selected ? p.selectedCard : p.accent, 23)
                    .frame(width: 40, height: 40)
                    .background(selected ? p.selectedTitle : .clear, in: Circle())
                VStack(alignment: .leading, spacing: 3) {
                    Txt(title, 15, selected ? p.selectedTitle : p.title, .semibold)
                    Txt(description, 14, selected ? p.selectedSubtitle : p.subtitle, leading: 14 * 0.25)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if loading {
                    Spinner(color: selected ? p.selectedTitle : p.accent)
                } else if selected {
                    Icon(.check, p.selectedCard, 14)
                        .frame(width: 20, height: 20)
                        .background(p.selectedTitle, in: Circle())
                }
            }
            .padding(16)
            .contentShape(Rectangle())
            .pressable(action)
            expanded()
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
        }
        .background(selected ? p.selectedCard : p.card, in: RoundedRectangle(cornerRadius: 12))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .animation(Motion.easeOut(Motion.fast), value: selected)
    }
}

extension LocationOptionCard where Expanded == EmptyView {
    init(icon: Glyph, title: String, description: String, selected: Bool, loading: Bool = false, action: @escaping () -> Void) {
        self.init(icon: icon, title: title, description: description, selected: selected, loading: loading, action: action) { EmptyView() }
    }
}

struct ManualLocationField: View {
    let value: String?
    let placeholder: String
    let onSelectedSurface: Bool
    var enabled = true
    var loading = false
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        HStack {
            Group {
                if let value {
                    Txt(value, 14, onSelectedSurface ? p.selectedTitle : p.title, family: .sans, lines: 1)
                } else {
                    Txt(placeholder, 14, onSelectedSurface ? p.selectedSubtitle : p.subtitle, lines: 1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if loading {
                Spinner(color: onSelectedSurface ? p.selectedTitle : p.accent, size: 18)
            } else {
                Icon(.arrowDown, onSelectedSurface ? p.selectedSubtitle : p.subtitle, 22)
            }
        }
        .padding(.horizontal, 12)
        .frame(height: 48)
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(onSelectedSurface ? p.selectedSubtitle : p.accent, lineWidth: 1))
        .contentShape(Rectangle())
        .opacity(enabled ? 1 : 0.5)
        .onTapGesture { if enabled { action() } }
    }
}

// ---------- Pickers ----------

private enum Loaded<T> {
    case loading, failed, ready(T)
}

struct CountryPickerScreen: View {
    @Environment(Navigator.self) private var nav
    @State private var attempt = 0
    @State private var countries: Loaded<[Country]> = .loading
    private let draft = LocationDraft.shared

    var body: some View {
        LocationPicker(
            title: tr("selectCountry"), state: countries, retry: { attempt += 1 }, label: \.name,
            isSelected: { country in
                if let code = draft.country?.code, !code.isEmpty { return country.code == code }
                return country.name.caseInsensitiveCompare(draft.country?.name ?? "") == .orderedSame
            }
        ) { country in
            if country.code != draft.country?.code { draft.city = nil }
            draft.country = country
            draft.manualExpanded = true
            nav.pop()
        }
        .task(id: attempt) {
            countries = .loading
            do { countries = .ready(try await LocationService.shared.allCountries()) } catch { countries = .failed }
        }
    }
}

struct CityPickerScreen: View {
    @Environment(Navigator.self) private var nav
    @State private var attempt = 0
    @State private var cities: Loaded<[String]> = .loading
    @State private var country = LocationDraft.shared.country
    private let draft = LocationDraft.shared

    var body: some View {
        LocationPicker(
            title: tr("selectCity"), state: cities, retry: { attempt += 1 }, label: { $0 },
            isSelected: { $0.caseInsensitiveCompare(draft.city ?? "") == .orderedSame }
        ) { city in
            guard let chosen = country else { return }
            draft.city = city
            draft.updatingManual = true
            nav.pop()
            Task {
                let updated = await LocationService.shared.setManual(chosen, city)
                draft.updatingManual = false
                Toast.show(tr(updated ? "locationUpdated" : "locationNotFound"))
            }
        }
        .task(id: attempt) {
            cities = .loading
            do {
                // An old location may have the country's name but no code: find it by name.
                guard let chosen = country else { throw URLError(.unknown) }
                var resolved = chosen
                if chosen.code.isEmpty {
                    let name = chosen.name.trimmingCharacters(in: .whitespaces)
                    guard let found = try await LocationService.shared.allCountries().first(where: { $0.name.caseInsensitiveCompare(name) == .orderedSame })
                    else { throw URLError(.unknown) }
                    resolved = found
                }
                country = resolved
                draft.country = resolved
                var list = try await LocationService.shared.cities(resolved.code)
                // Keep the saved city in the list even when the dataset spells it differently.
                if let saved = draft.city, !list.contains(where: { $0.caseInsensitiveCompare(saved) == .orderedSame }) {
                    list.insert(saved, at: 0)
                }
                cities = .ready(list)
            } catch {
                cities = .failed
            }
        }
    }
}

/// A searchable list.
private struct LocationPicker<T>: View {
    let title: String
    let state: Loaded<[T]>
    let retry: () -> Void
    let label: (T) -> String
    let isSelected: (T) -> Bool
    let pick: (T) -> Void
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @State private var query = ""

    var body: some View {
        VStack(spacing: 0) {
            AppBar(title, onBack: { nav.pop() })
            SearchField(text: $query, hint: tr("search"))
            switch state {
            case .loading:
                Spinner(color: p.accent, size: 36, stroke: 3).frame(maxWidth: .infinity, maxHeight: .infinity)
            case .failed:
                VStack(spacing: 0) {
                    Icon(.cloudOff, p.subtitle, 36)
                    Txt(tr("locationDataLoadError"), 14, p.subtitle, family: .sans, align: .center).padding(.top, 12)
                    Txt(tr("retry"), 14, p.checkForeground, .medium)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 10)
                        .background(p.accent, in: Capsule())
                        .pressable(retry)
                        .padding(.top, 16)
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .ready(let all):
                let q = query.trimmingCharacters(in: .whitespaces).lowercased()
                let filtered = q.isEmpty ? all : all.filter { label($0).lowercased().contains(q) }
                if filtered.isEmpty {
                    Txt(tr("noResultsFound"), 14, p.subtitle, family: .sans).frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(filtered.indices, id: \.self) { i in
                                let item = filtered[i]
                                PickerRow(title: label(item), selected: isSelected(item)) { pick(item) }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.top, 8)
                        .padding(.bottom, screenBottomPadding)
                        .frame(maxWidth: 760)
                        .frame(maxWidth: .infinity)
                    }
                    .scrollDismissesKeyboard(.immediately)
                }
            }
        }
        .background(p.background)
    }
}

private struct PickerRow: View {
    let title: String
    let selected: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 12) {
            Txt(title, 16, p.title, .semibold, family: .sans, lines: 1).frame(maxWidth: .infinity, alignment: .leading)
            if selected {
                Icon(.checkMark, p.checkForeground, 15)
                    .frame(width: 24, height: 24)
                    .background(p.accent, in: Circle())
            }
        }
        .padding(.horizontal, 8)
        .frame(height: 56)
        .contentShape(Rectangle())
        .onTapGesture(perform: action)
    }
}

/// The picker search box: a rounded outline that takes the accent while typing.
struct SearchField: View {
    @Binding var text: String
    let hint: String
    @FocusState private var focused: Bool
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        HStack {
            TextField("", text: $text, prompt: Text(hint).foregroundStyle(p.subtitle))
                .font(language == .urdu ? AppFont.urdu(15) : AppFont.sans(15))
                .foregroundStyle(p.title)
                .focused($focused)
                .submitLabel(.search)
                .autocorrectionDisabled()
            Icon(.search, p.subtitle, 24)
        }
        .padding(.leading, 16)
        .padding(.trailing, 8)
        .frame(height: 52)
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(focused ? p.accent : p.divider, lineWidth: focused ? 1.5 : 1))
        .animation(Motion.easeOut(Motion.fast), value: focused)
        .frame(maxWidth: 760)
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }
}
