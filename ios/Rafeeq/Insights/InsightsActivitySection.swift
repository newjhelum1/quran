import RafeeqCore
import SwiftUI

/// The counts: azans played, shares, pictures shared, bookmarks, the day streak and days active; when the
/// person joined; and that all of it stays on the device.
struct InsightsActivitySection: View {
    @State private var insights = Insights.shared
    @Environment(\.appLanguage) private var language

    var body: some View {
        Section {
            InsightsCountRow(title: tr("insightsAzans"), symbol: "speaker.wave.2", value: insights.azans)
            InsightsCountRow(title: tr("insightsShares"), symbol: "square.and.arrow.up", value: insights.shares)
            InsightsCountRow(title: tr("insightsPictures"), symbol: "photo.on.rectangle.angled", value: insights.pictures)
            InsightsCountRow(title: tr("insightsBookmarks"), symbol: "bookmark", value: RafeeqCore.Settings.shared.bookmarks.count)
            InsightsCountRow(title: tr("insightsStreak"), symbol: "flame", value: insights.streak)
            InsightsCountRow(title: tr("insightsDaysActive"), symbol: "calendar", value: insights.daysActive)
            LabeledContent {
                Text(insights.joined.formatted(Date.FormatStyle(date: .long, time: .omitted).locale(Locale(identifier: language.code))))
            } label: {
                Label(tr("insightsJoined"), systemImage: "person.crop.circle.badge.checkmark")
                    .settingsFont(.body)
            }
        } header: {
            SettingsSectionHeader(title: tr("insightsActivity"))
        } footer: {
            Label(tr("insightsPrivacy"), systemImage: "lock.fill")
                .settingsFont(.footnote)
        }
    }
}
