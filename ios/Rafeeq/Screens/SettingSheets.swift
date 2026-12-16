import RafeeqCore
import SwiftUI

/// The settings shown on a sheet.
enum SettingSheet: String, Identifiable {
    case language, theme, juristic, highLatitude, hijriCorrection, timeFormat, notificationTiming, tabBar
    var id: String { rawValue }
}

@MainActor func languageLabel(_ language: AppLanguage) -> String {
    tr(language == .urdu ? "languageUrdu" : "languageEnglish")
}

@MainActor func themeLabel(_ mode: ThemeMode) -> String {
    switch mode {
    case .light: tr("themeModeLight")
    case .system: tr("themeModeSystem")
    case .dark: tr("themeModeDark")
    }
}

@MainActor func locationLabel() -> String {
    let location = RafeeqCore.Settings.shared.location
    let parts = [location?.city, location?.country].compactMap { $0 }.filter { !$0.isEmpty }
    return parts.isEmpty ? tr("locationNotSet") : parts.joined(separator: ", ")
}

/// "DD MonthName".
@MainActor func hijriShort(_ date: HijriDate?) -> String {
    guard let date else { return "" }
    return "\(localNumber(date.day)) \(hijriMonth(date.month))"
}

/// The tallest a sheet sized to its content gets before it opens full height and scrolls.
@MainActor var maxSheetHeight: CGFloat {
    ((UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.height ?? 800) * 0.85
}


