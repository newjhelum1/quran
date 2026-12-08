import Foundation

/*
 * A line-for-line Swift port of the Android app's data/prayer/Adhan.kt, itself
 * a port of the Dart `adhan` package 2.0.0+1 (MIT, Riajul Islam, after Batoul
 * Apps' Adhan) that the Flutter app used, so every app shows the very same
 * times. Times are epoch milliseconds.
 *
 * Dart rounding is kept where it matters: `round()` rounds halves away from
 * zero and `~/` truncates toward zero (as Swift's Int division does).
 *
 * The same two deliberate differences from Dart as on Android: "twilight
 * angle" with a method that has an Isha interval and no Isha angle uses an Isha
 * night portion of 0, and a Maghrib angle the sun never reaches keeps Maghrib
 * at sunset. The tests check every other case against Dart.
 */

public struct Coordinates: Hashable, Sendable {
    public let latitude: Double
    public let longitude: Double

    public init(_ latitude: Double, _ longitude: Double) {
        self.latitude = latitude
        self.longitude = longitude
    }
}

public enum Madhab: Sendable {
    case shafi, hanafi

    var shadowLength: Double { self == .shafi ? 1.0 : 2.0 }
}

public enum HighLatitudeRule: Sendable {
    case middleOfTheNight, seventhOfTheNight, twilightAngle
}

public enum Prayer: Int, CaseIterable, Sendable {
    case none, fajr, sunrise, dhuhr, asr, maghrib, isha
}

public struct PrayerAdjustments: Hashable, Sendable {
    public var fajr = 0, sunrise = 0, dhuhr = 0, asr = 0, maghrib = 0, isha = 0

    public init(fajr: Int = 0, sunrise: Int = 0, dhuhr: Int = 0, asr: Int = 0, maghrib: Int = 0, isha: Int = 0) {
        self.fajr = fajr
        self.sunrise = sunrise
        self.dhuhr = dhuhr
        self.asr = asr
        self.maghrib = maghrib
        self.isha = isha
    }
}

public enum CalculationMethod: String, CaseIterable, Sendable {
    case muslimWorldLeague, egyptian, karachi, ummAlQura, dubai, moonSightingCommittee,
         northAmerica, kuwait, qatar, singapore, turkey, tehran, other

    public func parameters() -> CalculationParameters {
        switch self {
        case .muslimWorldLeague: CalculationParameters(self, 18.0, ishaAngle: 17.0, methodAdjustments: PrayerAdjustments(dhuhr: 1))
        case .egyptian: CalculationParameters(self, 19.5, ishaAngle: 17.5, methodAdjustments: PrayerAdjustments(dhuhr: 1))
        case .karachi: CalculationParameters(self, 18.0, ishaAngle: 18.0, methodAdjustments: PrayerAdjustments(dhuhr: 1))
        case .ummAlQura: CalculationParameters(self, 18.5, ishaInterval: 90)
        case .dubai: CalculationParameters(self, 18.2, ishaAngle: 18.2, methodAdjustments: PrayerAdjustments(sunrise: -3, dhuhr: 3, asr: 3, maghrib: 3))
        case .moonSightingCommittee: CalculationParameters(self, 18.0, ishaAngle: 18.0, methodAdjustments: PrayerAdjustments(dhuhr: 5, maghrib: 3))
        case .northAmerica: CalculationParameters(self, 15.0, ishaAngle: 15.0, methodAdjustments: PrayerAdjustments(dhuhr: 1))
        case .kuwait: CalculationParameters(self, 18.0, ishaAngle: 17.5)
        case .qatar: CalculationParameters(self, 18.0, ishaInterval: 90)
        case .singapore: CalculationParameters(self, 20.0, ishaAngle: 18.0, methodAdjustments: PrayerAdjustments(dhuhr: 1))
        case .turkey: CalculationParameters(self, 18.0, ishaAngle: 17.0, methodAdjustments: PrayerAdjustments(sunrise: -7, dhuhr: 5, asr: 4, maghrib: 7))
        case .tehran: CalculationParameters(self, 17.7, ishaAngle: 14.0, maghribAngle: 4.5)
        case .other: CalculationParameters(self, 0.0, ishaAngle: 0.0)
        }
    }
}

