import Foundation

let millisPerSecond = 1_000
let millisPerMinute = 60_000
let millisPerHour = 3_600_000
let millisPerDay = 86_400_000

/// Division and remainder rounded toward negative infinity, as Java's Math.floorDiv and floorMod.
func floorDiv(_ a: Int, _ b: Int) -> Int {
    let q = a / b
    return (a % b != 0 && ((a < 0) != (b < 0))) ? q - 1 : q
}

func floorMod(_ a: Int, _ b: Int) -> Int { a - floorDiv(a, b) * b }

/// A calendar day with no time zone, as java.time.LocalDate.
public struct LocalDate: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(_ year: Int, _ month: Int, _ day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// Days since 1970-01-01 (java.time's toEpochDay).
    public var epochDay: Int {
        var total = 365 * year
        if year >= 0 {
            total += (year + 3) / 4 - (year + 99) / 100 + (year + 399) / 400
        } else {
            total -= year / -4 - year / -100 + year / -400
        }
        total += (367 * month - 362) / 12
        total += day - 1
        if month > 2 {
            total -= 1
            if !Self.isLeap(year) { total -= 1 }
        }
        return total - 719_528
    }

    /// The day [epochDay] days after 1970-01-01 (java.time's ofEpochDay).
    public init(epochDay: Int) {
        var zeroDay = epochDay + 719_528 - 60
        var adjust = 0
        if zeroDay < 0 {
            let cycles = (zeroDay + 1) / 146_097 - 1
            adjust = cycles * 400
            zeroDay += -cycles * 146_097
        }
        var yearEst = (400 * zeroDay + 591) / 146_097
        var doyEst = zeroDay - (365 * yearEst + yearEst / 4 - yearEst / 100 + yearEst / 400)
        if doyEst < 0 {
            yearEst -= 1
            doyEst = zeroDay - (365 * yearEst + yearEst / 4 - yearEst / 100 + yearEst / 400)
        }
        yearEst += adjust
        let marchDoy0 = doyEst
        let marchMonth0 = (marchDoy0 * 5 + 2) / 153
        let month = (marchMonth0 + 2) % 12 + 1
        let day = marchDoy0 - (marchMonth0 * 306 + 5) / 10 + 1
        yearEst += marchMonth0 / 10
        self.init(yearEst, month, day)
    }

    public static func isLeap(_ year: Int) -> Bool { year % 4 == 0 && (year % 100 != 0 || year % 400 == 0) }

    public func plusDays(_ days: Int) -> LocalDate { days == 0 ? self : LocalDate(epochDay: epochDay + days) }
    public func minusDays(_ days: Int) -> LocalDate { plusDays(-days) }

    /// 1 for Monday to 7 for Sunday, as java.time's DayOfWeek.
    public var dayOfWeek: Int { floorMod(epochDay + 3, 7) + 1 }

    public var isFriday: Bool { dayOfWeek == 5 }

    public func atTime(_ hour: Int, _ minute: Int, _ second: Int = 0) -> LocalDateTime {
        LocalDateTime(self, millisOfDay: hour * millisPerHour + minute * millisPerMinute + second * millisPerSecond)
    }

    public var atStartOfDay: LocalDateTime { LocalDateTime(self, millisOfDay: 0) }

    /// Today in [zone].
    public static func today(in zone: TimeZone = .current, now: Date = Date()) -> LocalDate {
        LocalDateTime(epochMillis: Int((now.timeIntervalSince1970 * 1000).rounded(.down)), zone: zone).date
    }

    public static func < (a: LocalDate, b: LocalDate) -> Bool {
        (a.year, a.month, a.day) < (b.year, b.month, b.day)
    }

    public var description: String { String(format: "%04d-%02d-%02d", year, month, day) }
}

/// A date and time with no time zone, to the millisecond, as java.time.LocalDateTime.
public struct LocalDateTime: Hashable, Comparable, Sendable, CustomStringConvertible {
    public let date: LocalDate
    /// 0 to 86 399 999.
    public let millisOfDay: Int

    public init(_ date: LocalDate, millisOfDay: Int) {
        self.date = date
        self.millisOfDay = millisOfDay
    }

    /// Milliseconds since 1970-01-01T00:00 on this clock (not an instant).
    var localMillis: Int { date.epochDay * millisPerDay + millisOfDay }

    init(localMillis: Int) {
        self.init(LocalDate(epochDay: floorDiv(localMillis, millisPerDay)), millisOfDay: floorMod(localMillis, millisPerDay))
    }

    /// The local date-time of an instant in [zone].
    public init(epochMillis: Int, zone: TimeZone = .current) {
        let offset = zone.secondsFromGMT(for: Date(timeIntervalSince1970: Double(epochMillis) / 1000)) * millisPerSecond
        self.init(localMillis: epochMillis + offset)
    }

    /// The instant of this local time in [zone]; a time in a DST gap moves on by the gap, as java.time.
    public func epochMillis(zone: TimeZone = .current) -> Int {
        let local = localMillis
        let before = zone.secondsFromGMT(for: Date(timeIntervalSince1970: Double(local) / 1000 - 86_400)) * millisPerSecond
        let after = zone.secondsFromGMT(for: Date(timeIntervalSince1970: Double(local) / 1000 + 86_400)) * millisPerSecond
        // The earlier offset first, so an overlap picks the earlier instant.
        for offset in [max(before, after), min(before, after)] {
            let instant = local - offset
            if LocalDateTime(epochMillis: instant, zone: zone).localMillis == local { return instant }
        }
        // In a gap: the time does not exist, so it moves on by the gap's length.
        return local - before
    }

    public var hour: Int { millisOfDay / millisPerHour }
    public var minute: Int { millisOfDay / millisPerMinute % 60 }
    public var second: Int { millisOfDay / millisPerSecond % 60 }

    public func plusMillis(_ millis: Int) -> LocalDateTime { LocalDateTime(localMillis: localMillis + millis) }
    public func plusDays(_ days: Int) -> LocalDateTime { LocalDateTime(date.plusDays(days), millisOfDay: millisOfDay) }
    public func minusDays(_ days: Int) -> LocalDateTime { plusDays(-days) }

    /// Milliseconds from [self] to [other] on this clock (java.time's Duration.between).
    public func millis(until other: LocalDateTime) -> Int { other.localMillis - localMillis }

    public static func now(zone: TimeZone = .current, now: Date = Date()) -> LocalDateTime {
        LocalDateTime(epochMillis: Int((now.timeIntervalSince1970 * 1000).rounded(.down)), zone: zone)
    }

    public static func < (a: LocalDateTime, b: LocalDateTime) -> Bool { a.localMillis < b.localMillis }

    public var description: String {
        String(format: "%@T%02d:%02d:%02d", date.description, hour, minute, second)
    }
}
