import Foundation
import Testing
@testable import RafeeqCore

/// The Swift port against the Dart hijri package (hijri_reference.json), as the Android app's HijriTest.
struct HijriTests {
    let reference = try! Paths.json(Paths.reference.appendingPathComponent("hijri_reference.json")) as! [String: Any]

    @Test func everyDayFrom2020To2035MatchesDart() {
        let days = reference["days"] as! [[Int]]
        for d in days {
            let expected = HijriDate(year: d[3], month: d[4], day: d[5], lengthOfMonth: d[6], weekday: d[7])
            #expect(HijriDate.of(LocalDate(d[0], d[1], d[2])) == expected, "\(d)")
        }
        #expect(days.count == 5844)
    }

    @Test func monthStartsMatchDart() {
        for s in reference["starts"] as! [[Int]] {
            #expect(HijriDate.toGregorian(s[0], s[1], 1) == LocalDate(s[2], s[3], s[4]), "\(s)")
            #expect(HijriDate.daysInMonth(s[0], s[1]) == s[5], "\(s)")
        }
    }

    @Test func correctionMovesTheGregorianDay() {
        let day = LocalDate(2026, 11, 23)
        #expect(HijriCorrection.minus1Day.hijri(day) == HijriDate.of(day.minusDays(1)))
        #expect(HijriCorrection.plus2Days.hijri(day) == HijriDate.of(day.plusDays(2)))
    }

    @Test func outsideTheTableIsNil() {
        #expect(HijriDate.of(LocalDate(1900, 1, 1)) == nil)
        #expect(HijriDate.toGregorian(1600, 1, 1) == nil)
    }
}
