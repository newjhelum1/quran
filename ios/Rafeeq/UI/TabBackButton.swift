import SwiftUI

/// The round glass back button at the top of the Qur'an, Qibla and Settings tabs: it goes back
/// to the first tab, Home. The arrow turns round in Urdu.
struct TabBackButton: View {
    @Environment(Navigator.self) private var nav

    var body: some View {
        // With the sidebar, Home is in it: no way back is needed.
        if !nav.sidebar {
            GlassIconButton(item: InlineBarButton(title: tr("back"), symbol: "chevron.backward") { nav.tab = .home })
        }
    }
}
