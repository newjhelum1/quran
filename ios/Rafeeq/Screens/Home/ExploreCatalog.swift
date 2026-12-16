import SwiftUI

/// Explore's items, in order: the id (also its title's key) and icon. Customize Home lists
/// the same ones. Qibla is left out: it has its own tab, as the Qur'an does (kept for being the main one).
@MainActor func exploreCatalog(asmaUnNabi: Bool) -> [(id: String, icon: SettingsIcon.Kind)] {
    var items: [(id: String, icon: SettingsIcon.Kind)] = [
        ("quran", .glyph(.quranSolid)),
        ("prayerTimes", .symbol("clock.fill")),
        ("dailyPrayerLabel", .glyph(.mosque)),
        ("homeCalendar", .symbol("calendar")),
        ("homeAllahsNames", .glyph(.allahSolid)),
    ]
    // Hidden until the list is verified; switched on from Remote Config.
    if asmaUnNabi { items.append(("homeProphetsNames", .glyph(.muhammadSolid))) }
    items.append(("homeAyahPicture", .symbol("photo.on.rectangle.angled")))
    items.append(("sixteenLineQuran", .glyph(.quranBookSolid)))
    return items
}

/// The key of an Explore item's name: mostly its id; the two lists of names go by their own
/// names, Asma'ul Husna and Asma'un Nabi.
func exploreTitleKey(_ id: String) -> String {
    switch id {
    case "homeAllahsNames": "asmaulhusna"
    case "homeProphetsNames": "exploreAsmaUnNabi"
    default: id
    }
}
