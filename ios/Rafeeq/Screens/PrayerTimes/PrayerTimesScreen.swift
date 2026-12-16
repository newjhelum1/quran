import RafeeqCore
import SwiftUI

/// The day's times as a native iOS list under the system bar: the dates and the place, then
/// the five prayers with sunrise, noon and sunset (each a span) between them, Tahajjud, and
/// Suhoor and Iftar in Ramadan, each with its reminder's bell, the time in now lit; a tap opens
/// a time's reminder. The prayer settings open from the menu at the top, as the reader's.
struct PrayerTimesScreen: View {
    @Environment(Navigator.self) private var nav

    var body: some View {
        Group {
            if let location = RafeeqCore.Settings.shared.location {
                PrayerTimesList(location: location)
            } else {
                ContentUnavailableView {
                    Label(tr("locationRequiredTitle"), systemImage: "location.slash")
                } description: {
                    Text(tr("locationRequiredDescription"))
                } actions: {
                    Button(tr("grantLocationPermission"), action: LocationSheet.shared.show)
                        .buttonStyle(.borderedProminent)
                }
            }
        }
        .settingsPageTitle(tr("prayerTimes"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { menu }
        }
    }

    /// The calculation method (the one in use under it), the reminders and the advanced options.
    private var menu: some View {
        Menu {
            Button { nav.push(.calculationMethod) } label: {
                Label {
                    Text(tr("calculationMethod"))
                    Text(tr(RafeeqCore.Settings.shared.calcMethod.labelKey))
                } icon: {
                    Image(systemName: "function")
                }
            }
            Button(tr("notification"), systemImage: "bell.badge") { nav.push(.notificationSettings) }
            Button(tr("advancedOptions"), systemImage: "slider.horizontal.3") { nav.push(.prayerAdvanced) }
        } label: {
            Label(tr("moreOptions"), systemImage: "ellipsis")
        }
    }
}
