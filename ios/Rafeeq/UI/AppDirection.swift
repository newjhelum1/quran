import RafeeqCore
import UIKit

/// The app's reading direction for the parts UIKit draws (navigation and tab bars, lists,
/// search fields): set before the language changes, so the views made afresh for it (RootView
/// rebuilds in a new language) start out the right way round. English back from Urdu returns
/// to left to right; on a phone set to a right to left language it is forced so.
@MainActor enum AppDirection {
    static func apply(_ language: AppLanguage) {
        let phoneRTL = Locale.Language(identifier: Locale.preferredLanguages.first ?? "en").characterDirection == .rightToLeft
        let attribute: UISemanticContentAttribute = language.rtl ? .forceRightToLeft : (phoneRTL ? .forceLeftToRight : .unspecified)
        for kind in [UINavigationBar.self, UITabBar.self, UICollectionView.self, UITableView.self, UISearchBar.self, UIToolbar.self] as [UIView.Type] {
            kind.appearance().semanticContentAttribute = attribute
        }
    }

    /// Turns the app to [language]: the direction first, then the setting that rebuilds the screens.
    static func setLanguage(_ language: AppLanguage) {
        apply(language)
        RafeeqCore.Settings.shared.setLanguage(language)
    }
}
