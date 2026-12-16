import SwiftUI

/// A section's title over its group. In English it is left to the system, as the Developer
/// screen's are, so it takes iOS's own header style; in Urdu it gets the Nastaliq font.
struct SettingsSectionHeader: View {
    let title: String
    @Environment(\.appLanguage) private var language

    var body: some View {
        if language.rtl {
            Text(title).settingsFont(.footnote)
        } else {
            Text(title)
        }
    }
}
