import RafeeqCore
import SwiftUI

/// A settings choice as an iOS sheet: a titled list of options, the current one ticked.
/// A pick applies at once, the tick moves, and the sheet closes.
struct NativeOptionSheet: View {
    let sheet: SettingSheet
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var p
    @State private var picked: String?
    @State private var end: CGFloat = 0

    var body: some View {
        let (title, options, selected) = content
        NavigationStack {
            List {
                Section {
                    ForEach(options) { option in
                        let last = option.id == options.last?.id
                        Button { choose(option) } label: {
                            LabeledContent {
                                if (picked ?? selected) == option.id {
                                    Image(systemName: "checkmark").foregroundStyle(p.accent).bold()
                                }
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(option.title).settingsFont(.body).foregroundStyle(Color.primary)
                                    if let subtitle = option.subtitle, !subtitle.isEmpty {
                                        Text(subtitle).settingsFont(.subheadline).foregroundStyle(Color.secondary)
                                    }
                                }
                            }
                        }
                        .modifier(MarksEndIf(last: last, end: $end))
                    }
                }
            }
            .contentMargins(.horizontal, 12, for: .scrollContent)
            // Set on the list itself too: the sheet holds every row, so nothing scrolls or bounces.
            .scrollDisabled(true)
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("done")) { dismiss() }
                }
            }
        }
        .fitsSheetToContent(end: end)
        .haptic(.selection, trigger: picked)
        .presentationDragIndicator(.visible)
        .followsAppSettings()
    }

    private func choose(_ option: SheetOption) {
        picked = option.id
        // The language turns the whole app around (right to left): only once the sheet has gone.
        let afterClose = sheet == .language
        if !afterClose { option.apply() }
        Task {
            // Long enough to see the tick land before the sheet goes.
            try? await Task.sleep(for: .milliseconds(300))
            dismiss()
            if afterClose {
                try? await Task.sleep(for: .milliseconds(350))
                option.apply()
            }
        }
    }

    /// The sheet's title, its choices and the one in use.
    private var content: (String, [SheetOption], String) {
        let s = RafeeqCore.Settings.shared
        let layout = HomeLayout.shared
        switch sheet {
        case .language:
            return (tr("language"), AppLanguage.allCases.map { l in SheetOption(id: l.code, title: languageLabel(l)) { AppDirection.setLanguage(l) } }, s.language.code)
        case .juristic:
            return (tr("juristicMethod"), AsrMethod.allCases.map { m in SheetOption(id: m.stored, title: tr(m.labelKey)) { s.setAsrMethod(m) } }, s.asrMethod.stored)
        case .highLatitude:
            return (tr("highLatitudeRule"), HighLatitude.allCases.map { m in SheetOption(id: m.stored, title: tr(m.labelKey)) { s.setHighLatitude(m) } }, s.highLatitude.stored)
        case .hijriCorrection:
            let today = LocalDate.today()
            return (tr("hijriCorrection"), HijriCorrection.allCases.map { c in
                SheetOption(id: c.stored, title: tr(c.labelKey), subtitle: hijriShort(c.hijri(today))) { s.setHijriCorrection(c) }
            }, s.hijriCorrection.stored)
        case .timeFormat:
            return (tr("timeFormat"), TimeFormat.allCases.map { f in SheetOption(id: f.stored, title: tr(f.labelKey)) { s.setTimeFormat(f) } }, s.timeFormat.stored)
        case .notificationTiming:
            let urdu = s.language.rtl
            return (timingTitle(urdu), NotificationTiming.allCases.map { t in
                SheetOption(id: "\(t.minutesEarlier)", title: timingLabel(t, urdu)) { s.setNotificationTiming(t) }
            }, "\(s.notifications.timing.minutesEarlier)")
        case .theme:
            return (tr("appTheme"), [ThemeMode.system, .light, .dark].map { mode in
                SheetOption(id: mode.stored, title: themeLabel(mode)) { s.setThemeMode(mode) }
            }, s.themeMode.stored)
        case .tabBar:
            // This has its own sheet (SettingSheetView sends it there).
            return ("", [], "")
        }
    }
}
