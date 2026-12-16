extension Navigator.Tab {
    /// The system's symbols for Home, the Qur'an (a book) and the Qibla (a compass); the app's
    /// own gear for Settings.
    var icon: TabIcon {
        switch self {
        case .home: .symbol("house")
        case .quran: .symbol("book")
        case .qibla: .symbol("safari")
        case .settings: .glyph(.settings)
        }
    }

    var selectedIcon: TabIcon {
        switch self {
        case .home: .symbol("house.fill")
        case .quran: .symbol("book.fill")
        case .qibla: .symbol("safari.fill")
        case .settings: .glyph(.settingsSolid)
        }
    }

    var labelKey: String {
        switch self {
        case .home: "tabHome"
        case .quran: "quran"
        case .qibla: "qibla"
        case .settings: "settings"
        }
    }
}
