import RafeeqCore

/// A Hijri month, counted from year 0 so months compare and step simply.
struct HijriMonth: Hashable {
    let year: Int
    let month: Int

    var index: Int { year * 12 + (month - 1) }

    func plus(_ n: Int) -> HijriMonth {
        let i = index + n
        return HijriMonth(year: i / 12, month: i % 12 + 1)
    }
}

/// A Hijri day, to compare days by.
struct DayKey: Hashable {
    let year, month, day: Int
}