public struct CalculationParameters: Sendable {
    public var method: CalculationMethod
    public var fajrAngle: Double
    public var maghribAngle: Double?
    public var ishaAngle: Double?
    public var ishaInterval: Int
    public var madhab: Madhab = .shafi
    public var highLatitudeRule: HighLatitudeRule = .middleOfTheNight
    public var adjustments = PrayerAdjustments()
    public var methodAdjustments: PrayerAdjustments

    public init(
        _ method: CalculationMethod = .other,
        _ fajrAngle: Double,
        ishaAngle: Double? = nil,
        maghribAngle: Double? = nil,
        ishaInterval: Int = 0,
        methodAdjustments: PrayerAdjustments = PrayerAdjustments()
    ) {
        self.method = method
        self.fajrAngle = fajrAngle
        self.ishaAngle = ishaAngle
        self.maghribAngle = maghribAngle
        self.ishaInterval = ishaInterval
        self.methodAdjustments = methodAdjustments
    }

    /// A copy with [madhab] and [rule].
    public func with(madhab: Madhab, rule: HighLatitudeRule) -> CalculationParameters {
        var copy = self
        copy.madhab = madhab
        copy.highLatitudeRule = rule
        return copy
    }

    func nightPortions() -> (fajr: Double, isha: Double) {
        switch highLatitudeRule {
        case .middleOfTheNight: (1.0 / 2.0, 1.0 / 2.0)
        case .seventhOfTheNight: (1.0 / 7.0, 1.0 / 7.0)
        case .twilightAngle: (fajrAngle / 60.0, (ishaAngle ?? 0.0) / 60.0)
        }
    }
}

public struct PrayerTimes: Sendable {
    public let coordinates: Coordinates
    public let date: LocalDate
    public let parameters: CalculationParameters
    /// Used for the day of the year, as Dart's `DateTime(year)` is in local time.
    let zone: TimeZone

    public let fajr: Int
    public let sunrise: Int
    public let dhuhr: Int
    public let asr: Int
    public let maghrib: Int
    public let isha: Int

