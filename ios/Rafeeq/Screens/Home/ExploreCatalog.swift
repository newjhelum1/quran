import SwiftUI

/// Explore's items, in order: the id (also its title's key) and icon. Customize Home lists
/// the same ones. Qibla is left out: it has its own tab, as the Qur'an does (kept for being the main one).
@MainActor func exploreCatalog() -> [(id: String, icon: SettingsIcon.Kind)] {
    [
        ("quran", .glyph(.quranSolid)),
        ("prayerTimes", .symbol("clock.fill")),
        ("dailyPrayerLabel", .glyph(.mosque)),
        ("homeCalendar", .symbol("calendar")),
        ("homeAllahsNames", .glyph(.allahSolid)),
        ("homeAyahPicture", .symbol("photo.on.rectangle.angled")),
        ("sixteenLineQuran", .glyph(.quranBookSolid)),
    ]
}

/// The key of an Explore item's name: mostly its id; the names of Allah go by theirs, Asma'ul Husna.
func exploreTitleKey(_ id: String) -> String {
    switch id {
    case "homeAllahsNames": "asmaulhusna"
    default: id
    }
}
