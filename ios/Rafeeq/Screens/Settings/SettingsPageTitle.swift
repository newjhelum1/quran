import SwiftUI

/// A settings page's title in the system bar: large in English, as iOS's own settings; in
/// Urdu inline, in the Nastaliq font the system bar can't draw.
struct SettingsPageTitle: ViewModifier {
    let title: String
    let large: Bool
    @Environment(\.appLanguage) private var language

    func body(content: Content) -> some View {
        if language.rtl {
            content
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Text(title).settingsFont(.headline).lineLimit(1)
                    }
                }
        } else {
            content
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(large ? .large : .inline)
        }
    }
}

extension View {
    func settingsPageTitle(_ title: String, large: Bool = true) -> some View {
        modifier(SettingsPageTitle(title: title, large: large))
    }
}
