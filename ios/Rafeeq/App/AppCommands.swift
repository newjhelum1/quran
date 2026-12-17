import SwiftUI

/**
 * The menu bar on the Mac, and the keyboard shortcuts on an iPad with a keyboard (hold ⌘ to
 * see them): a Go menu to every part of the app, Search, Back, and Settings where the Mac
 * keeps it, under the app's name.
 */
struct AppCommands: Commands {
    var body: some Commands {
        CommandGroup(replacing: .appSettings) {
            Button(tr("settings")) { go(.tab(.settings)) }
                .keyboardShortcut(",")
        }
        CommandMenu(tr("menuGo")) {
            Button(tr("tabHome")) { go(.tab(.home)) }.keyboardShortcut("1")
            Button(tr("quran")) { go(.tab(.quran)) }.keyboardShortcut("2")
            Button(tr("qibla")) { go(.tab(.qibla)) }.keyboardShortcut("3")
            Button(tr("prayerTimes")) { open(.prayerTimes) }.keyboardShortcut("4")
            Button(tr("sixteenLineQuran")) { open(.sixteenLine) }.keyboardShortcut("5")
            Button(tr("homeCalendar")) { open(.hijriCalendar) }.keyboardShortcut("6")
            Button(tr("dailyPrayerLabel")) { open(.namaz(tab: 0)) }.keyboardShortcut("7")
            Button(tr("asmaulhusna")) { open(.asmaList(nabi: false)) }.keyboardShortcut("8")
            Divider()
            Button(tr("search")) {
                go(.tab(.home))
                Navigator.shared.searchRequests += 1
            }
            .keyboardShortcut("f")
            Button(tr("back")) { Navigator.shared.pop() }
                .keyboardShortcut("[")
        }
    }

    @MainActor private func go(_ place: Navigator.Place) {
        guard Navigator.shared.onboarded else { return }
        Navigator.shared.go(place)
    }

    /// A page: the sidebar's own with the sidebar, else from Home.
    @MainActor private func open(_ route: Route) {
        let nav = Navigator.shared
        guard nav.onboarded else { return }
        if nav.sidebar {
            nav.go(.page(route))
        } else {
            nav.go(.tab(.home))
            nav.push(route)
        }
    }
}

/// The Mac window: no smaller than the sidebar and a page beside it need.
@MainActor
enum MacWindow {
    static func configure() {
        #if targetEnvironment(macCatalyst)
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            scene.sizeRestrictions?.minimumSize = CGSize(width: 900, height: 620)
        }
        #endif
    }
}
