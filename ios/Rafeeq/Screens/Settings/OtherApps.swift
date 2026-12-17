import RafeeqCore
import SwiftUI

/// One of the team's apps on the App Store: its name, a line on what it is for (English,
/// Urdu), its icon in the assets and its App Store id.
struct OtherApp: Identifiable {
    let name: String
    let tagline: String
    let taglineUr: String
    let icon: String
    let appStoreID: String
    var id: String { appStoreID }
    var url: URL? { URL(string: "https://apps.apple.com/app/id\(appStoreID)") }
}

/// The team's live apps and games on the App Store (developer "Sazen"), in the order of its
/// developer page: Android's list (`otherApps` in SettingSheets.kt) for the apps that are on
/// iOS too. None of them is yet (2026-12-17), so More from Sazen stays hidden until the first
/// one is added here, with its icon in the assets.
let otherApps: [OtherApp] = []

/// The team's apps in the app-wide search, as they are in Settings.
@MainActor
var otherAppEntries: [AppEntry] {
    guard !Brand.quran else { return [] }
    let place = Bi("Settings › More from Sazen", "ترتیبات › سازن کی مزید ایپس")
    return otherApps.map { app in
        AppEntry(title: Bi(app.name, app.name), place: place, icon: .apps, keys: "\(app.tagline) \(app.taglineUr) sazen other apps games") {
            $0.open("https://apps.apple.com/app/id\(app.appStoreID)")
        }
    }
}

/// The team's other apps at the end of Settings: each one's icon, name and a line on what it
/// is for, so a glance tells what each is. A tap opens it on the App Store. Rafeeq's only.
struct MoreFromSazenSection: View {
    var body: some View {
        if !Brand.quran && !otherApps.isEmpty {
            Section {
                ForEach(otherApps) { app in
                    if let url = app.url {
                        Link(destination: url) { OtherAppRow(app: app) }
                    }
                }
            } header: {
                SettingsSectionHeader(title: tr("moreFromSazen"))
            }
        }
    }
}

private struct OtherAppRow: View {
    let app: OtherApp
    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 46

    var body: some View {
        HStack(spacing: 12) {
            Image(app.icon)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(RoundedRectangle(cornerRadius: size * 0.225, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name).settingsFont(.body).foregroundStyle(Color.primary).lineLimit(1)
                Text(RafeeqCore.Settings.shared.language.rtl ? app.taglineUr : app.tagline)
                    .settingsFont(.subheadline).foregroundStyle(Color.secondary).lineLimit(2)
            }
            Spacer(minLength: 8)
            Image(systemName: "arrow.up.right")
                .font(.footnote.bold())
                .foregroundStyle(Color.secondary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 2)
    }
}
