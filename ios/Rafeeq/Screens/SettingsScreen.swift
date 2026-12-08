import RafeeqCore
import SwiftUI

/// The settings shown on a sheet.
enum SettingSheet: String, Identifiable {
    case language, theme, juristic, highLatitude, hijriCorrection, timeFormat
    var id: String { rawValue }
}

/// The Settings tab, as the Android app's SettingsScreen.
struct SettingsScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.openURL) private var openURL
    @State private var sheet: SettingSheet?

    private struct Row: Identifiable {
        let id: String
        let icon: Glyph
        var mark: String?
        var title: String?
        let subtitle: String?
        let action: () -> Void
    }

    var body: some View {
        let s = RafeeqCore.Settings.shared
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let sections: [(String, [Row])] = [
            ("general", [
                Row(id: "language", icon: .translate, subtitle: languageLabel(s.language)) { sheet = .language },
                Row(id: "location", icon: .explore, subtitle: locationLabel()) { nav.push(.location) },
                Row(id: "appTheme", icon: .palette, subtitle: themeLabel(s.themeMode)) { sheet = .theme },
                Row(id: "customizeHome", icon: .tune, subtitle: tr("customizeHomeSubtitle")) { nav.push(.customizeHome) },
            ]),
            ("settingsSectionPrayer", [
                Row(id: "hijriCorrection", icon: .calendar, subtitle: tr(s.hijriCorrection.labelKey)) { sheet = .hijriCorrection },
                Row(id: "timeFormat", icon: .schedule, subtitle: tr(s.timeFormat.labelKey)) { sheet = .timeFormat },
                Row(id: "notification", icon: .notifications, subtitle: tr("settingsNotificationSubtitle")) { nav.push(.notificationSettings) },
                Row(id: "advancedOptions", icon: .tune, subtitle: tr("advancedOptionsSubtitle")) { nav.push(.prayerAdvanced) },
            ]),
            ("settingsSectionSupport", ([
                Row(id: "feedback", icon: .chatBubble, subtitle: tr("feedbackRowSubtitle")) { nav.push(.feedback) },
                // Once Rafeeq is on the App Store: straight to writing a review there.
                Links.appStore.map { store in
                    Row(id: "rateThisApp", icon: .starBorder, subtitle: tr("rateThisAppSubtitleAppStore")) { open(store + "?action=write-review") }
                },
                Row(id: "shareThisApp", icon: .share, subtitle: tr("shareThisAppSubtitle")) { share(Links.download) },
                Row(id: "contribute", icon: .code, mark: "BrandGitHub", subtitle: tr("contributeSubtitle")) { open(Links.repository) },
            ] as [Row?]).compactMap { $0 }),
            ("settingsSectionAppInfo", [
                Row(id: "privacyPolicy", icon: .privacyTip, subtitle: tr("privacyPolicySubtitle")) { open(Links.privacy) },
                Row(id: "termsAndConditions", icon: .gavel, subtitle: tr("termsAndConditionsSubtitle")) { open(Links.terms) },
                Row(id: "licenses", icon: .description, subtitle: tr("licensesSubtitle")) { nav.push(.licences) },
                Row(id: "website", icon: .public, mark: "BrandSazen", subtitle: tr("websiteSubtitle")) { open(Links.sazen) },
                Row(id: "version", icon: .tag, subtitle: "\(tr("versionSubtitle"))  •  \(version)") { nav.push(.version) },
            ]),
        ]

        VStack(spacing: 0) {
            AppBar(title: tr("settings"), onBack: { nav.tab = .home }) {
                #if DEBUG
                Icon(.developerMode, p.title, 24).frame(width: 48, height: 48).pressable(scale: 0.85) { nav.push(.developer) }
                #endif
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(sections.indices, id: \.self) { i in
                        if i > 0 { Spacer().frame(height: 24) }
                        SectionTitle(tr(sections[i].0))
                        Spacer().frame(height: 12)
                        VStack(spacing: 8) {
                            ForEach(sections[i].1) { row in
                                SettingsCard(icon: row.icon, mark: row.mark, title: tr(row.id), subtitle: row.subtitle, action: row.action)
                            }
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, tabBottomPadding)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
        }
        .background(p.background)
        .sheet(item: $sheet) { SettingSheetView(sheet: $0) }
    }

    private func open(_ url: String) { openURL(URL(string: url)!) }

    private func share(_ text: String) {
        let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
        var top = scene?.keyWindow?.rootViewController
        while let next = top?.presentedViewController { top = next }
        top?.present(activity, animated: true)
    }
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
@MainActor private var maxSheetHeight: CGFloat {
    ((UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.height ?? 800) * 0.85
}

/// A settings choice on a sheet: an icon and title, then the options. Picking one moves
/// the check, then the sheet slides away. Theme and language change after it has gone.
struct SettingSheetView: View {
    let sheet: SettingSheet
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var p
    @State private var picked: String?
    /// The options' height: the sheet takes just that (as the first note does), scrolling
    /// only when they would not fit.
    @State private var height: CGFloat = 420

    private struct Option: Identifiable {
        let id: String
        let title: String
        var subtitle: String?
        let apply: @MainActor () -> Void
    }

    var body: some View {
        let s = RafeeqCore.Settings.shared
        let (icon, title, options, selected, afterClose): (Glyph, String, [Option], String, Bool) = {
            switch sheet {
            case .language:
                return (.translate, tr("language"), AppLanguage.allCases.map { l in Option(id: l.code, title: languageLabel(l)) { s.setLanguage(l) } }, s.language.code, true)
            case .theme:
                return (.palette, tr("appTheme"), [ThemeMode.light, .system, .dark].map { m in Option(id: m.stored, title: themeLabel(m)) { s.setThemeMode(m) } }, s.themeMode.stored, true)
            case .juristic:
                return (.layers, tr("juristicMethod"), AsrMethod.allCases.map { m in Option(id: m.stored, title: tr(m.labelKey)) { s.setAsrMethod(m) } }, s.asrMethod.stored, false)
            case .highLatitude:
                return (.public, tr("highLatitudeRule"), HighLatitude.allCases.map { m in Option(id: m.stored, title: tr(m.labelKey)) { s.setHighLatitude(m) } }, s.highLatitude.stored, false)
            case .hijriCorrection:
                let today = LocalDate.today()
                return (.calendar, tr("hijriCorrection"), HijriCorrection.allCases.map { c in
                    Option(id: c.stored, title: tr(c.labelKey), subtitle: hijriShort(c.hijri(today))) { s.setHijriCorrection(c) }
                }, s.hijriCorrection.stored, false)
            case .timeFormat:
                return (.schedule, tr("timeFormat"), TimeFormat.allCases.map { f in Option(id: f.stored, title: tr(f.labelKey)) { s.setTimeFormat(f) } }, s.timeFormat.stored, false)
            }
        }()

        ScrollView {
            VStack(spacing: 0) {
                Icon(icon, p.accent, 30)
                    .frame(width: 64, height: 64)
                    .background(p.accent.opacity(0.1), in: Circle())
                Spacer().frame(height: 14)
                Txt(title, 21, p.title, .bold, align: .center).frame(maxWidth: .infinity)
                Spacer().frame(height: 18)
                VStack(spacing: 8) {
                    ForEach(options) { option in
                        PickerTile(title: option.title, selected: (picked ?? selected) == option.id, subtitle: option.subtitle) {
                            picked = option.id
                            if !afterClose { option.apply() }
                            Task {
                                // Long enough to see the check land before the sheet leaves.
                                try? await Task.sleep(for: .milliseconds(260))
                                dismiss()
                                if afterClose {
                                    try? await Task.sleep(for: .milliseconds(300))
                                    option.apply()
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 28)
            .padding(.bottom, 8)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([height > maxSheetHeight ? .large : .height(height)])
        .presentationDragIndicator(.visible)
        .presentationBackground(p.background)
        .blursBehind()
    }
}

/// Prayer & Calendar's advanced choices, in the settings' own cards: the calculation
/// method, the juristic method for Asr and the rule for high latitudes.
struct PrayerAdvancedScreen: View {
    @Environment(Navigator.self) private var nav
    @State private var sheet: SettingSheet?

    var body: some View {
        let s = RafeeqCore.Settings.shared
        PushedScreen(title: tr("advancedOptions")) {
            SettingsCard(icon: .clock, title: tr("calculationMethod"), subtitle: tr(s.calcMethod.labelKey)) { nav.push(.calculationMethod) }
            SettingsCard(icon: .layers, title: tr("juristicMethod"), subtitle: tr(s.asrMethod.labelKey)) { sheet = .juristic }
            SettingsCard(icon: .public, title: tr("highLatitudeRule"), subtitle: tr(s.highLatitude.labelKey)) { sheet = .highLatitude }
        }
        .sheet(item: $sheet) { SettingSheetView(sheet: $0) }
    }
}

/// The prayer time calculation methods, one card each.
struct CalculationMethodScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p

    var body: some View {
        let s = RafeeqCore.Settings.shared
        PushedScreen(title: tr("calculationMethod")) {
            ForEach(PrayerCalcMethod.allCases, id: \.self) { method in
                PickerTile(title: tr(method.labelKey), selected: s.calcMethod == method) { s.setCalcMethod(method) }
            }
        }
    }
}

/// A pushed screen: the app bar with back, then a centred list at most 760 wide.
struct PushedScreen<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 0) {
            AppBar(title, onBack: { nav.pop() })
            ScrollView {
                LazyVStack(spacing: 8, content: content)
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
                    .padding(.bottom, screenBottomPadding)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
            }
        }
        .background(p.background)
    }
}
