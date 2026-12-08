import Foundation
import Testing
@testable import RafeeqCore

/// The Swift port against the Dart adhan package the Flutter app used
/// (android/app/src/test/resources/adhan_reference.json), as the Android app's AdhanTest.
struct AdhanTests {
    let zone = TimeZone(identifier: "America/New_York")!
    let reference = try! Paths.json(Paths.reference.appendingPathComponent("adhan_reference.json")) as! [String: Any]

    let places: [String: Coordinates] = [
        "jhelum": Coordinates(32.9405, 73.7276), "karachi": Coordinates(24.8607, 67.0011),
        "makkah": Coordinates(21.4225, 39.8262), "london": Coordinates(51.5072, -0.1276),
        "oslo": Coordinates(59.9139, 10.7522), "newyork": Coordinates(40.7128, -74.0060),
        "sydney": Coordinates(-33.8688, 151.2093), "reykjavik": Coordinates(64.1466, -21.9426),
    ]

    func parameters(_ method: String) -> CalculationParameters {
        if method == "jafari" { return CalculationParameters(.other, 16.0, ishaAngle: 14.0, maghribAngle: 4.0) }
        let name = method.split(separator: "_").enumerated().map { $0.offset == 0 ? String($0.element) : $0.element.prefix(1).uppercased() + $0.element.dropFirst() }.joined()
        return CalculationMethod(rawValue: name)!.parameters()
    }

    @Test func matchesDartForEveryCase() {
        let cases = reference["cases"] as! [[Any]]
        var compared = 0
        var dartFailed = 0
        for c in cases {
            let ymd = (c[1] as! String).split(separator: "-").map { Int($0)! }
            let madhab: Madhab = (c[3] as! String) == "hanafi" ? .hanafi : .shafi
            let rule: HighLatitudeRule = switch c[4] as! String {
            case "middle_of_the_night": .middleOfTheNight
            case "seventh_of_the_night": .seventhOfTheNight
            default: .twilightAngle
            }
            let params = parameters(c[2] as! String).with(madhab: madhab, rule: rule)
            // Where Dart throws, the port must still give times.
            let times = PrayerTimes(places[c[0] as! String]!, LocalDate(ymd[0], ymd[1], ymd[2]), params, zone: zone)
            if (c[5] as? String) == "error" {
                dartFailed += 1
                #expect(times.fajr < times.sunrise && times.maghrib <= times.isha, "\(c)")
                continue
            }
            let expected = (5...10).map { (c[$0] as! NSNumber).intValue }
            #expect([times.fajr, times.sunrise, times.dhuhr, times.asr, times.maghrib, times.isha] == expected, "\(c)")
            compared += 1
        }
        #expect(compared == 3540)
        #expect(dartFailed == 204)
    }

    @Test func sunnahTimesAndQiblaMatchDart() {
        let jhelum = Coordinates(32.9405, 73.7276)
        let times = PrayerTimes(jhelum, LocalDate(2026, 11, 23), CalculationMethod.karachi.parameters().with(madhab: .hanafi, rule: .middleOfTheNight), zone: zone)
        let sunnah = SunnahTimes(times)
        let expected = reference["sunnah"] as! [NSNumber]
        #expect(sunnah.middleOfTheNight == expected[0].intValue)
        #expect(sunnah.lastThirdOfTheNight == expected[1].intValue)
        #expect(abs(qiblaDirection(jhelum) - (reference["qibla"] as! Double)) < 1e-9)
    }

    @Test func prayerDayAndFormats() {
        let karachi = UserLocation(latitude: 24.8607, longitude: 67.0011)
        let pk = TimeZone(identifier: "Asia/Karachi")!
        let day = PrayerDay.of(karachi, LocalDate(2026, 12, 8), .karachi, .hanafi, .angleBased, zone: pk)
        let asr = day.local(day.today.asr)
        let (previous, next) = day.previousAndNext(asr.plusMillis(60_000))
        #expect(previous.prayer == .asr && next.prayer == .maghrib)
        let late = day.previousAndNext(LocalDate(2026, 12, 8).atTime(23, 59))
        #expect(late.previous.prayer == .isha && late.next.prayer == .fajr && late.next.time.date == LocalDate(2026, 12, 9))
        #expect(formatTime(LocalDate(2026, 1, 1).atTime(18, 31), .twelveHour, rtl: false) == "06:31 PM")
        #expect(formatTime(LocalDate(2026, 1, 1).atTime(0, 5), .twelveHour, rtl: false) == "12:05 AM")
        #expect(formatTime(LocalDate(2026, 1, 1).atTime(18, 31), .twentyFourHour, rtl: false) == "18:31")
        #expect(formatCountdown(millis: 3_723_000) == "01:02:03")
        #expect(formatCountdown(millis: -5) == "00:00:00")
        #expect(prayerNameKey(.dhuhr, today: LocalDate(2026, 12, 11)) == "prayerJumma")
    }

    @Test func localDatesMatchJavaTime() {
        #expect(LocalDate(1970, 1, 1).epochDay == 0)
        #expect(LocalDate(2026, 12, 8).epochDay == 20_795)
        #expect(LocalDate(epochDay: 20_795) == LocalDate(2026, 12, 8))
        #expect(LocalDate(2024, 2, 28).plusDays(1) == LocalDate(2024, 2, 29))
        #expect(LocalDate(2026, 12, 8).dayOfWeek == 2) // a Tuesday
        for day in stride(from: -800_000, to: 800_000, by: 997) { #expect(LocalDate(epochDay: day).epochDay == day) }
        // A time in New York's spring-forward gap moves on by the hour, as java.time.
        let gap = LocalDate(2026, 3, 8).atTime(2, 30).epochMillis(zone: zone)
        #expect(LocalDateTime(epochMillis: gap, zone: zone) == LocalDate(2026, 3, 8).atTime(3, 30))
    }
}
