import CoreLocation
import RafeeqCore

/// A country in the manual location picker.
struct Country: Hashable, Sendable {
    let name: String
    let code: String
}

/**
 * Finding and naming the user's location, as the Android app's LocationService:
 * the phone's position and Apple's geocoder, and countries and cities from the
 * same open dataset.
 */
@MainActor
final class LocationService: NSObject, CLLocationManagerDelegate {
    static let shared = LocationService()

    private static let data = "https://cdn.jsdelivr.net/gh/srestre/world-countries-cities-db@main"

    /// How a request for the phone's position ended, so the message can say why.
    enum Located: Sendable {
        case updated, noPermission, off, noFix

        @MainActor var message: String {
            switch self {
            case .updated: tr("locationUpdated")
            case .noPermission: tr("locationPermissionDenied")
            case .off: tr("locationServicesOff")
            case .noFix: tr("locationUnavailable")
            }
        }
    }

    private let manager = CLLocationManager()
    private var permissionWaiters: [CheckedContinuation<Void, Never>] = []
    private var fixWaiters: [CheckedContinuation<CLLocation?, Never>] = []
    private var running: Task<Located, Never>?
    private var countries: [Country]?
    private var cities: [String: [String]] = [:]

    override private init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var status: CLAuthorizationStatus { manager.authorizationStatus }
    var hasPermission: Bool { status == .authorizedWhenInUse || status == .authorizedAlways }

    /// Asks for permission when it was never asked; returns once the person has answered.
    func requestPermission() async {
        guard status == .notDetermined else { return }
        await withCheckedContinuation { continuation in
            permissionWaiters.append(continuation)
            manager.requestWhenInUseAuthorization()
        }
    }

    /**
     * Saves the phone's current position as the automatic location, named by the
     * geocoder. It runs on its own, so it finishes and saves even after the screen
     * that asked is gone; a second ask joins the first.
     */
    func locate() -> Task<Located, Never> {
        if let running { return running }
        let task = Task { () -> Located in
            defer { running = nil }
            await requestPermission()
            guard hasPermission else { return .noPermission }
            guard await Self.servicesOn() else { return .off }
            guard let position = await currentPosition() else { return .noFix }
            let place = await Self.reverseGeocode(position)
            RafeeqCore.Settings.shared.setLocation(UserLocation(
                latitude: position.coordinate.latitude,
                longitude: position.coordinate.longitude,
                city: place.flatMap(Self.cityOf),
                country: place?.country,
                countryCode: place?.isoCountryCode,
                source: "automatic"
            ))
            return .updated
        }
        running = task
        return task
    }

    /// Saves "[city], [country]" as the manual location. False when the geocoder cannot find it.
    func setManual(_ country: Country, _ city: String) async -> Bool {
        guard let match = await Self.forwardGeocode("\(city), \(country.name)")?.location else { return false }
        RafeeqCore.Settings.shared.setLocation(UserLocation(
            latitude: match.coordinate.latitude, longitude: match.coordinate.longitude,
            city: city, country: country.name, countryCode: country.code, source: "manual"
        ))
        return true
    }

    /// All countries, by name. Throws when offline.
    func allCountries() async throws -> [Country] {
        if let countries { return countries }
        let json = try await Self.get("\(Self.data)/metadata/countries.json")
        let list = ((try JSONSerialization.jsonObject(with: json)) as? [[String: Any]] ?? [])
            .compactMap { o -> Country? in
                guard let name = o["name"] as? String, let code = (o["iso2"] as? String)?.uppercased(), !name.isEmpty, !code.isEmpty else { return nil }
                return Country(name: name, code: code)
            }
            .sorted { $0.name < $1.name }
        countries = list
        return list
    }

    /// The cities of a country (ISO-2 [code]), sorted and without repeats. Throws when offline.
    func cities(_ code: String) async throws -> [String] {
        if let known = cities[code] { return known }
        guard code.count == 2, code.allSatisfy({ $0.isASCII && $0.isUppercase }) else { throw URLError(.badURL) }
        let json = try await Self.get("\(Self.data)/flat-cities/\(code).json")
        let names = ((try JSONSerialization.jsonObject(with: json)) as? [Any] ?? [])
            .compactMap { ($0 as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        let list = Array(Set(names)).sorted()
        cities[code] = list
        return list
    }

    // ---------- Internals ----------

    private static func get(_ url: String) async throws -> Data {
        var request = URLRequest(url: URL(string: url)!, timeoutInterval: 30)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }

    private nonisolated static func servicesOn() async -> Bool {
        await Task.detached { CLLocationManager.locationServicesEnabled() }.value
    }

    /// The first of these the geocoder gives, as the Android app picks the city.
    private static func cityOf(_ p: CLPlacemark) -> String? {
        [p.locality, p.subAdministrativeArea, p.administrativeArea, p.subLocality].compactMap { $0 }.first { !$0.isEmpty }
    }

    /// A fix from the last few minutes, else a new one; nil after 20 seconds.
    private func currentPosition() async -> CLLocation? {
        if let last = manager.location, -last.timestamp.timeIntervalSinceNow < 5 * 60 { return last }
        let timeout = Task {
            try? await Task.sleep(for: .seconds(20))
            if !Task.isCancelled { finishFix(manager.location) }
        }
        let fix = await withCheckedContinuation { continuation in
            fixWaiters.append(continuation)
            if fixWaiters.count == 1 { manager.requestLocation() }
        }
        timeout.cancel()
        return fix
    }

    private func finishFix(_ location: CLLocation?) {
        let waiters = fixWaiters
        fixWaiters = []
        waiters.forEach { $0.resume(returning: location) }
    }

    private static func reverseGeocode(_ location: CLLocation) async -> CLPlacemark? {
        try? await CLGeocoder().reverseGeocodeLocation(location).first
    }

    private static func forwardGeocode(_ query: String) async -> CLPlacemark? {
        try? await CLGeocoder().geocodeAddressString(query).first
    }

    // ---------- CLLocationManagerDelegate ----------

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            guard status != .notDetermined else { return }
            let waiters = permissionWaiters
            permissionWaiters = []
            waiters.forEach { $0.resume() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let last = locations.last
        Task { @MainActor in finishFix(last) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in finishFix(nil) }
    }
}
