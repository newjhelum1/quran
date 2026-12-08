import Foundation

/// A Hijri (Umm al-Qura) date, as the Android app's data/hijri/Hijri.kt (ported from
/// the Dart `hijri` package 3.0.1), so every app shows the same day. `weekday` is 1
/// for Monday to 7 for Sunday, as Dart's.
public struct HijriDate: Hashable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int
    public let lengthOfMonth: Int
    public let weekday: Int

    public init(year: Int, month: Int, day: Int, lengthOfMonth: Int, weekday: Int) {
        self.year = year
        self.month = month
        self.day = day
        self.lengthOfMonth = lengthOfMonth
        self.weekday = weekday
    }

    private static let offset = 16260

    /// Dart's HijriCalendar.fromDate. Nil outside 1356 to 1500 AH (1937 to 2077 CE).
    public static func of(_ date: LocalDate) -> HijriDate? {
        var m = date.month
        var y = date.year
        let day = date.day
        if m < 3 {
            y -= 1
            m += 12
        }
        let a = Int((Double(y) / 100.0).rounded(.down))
        let jgc = a - Int((Double(a) / 4.0).rounded(.down)) - 2
        let cjdn = Int((365.25 * Double(y + 4716)).rounded(.down)) + Int((30.6001 * Double(m + 1)).rounded(.down)) + day - jgc - 1524

        let mcjdn = cjdn - 2_400_000
        var i = 0
        while i < ummAlQuraMonthStarts.count {
            if ummAlQuraMonthStarts[i] > mcjdn { break }
            i += 1
        }
        guard let first = start(i - 1), let next = start(i) else { return nil }
        let iln = i + offset
        let ii = Int((Double(iln - 1) / 12.0).rounded(.down))
        let wd = floorMod(cjdn + 1, 7)
        return HijriDate(year: ii + 1, month: iln - 12 * ii, day: mcjdn - first + 1, lengthOfMonth: next - first, weekday: wd == 0 ? 7 : wd)
    }

    /// Dart's hijriToGregorian. Nil outside the table.
    public static func toGregorian(_ year: Int, _ month: Int, _ day: Int) -> LocalDate? {
        let iln = ((year - 1) * 12) + 1 + (month - 1)
        guard let first = start(iln - offset - 1) else { return nil }
        return julianToGregorian(day + first - 1 + 2_400_000)
    }

    /// Days in a Hijri month (Dart's getDaysInMonth).
    public static func daysInMonth(_ year: Int, _ month: Int) -> Int? {
        let i = ((year - 1) * 12) + 1 + (month - 1) - offset
        guard let a = start(i - 1), let b = start(i) else { return nil }
        return b - a
    }

    private static func start(_ index: Int) -> Int? {
        ummAlQuraMonthStarts.indices.contains(index) ? ummAlQuraMonthStarts[index] : nil
    }

    private static func julianToGregorian(_ julianDate: Int) -> LocalDate {
        let z = Int((Double(julianDate) + 0.5).rounded(.down))
        var a = Int(((Double(z) - 1867216.25) / 36524.25).rounded(.down))
        a = z + 1 + a - Int((Double(a) / 4.0).rounded(.down))
        let b = a + 1524
        let c = Int(((Double(b) - 122.1) / 365.25).rounded(.down))
        let d = Int((365.25 * Double(c)).rounded(.down))
        let e = Int((Double(b - d) / 30.6001).rounded(.down))
        let day = b - d - Int((Double(e) * 30.6001).rounded(.down))
        let month = e - (e > 13 ? 13 : 1)
        let year = c - (month > 2 ? 4716 : 4715)
        return LocalDate(year, month, day)
    }

    public var description: String { "\(year)-\(month)-\(day)" }
}

/// The Hijri correction: the Gregorian day is moved before converting.
public enum HijriCorrection: String, CaseIterable, Sendable {
    case minus2Days, minus1Day, none, plus1Day, plus2Days

    public var stored: String { rawValue }

    public var days: Int {
        switch self {
        case .minus2Days: -2
        case .minus1Day: -1
        case .none: 0
        case .plus1Day: 1
        case .plus2Days: 2
        }
    }

    public var labelKey: String {
        switch self {
        case .minus2Days: "hijriMinus2Days"
        case .minus1Day: "hijriMinus1Day"
        case .none: "hijriNone"
        case .plus1Day: "hijriPlus1Day"
        case .plus2Days: "hijriPlus2Days"
        }
    }

    public func hijri(_ date: LocalDate) -> HijriDate? { HijriDate.of(date.plusDays(days)) }

    public static func of(_ stored: String?) -> HijriCorrection { allCases.first { $0.stored == stored } ?? .none }
}

/// English month names from the Dart package; Urdu ones from the Flutter app.
public enum HijriNames {
    public static let english = [
        "Muharram", "Safar", "Rabi' Al-Awwal", "Rabi' Al-Thani", "Jumada Al-Awwal", "Jumada Al-Thani",
        "Rajab", "Sha'aban", "Ramadan", "Shawwal", "Dhu Al-Qi'dah", "Dhu Al-Hijjah",
    ]
    public static let urdu = [
        "محرم", "صفر", "ربیع الاول", "ربیع الثانی", "جمادی الاول", "جمادی الثانی",
        "رجب", "شعبان", "رمضان", "شوال", "ذو القعدہ", "ذو الحجہ",
    ]
}