    public init(_ coordinates: Coordinates, _ date: LocalDate, _ parameters: CalculationParameters, zone: TimeZone = .current) {
        self.coordinates = coordinates
        self.date = date
        self.parameters = parameters
        self.zone = zone

        let day = millisPerDay
        let second = millisPerSecond
        let minute = millisPerMinute
        let utc = Self.utcMidnight(date)
        let year = date.year
        let dayOfYear = Self.dayOfYear(utc, year, zone)
        let solarTime = SolarTime(utc, coordinates)

        let transit = Self.componentsAt(utc, solarTime.transit)
        let sunriseComponents = Self.componentsAt(utc, solarTime.sunrise)
        let sunsetComponents = Self.componentsAt(utc, solarTime.sunset)
        let tomorrow = utc + day
        let tomorrowSolarTime = SolarTime(tomorrow, coordinates)
        let tomorrowSunrise = Self.componentsAt(tomorrow, tomorrowSolarTime.sunrise)

        let tempDhuhr = transit
        let tempSunrise = sunriseComponents
        let tempAsr = Self.componentsAt(utc, solarTime.afternoon(parameters.madhab.shadowLength))
        let night = tomorrowSunrise - sunsetComponents

        var tempFajr: Int?
        var value = solarTime.hourAngle(-parameters.fajrAngle, afterTransit: false)
        if value.isFinite { tempFajr = Self.componentsAt(utc, value) }
        if parameters.method == .moonSightingCommittee && coordinates.latitude >= 55 {
            tempFajr = sunriseComponents + (-1 * night / 7000) * second
        }

        let portions = parameters.nightPortions()
        let safeFajr: Int
        if parameters.method == .moonSightingCommittee {
            safeFajr = Self.seasonAdjustedMorningTwilight(coordinates.latitude, dayOfYear, year, sunriseComponents)
        } else {
            let nightFraction = Int(portions.fajr * Double(night) / 1000)
            safeFajr = sunriseComponents - nightFraction * second
        }
        if tempFajr == nil || tempFajr! < safeFajr { tempFajr = safeFajr }

        var tempIsha: Int?
        if parameters.ishaInterval > 0 {
            tempIsha = sunsetComponents + parameters.ishaInterval * 60 * second
        } else {
            value = solarTime.hourAngle(-parameters.ishaAngle!, afterTransit: true)
            if value.isFinite { tempIsha = Self.componentsAt(utc, value) }
            if parameters.method == .moonSightingCommittee && coordinates.latitude >= 55 {
                tempIsha = sunsetComponents + (night / 7000) * second
            }
            let safeIsha: Int
            if parameters.method == .moonSightingCommittee {
                safeIsha = Self.seasonAdjustedEveningTwilight(coordinates.latitude, dayOfYear, year, sunsetComponents)
            } else {
                let nightFraction = Int(portions.isha * Double(night) / 1000)
                safeIsha = sunsetComponents + nightFraction * second
            }
            if tempIsha == nil || tempIsha! > safeIsha { tempIsha = safeIsha }
        }

        var tempMaghrib = sunsetComponents
        if let angle = parameters.maghribAngle {
            // Dart throws when the sun never gets this low (Reykjavik in June); Maghrib stays at sunset.
            let hour = solarTime.hourAngle(-1 * angle, afterTransit: true)
            if hour.isFinite {
                let angleBased = Self.componentsAt(utc, hour)
                if sunsetComponents < angleBased && tempIsha! > angleBased { tempMaghrib = angleBased }
            }
        }

        let a = parameters.adjustments
        let m = parameters.methodAdjustments
        fajr = Self.roundedMinute(tempFajr! + (a.fajr + m.fajr) * minute)
        sunrise = Self.roundedMinute(tempSunrise + (a.sunrise + m.sunrise) * minute)
        dhuhr = Self.roundedMinute(tempDhuhr + (a.dhuhr + m.dhuhr) * minute)
        asr = Self.roundedMinute(tempAsr + (a.asr + m.asr) * minute)
        maghrib = Self.roundedMinute(tempMaghrib + (a.maghrib + m.maghrib) * minute)
        isha = Self.roundedMinute(tempIsha! + (a.isha + m.isha) * minute)
    }

    public func time(for prayer: Prayer) -> Int? {
        switch prayer {
        case .fajr: fajr
        case .sunrise: sunrise
        case .dhuhr: dhuhr
        case .asr: asr
        case .maghrib: maghrib
        case .isha: isha
        case .none: nil
        }
    }

    public func currentPrayer(_ now: Int) -> Prayer {
        if isha - now <= 0 { return .isha }
        if maghrib - now <= 0 { return .maghrib }
        if asr - now <= 0 { return .asr }
        if dhuhr - now <= 0 { return .dhuhr }
        if sunrise - now <= 0 { return .sunrise }
        if fajr - now <= 0 { return .fajr }
        return .none
    }

    public func nextPrayer(_ now: Int) -> Prayer {
        if isha - now <= 0 { return .none }
        if maghrib - now <= 0 { return .isha }
        if asr - now <= 0 { return .maghrib }
        if dhuhr - now <= 0 { return .asr }
        if sunrise - now <= 0 { return .dhuhr }
        if fajr - now <= 0 { return .sunrise }
        return .fajr
    }

    static func utcMidnight(_ d: LocalDate) -> Int { d.epochDay * millisPerDay }

    /// Dart: `date.difference(DateTime(year)).inDays + 1`, with `DateTime(year)` in local time.
    static func dayOfYear(_ date: Int, _ year: Int, _ zone: TimeZone) -> Int {
        let yearStart = LocalDate(year, 1, 1).atStartOfDay.epochMillis(zone: zone)
        return (date - yearStart) / millisPerDay + 1
    }

