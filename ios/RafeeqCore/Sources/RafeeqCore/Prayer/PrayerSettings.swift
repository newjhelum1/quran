import Foundation

/*
 * The prayer settings, as the Android app's data/prayer/PrayerSettings.kt: stored
 * by the same names, with the same defaults. `labelKey` names the text in the
 * app's strings (the Android app's string resources, by the same keys).
 */

public enum PrayerCalcMethod: String, CaseIterable, Sendable {
    case muslimWorldLeague = "muslim_world_league"
    case egyptian
    case karachi
    case ummAlQura = "umm_al_qura"
    case dubai
    case moonSightingCommittee = "moon_sighting_committee"
    case northAmerica = "north_america"
    case kuwait
    case qatar
    case singapore
    case turkey
    case tehran
    case jafari

    public var stored: String { rawValue }

    public var labelKey: String {
        switch self {
        case .muslimWorldLeague: "calcMethodMWL"
        case .egyptian: "calcMethodEgyptian"
        case .karachi: "calcMethodKarachi"
        case .ummAlQura: "calcMethodUmmAlQura"
        case .dubai: "calcMethodDubai"
        case .moonSightingCommittee: "calcMethodMoonsighting"
        case .northAmerica: "calcMethodNorthAmerica"
        case .kuwait: "calcMethodKuwait"
        case .qatar: "calcMethodQatar"
        case .singapore: "calcMethodSingapore"
        case .turkey: "calcMethodTurkey"
        case .tehran: "calcMethodTehran"
        case .jafari: "calcMethodJafari"
        }
    }

    /// The Flutter app's calculationParametersFor.
    public func parameters() -> CalculationParameters {
        switch self {
        case .muslimWorldLeague: CalculationMethod.muslimWorldLeague.parameters()
        case .egyptian: CalculationMethod.egyptian.parameters()
        case .karachi: CalculationMethod.karachi.parameters()
        case .ummAlQura: CalculationMethod.ummAlQura.parameters()
        case .dubai: CalculationMethod.dubai.parameters()
        case .moonSightingCommittee: CalculationMethod.moonSightingCommittee.parameters()
        case .northAmerica: CalculationMethod.northAmerica.parameters()
        case .kuwait: CalculationMethod.kuwait.parameters()
        case .qatar: CalculationMethod.qatar.parameters()
        case .singapore: CalculationMethod.singapore.parameters()
        case .turkey: CalculationMethod.turkey.parameters()
        case .tehran: CalculationMethod.tehran.parameters()
        case .jafari: CalculationParameters(.other, 16.0, ishaAngle: 14.0, maghribAngle: 4.0)
        }
    }

    public static func of(_ stored: String?) -> PrayerCalcMethod { allCases.first { $0.stored == stored } ?? .karachi }
}

public enum AsrMethod: String, CaseIterable, Sendable {
    case hanafi
    case standard = "others"

    public var stored: String { rawValue }
    public var labelKey: String { self == .hanafi ? "asrMethodHanafi" : "asrMethodStandard" }

    public static func of(_ stored: String?) -> AsrMethod { allCases.first { $0.stored == stored } ?? .hanafi }
}

public enum HighLatitude: String, CaseIterable, Sendable {
    case angleBased
    case middleOfTheNight
    case oneSeventh

    public var stored: String { rawValue }

    public var labelKey: String {
        switch self {
        case .angleBased: "highLatAngleBased"
        case .middleOfTheNight: "highLatMiddleNight"
        case .oneSeventh: "highLatOneSeventh"
        }
    }

    public var rule: HighLatitudeRule {
        switch self {
        case .angleBased: .twilightAngle
        case .middleOfTheNight: .middleOfTheNight
        case .oneSeventh: .seventhOfTheNight
        }
    }

    public static func of(_ stored: String?) -> HighLatitude { allCases.first { $0.stored == stored } ?? .angleBased }
}

public enum TimeFormat: String, CaseIterable, Sendable {
    case twelveHour
    case twentyFourHour

    public var stored: String { rawValue }
    public var labelKey: String { self == .twelveHour ? "timeFormat12Hour" : "timeFormat24Hour" }

    public static func of(_ stored: String?) -> TimeFormat { allCases.first { $0.stored == stored } ?? .twelveHour }
}

/// The Flutter app's UserLocation.
public struct UserLocation: Hashable, Sendable {
    public var latitude: Double
    public var longitude: Double
    public var city: String?
    public var country: String?
    public var countryCode: String?
    /// "automatic" or "manual".
    public var source: String?

    public init(latitude: Double, longitude: Double, city: String? = nil, country: String? = nil, countryCode: String? = nil, source: String? = nil) {
        self.latitude = latitude
        self.longitude = longitude
        self.city = city
        self.country = country
        self.countryCode = countryCode
        self.source = source
    }

    public var coordinates: Coordinates { Coordinates(latitude, longitude) }
}

/// Prayer times for [date] at [location], with the Flutter app's parameters.
public func prayerTimes(
    _ location: UserLocation,
    _ date: LocalDate,
    _ method: PrayerCalcMethod,
    _ asr: AsrMethod,
    _ highLatitude: HighLatitude,
    zone: TimeZone = .current
) -> PrayerTimes {
    // The Flutter app's madhabFor: Jafari always uses the single shadow.
    let madhab: Madhab = (method == .jafari || asr == .standard) ? .shafi : .hanafi
    let parameters = method.parameters().with(madhab: madhab, rule: highLatitude.rule)
    return PrayerTimes(location.coordinates, date, parameters, zone: zone)
}
