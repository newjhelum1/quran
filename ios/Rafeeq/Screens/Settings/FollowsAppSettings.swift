import RafeeqCore
import SwiftUI
import UIKit

/// Keeps a sheet in step with the app's theme and language as they change while it is open:
/// a sheet otherwise keeps the look it opened with until it closes.
struct FollowsAppSettings: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let settings = RafeeqCore.Settings.shared
        let language = settings.language
        let dark = switch settings.themeMode {
        case .light: false
        case .dark: true
        case .system: Self.phoneIsDark
        }
        content
            .environment(\.palette, dark ? Palette.dark : Palette.light)
            .environment(\.appLanguage, language)
            .environment(\.layoutDirection, language.rtl ? .rightToLeft : .leftToRight)
            .environment(\.locale, Locale(identifier: language.code))
            .tint((dark ? Palette.dark : Palette.light).accent)
            .preferredColorScheme(dark ? .dark : .light)
    }

    /// The phone's own appearance: its screen's, which the app's choice of theme does not
    /// override (the window's and the scene's both follow the app's choice).
    private static var phoneIsDark: Bool {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        return scene?.screen.traitCollection.userInterfaceStyle == .dark
    }
}

extension View {
    func followsAppSettings() -> some View { modifier(FollowsAppSettings()) }
}