    /// Dart's TimeComponents.fromDouble(value).dateComponents(date).
    static func componentsAt(_ date: Int, _ value: Double) -> Int {
        precondition(value.isFinite, "value should not be infinite or NaN")
        let hours = value.rounded(.down)
        let minutes = ((value - hours) * 60.0).rounded(.down)
        let seconds = ((value - (hours + minutes / 60.0)) * 60 * 60).rounded(.down)
        return date + Int(hours) * millisPerHour + Int(minutes) * millisPerMinute + Int(seconds) * millisPerSecond
    }

    /// Dart's CalendarUtil.roundedMinute: seconds of 30 or more round up.
    static func roundedMinute(_ time: Int) -> Int {
        let seconds = floorMod(time / millisPerSecond, 60)
        let wholeMinute = time - floorMod(time, millisPerMinute)
        return wholeMinute + (seconds >= 30 ? millisPerMinute : 0)
    }

    private static func seasonAdjustedMorningTwilight(_ latitude: Double, _ day: Int, _ year: Int, _ sunrise: Int) -> Int {
        let a = 75 + ((28.65 / 55.0) * abs(latitude))
        let b = 75 + ((19.44 / 55.0) * abs(latitude))
        let c = 75 + ((32.74 / 55.0) * abs(latitude))
        let d = 75 + ((48.10 / 55.0) * abs(latitude))
        let adjustment = season(a, b, c, d, daysSinceSolstice(day, year, latitude))
        return sunrise - Int(dartRound(adjustment * 60.0)) * millisPerSecond
    }

    private static func seasonAdjustedEveningTwilight(_ latitude: Double, _ day: Int, _ year: Int, _ sunset: Int) -> Int {
        let a = 75 + ((25.60 / 55.0) * abs(latitude))
        let b = 75 + ((2.050 / 55.0) * abs(latitude))
        let c = 75 - ((9.210 / 55.0) * abs(latitude))
        let d = 75 + ((6.140 / 55.0) * abs(latitude))
        let adjustment = season(a, b, c, d, daysSinceSolstice(day, year, latitude))
        return sunset + Int(dartRound(adjustment * 60.0)) * millisPerSecond
    }

    private static func season(_ a: Double, _ b: Double, _ c: Double, _ d: Double, _ dyy: Int) -> Double {
        let n = Double(dyy)
        if dyy < 91 { return a + (b - a) / 91.0 * n }
        if dyy < 137 { return b + (c - b) / 46.0 * (n - 91) }
        if dyy < 183 { return c + (d - c) / 46.0 * (n - 137) }
        if dyy < 229 { return d + (c - d) / 46.0 * (n - 183) }
        if dyy < 275 { return c + (b - c) / 46.0 * (n - 229) }
        return b + (a - b) / 91.0 * (n - 275)
    }

    static func daysSinceSolstice(_ dayOfYear: Int, _ year: Int, _ latitude: Double) -> Int {
        let leap = year % 4 == 0 && !(year % 100 == 0 && year % 400 != 0)
        let southernOffset = leap ? 173 : 172
        let daysInYear = leap ? 366 : 365
        if latitude >= 0 {
            let d = dayOfYear + 10
            return d >= daysInYear ? d - daysInYear : d
        }
        let d = dayOfYear - southernOffset
        return d < 0 ? d + daysInYear : d
    }
}

/// Dart's SunnahTimes: the middle and last third of the night after [today].
public struct SunnahTimes: Sendable {
    public let middleOfTheNight: Int
    public let lastThirdOfTheNight: Int

    public init(_ today: PrayerTimes) {
        let tomorrow = PrayerTimes(today.coordinates, today.date.plusDays(1), today.parameters, zone: today.zone)
        let nightSeconds = (tomorrow.fajr - today.maghrib) / 1000
        middleOfTheNight = PrayerTimes.roundedMinute(today.maghrib + (nightSeconds / 2) * 1000)
        lastThirdOfTheNight = PrayerTimes.roundedMinute(today.maghrib + Int(Double(nightSeconds) * (2.0 / 3.0)) * 1000)
    }
}

/// Dart's Qibla: the direction of the Kaaba from [coordinates], in degrees from north.
public func qiblaDirection(_ coordinates: Coordinates) -> Double {
    let makkahLatitude = 21.4225241
    let makkahLongitude = 39.8261818
    let longitudeDelta = rad(makkahLongitude) - rad(coordinates.longitude)
    let latitudeRadians = rad(coordinates.latitude)
    let term1 = sin(longitudeDelta)
    let term2 = cos(latitudeRadians) * tan(rad(makkahLatitude))
    let term3 = sin(latitudeRadians) * cos(longitudeDelta)
    return unwindAngle(deg(atan2(term1, term2 - term3)))
}

// MARK: - Internals

private func rad(_ degrees: Double) -> Double { degrees * (Double.pi / 180.0) }
private func deg(_ radians: Double) -> Double { radians * (180.0 / Double.pi) }

private func normalizeWithBound(_ value: Double, _ max: Double) -> Double { value - (max * (value / max).rounded(.down)) }
private func unwindAngle(_ value: Double) -> Double { normalizeWithBound(value, 360.0) }
private func closestAngle(_ angle: Double) -> Double {
    (angle >= -180 && angle <= 180) ? angle : angle - (360 * dartRound(angle / 360))
}

/// Dart's round() and roundToDouble(): halves go away from zero.
func dartRound(_ x: Double) -> Double { x >= 0 ? (x + 0.5).rounded(.down) : -(-x + 0.5).rounded(.down) }

private func julianDay(_ year: Int, _ month: Int, _ day: Int, _ hours: Double = 0.0) -> Double {
    let y = month > 2 ? year : year - 1
    let m = month > 2 ? month : month + 12
    let d = Double(day) + (hours / 24)
    let a = y / 100
    let b = Int(2 - Double(a) + (Double(a) / 4.0))
    let i0 = Int(365.25 * Double(y + 4716))
    let i1 = Int(30.6001 * Double(m + 1))
    return Double(i0 + i1) + d + Double(b) - 1524.5
}

/// Dart's julianDayByDate on a UTC midnight (hours and minutes are 0).
private func julianDayAt(_ utcMillis: Int) -> Double {
    let t = LocalDateTime(localMillis: utcMillis)
    return julianDay(t.date.year, t.date.month, t.date.day, Double(t.hour + t.minute) / 60.0)
}

private func julianCentury(_ jd: Double) -> Double { (jd - 2451545.0) / 36525 }

private struct SolarCoordinates {
    let declination: Double
    let rightAscension: Double
    let apparentSiderealTime: Double

    init(_ julianDay: Double) {
        let t = julianCentury(julianDay)
        let l0 = Astronomical.meanSolarLongitude(t)
        let lp = Astronomical.meanLunarLongitude(t)
        let omega = Astronomical.ascendingLunarNodeLongitude(t)
        let lambda = rad(Astronomical.apparentSolarLongitude(t, l0))
        let theta0 = Astronomical.meanSiderealTime(t)
        let deltaPsi = Astronomical.nutationInLongitude(l0, lp, omega)
        let deltaEpsilon = Astronomical.nutationInObliquity(l0, lp, omega)
        let epsilon0 = Astronomical.meanObliquityOfTheEcliptic(t)
        let epsilonApp = rad(Astronomical.apparentObliquityOfTheEcliptic(t, epsilon0))
        declination = deg(asin(sin(epsilonApp) * sin(lambda)))
        rightAscension = unwindAngle(deg(atan2(cos(epsilonApp) * sin(lambda), cos(lambda))))
        apparentSiderealTime = theta0 + (((deltaPsi * 3600) * cos(rad(epsilon0 + deltaEpsilon))) / 3600)
    }
}

private struct SolarTime {
    let observer: Coordinates
    let solar: SolarCoordinates
    let prevSolar: SolarCoordinates
    let nextSolar: SolarCoordinates
    let approximateTransit: Double
    var transit = 0.0
    var sunrise = 0.0
    var sunset = 0.0

    init(_ today: Int, _ observer: Coordinates) {
        self.observer = observer
        solar = SolarCoordinates(julianDayAt(today))
        prevSolar = SolarCoordinates(julianDayAt(today - millisPerDay))
        nextSolar = SolarCoordinates(julianDayAt(today + millisPerDay))
        approximateTransit = Astronomical.approximateTransit(observer.longitude, solar.apparentSiderealTime, solar.rightAscension)
        let solarAltitude = -50.0 / 60.0
        transit = Astronomical.correctedTransit(
            approximateTransit, observer.longitude, solar.apparentSiderealTime,
            solar.rightAscension, prevSolar.rightAscension, nextSolar.rightAscension
        )
        sunrise = hourAngle(solarAltitude, afterTransit: false)
        sunset = hourAngle(solarAltitude, afterTransit: true)
    }

    func hourAngle(_ angle: Double, afterTransit: Bool) -> Double {
        Astronomical.correctedHourAngle(
            approximateTransit, angle, observer, afterTransit, solar.apparentSiderealTime,
            solar.rightAscension, prevSolar.rightAscension, nextSolar.rightAscension,
            solar.declination, prevSolar.declination, nextSolar.declination
        )
    }

    func afternoon(_ shadowLength: Double) -> Double {
        let tangent = abs(observer.latitude - solar.declination)
        let inverse = shadowLength + tan(rad(tangent))
        let angle = deg(atan(1.0 / inverse))
        return hourAngle(angle, afterTransit: true)
    }
}

private enum Astronomical {
    static func meanSolarLongitude(_ t: Double) -> Double { unwindAngle(280.4664567 + 36000.76983 * t + 0.0003032 * pow(t, 2)) }

    static func meanLunarLongitude(_ t: Double) -> Double { unwindAngle(218.3165 + 481267.8813 * t) }

    static func apparentSolarLongitude(_ t: Double, _ l0: Double) -> Double {
        let longitude = l0 + solarEquationOfTheCenter(t, meanSolarAnomaly(t))
        let omega = 125.04 - (1934.136 * t)
        return unwindAngle(longitude - 0.00569 - (0.00478 * sin(rad(omega))))
    }

    static func ascendingLunarNodeLongitude(_ t: Double) -> Double {
        unwindAngle(125.04452 - 1934.136261 * t + 0.0020708 * pow(t, 2) + pow(t, 3) / 450000)
    }

    static func meanSolarAnomaly(_ t: Double) -> Double { unwindAngle(357.52911 + 35999.05029 * t - 0.0001537 * pow(t, 2)) }

    static func solarEquationOfTheCenter(_ t: Double, _ m: Double) -> Double {
        let mRad = rad(m)
        let term1 = (1.914602 - (0.004817 * t) - (0.000014 * pow(t, 2))) * sin(mRad)
        let term2 = (0.019993 - (0.000101 * t)) * sin(2 * mRad)
        let term3 = 0.000289 * sin(3 * mRad)
        return term1 + term2 + term3
    }

    static func meanObliquityOfTheEcliptic(_ t: Double) -> Double {
        23.439291 - 0.013004167 * t - 0.0000001639 * pow(t, 2) + 0.0000005036 * pow(t, 3)
    }

    static func apparentObliquityOfTheEcliptic(_ t: Double, _ epsilon0: Double) -> Double {
        let o = 125.04 - (1934.136 * t)
        return epsilon0 + (0.00256 * cos(rad(o)))
    }

    static func meanSiderealTime(_ t: Double) -> Double {
        let jd = (t * 36525) + 2451545.0
        let theta = 280.46061837 + 360.98564736629 * (jd - 2451545) + 0.000387933 * pow(t, 2) - pow(t, 3) / 38710000
        return unwindAngle(theta)
    }

    static func nutationInLongitude(_ l0: Double, _ lp: Double, _ omega: Double) -> Double {
        let term1 = (-17.2 / 3600) * sin(rad(omega))
        let term2 = (1.32 / 3600) * sin(2 * rad(l0))
        let term3 = (0.23 / 3600) * sin(2 * rad(lp))
        let term4 = (0.21 / 3600) * sin(2 * rad(omega))
        return term1 - term2 - term3 + term4
    }

    static func nutationInObliquity(_ l0: Double, _ lp: Double, _ omega: Double) -> Double {
        let term1 = (9.2 / 3600) * cos(rad(omega))
        let term2 = (0.57 / 3600) * cos(2 * rad(l0))
        let term3 = (0.10 / 3600) * cos(2 * rad(lp))
        let term4 = (0.09 / 3600) * cos(2 * rad(omega))
        return term1 + term2 + term3 - term4
    }

    static func altitudeOfCelestialBody(_ phi: Double, _ delta: Double, _ h: Double) -> Double {
        let term1 = sin(rad(phi)) * sin(rad(delta))
        let term2 = cos(rad(phi)) * cos(rad(delta)) * cos(rad(h))
        return deg(asin(term1 + term2))
    }

    static func approximateTransit(_ l: Double, _ theta0: Double, _ alpha2: Double) -> Double {
        let lw = l * -1
        return normalizeWithBound((alpha2 + lw - theta0) / 360, 1.0)
    }

    static func correctedTransit(_ m0: Double, _ l: Double, _ theta0: Double, _ alpha2: Double, _ alpha1: Double, _ alpha3: Double) -> Double {
        let lw = l * -1
        let theta = unwindAngle(theta0 + (360.985647 * m0))
        let alpha = unwindAngle(interpolateAngles(alpha2, alpha1, alpha3, m0))
        let h = closestAngle(theta - lw - alpha)
        let deltaM = h / -360
        return (m0 + deltaM) * 24
    }

    static func correctedHourAngle(
        _ m0: Double, _ h0: Double, _ coordinates: Coordinates, _ afterTransit: Bool, _ theta0: Double,
        _ alpha2: Double, _ alpha1: Double, _ alpha3: Double, _ delta2: Double, _ delta1: Double, _ delta3: Double
    ) -> Double {
        let lw = coordinates.longitude * -1
        let term1 = sin(rad(h0)) - (sin(rad(coordinates.latitude)) * sin(rad(delta2)))
        let term2 = cos(rad(coordinates.latitude)) * cos(rad(delta2))
        let h0Angle = deg(acos(term1 / term2))
        let m = afterTransit ? m0 + (h0Angle / 360) : m0 - (h0Angle / 360)
        let theta = unwindAngle(theta0 + (360.985647 * m))
        let alpha = unwindAngle(interpolateAngles(alpha2, alpha1, alpha3, m))
        let delta = interpolate(delta2, delta1, delta3, m)
        let h = (theta - lw - alpha)
        let altitude = altitudeOfCelestialBody(coordinates.latitude, delta, h)
        let term3 = altitude - h0
        let term4 = 360 * cos(rad(delta)) * cos(rad(coordinates.latitude)) * sin(rad(h))
        let deltaM = term3 / term4
        return (m + deltaM) * 24
    }

    static func interpolate(_ y2: Double, _ y1: Double, _ y3: Double, _ n: Double) -> Double {
        let a = y2 - y1
        let b = y3 - y2
        let c = b - a
        return y2 + ((n / 2) * (a + b + (n * c)))
    }

    static func interpolateAngles(_ y2: Double, _ y1: Double, _ y3: Double, _ n: Double) -> Double {
        let a = unwindAngle(y2 - y1)
        let b = unwindAngle(y3 - y2)
        let c = b - a
        return y2 + ((n / 2) * (a + b + (n * c)))
    }
}
