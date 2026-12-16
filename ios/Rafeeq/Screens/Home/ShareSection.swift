import SwiftUI

/// Sharing the app: why (it is free of ads, and the hadith on guiding to good) and Share Now,
/// on a card edged in the share gradient, the button filled with it.
struct ShareSection: View {
    var body: some View {
        let hadith = tr("homeHadithText")
        let source = tr("homeHadithSource")
        let text = "\(hadith)\n\n\(source)\n\n\(tr("shareThisApp")): https://rafeeq.teamsazen.com"
        Section {
            VStack(alignment: .leading, spacing: 12) {
                Text(tr("homeAdFreeMessage"))
                    .settingsFont(.headline)
                    .foregroundStyle(Color.primary)
                Text(hadith)
                    .settingsFont(.body)
                    .foregroundStyle(Color.primary)
                Text(source)
                    .settingsFont(.footnote)
                    .foregroundStyle(Color.secondary)
                ShareLink(item: text) {
                    ShareNowLabel()
                }
                .buttonStyle(HomePress())
                .simultaneousGesture(TapGesture().onEnded { Insights.shared.countShare() })
                .padding(.top, 4)
            }
            .padding(16)
            .homeCard(fill: Color(uiColor: .secondarySystemGroupedBackground), edge: ShareGradient.diagonal, width: 1.5)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        } header: {
            HomeSectionHeader(title: tr("homeShareRafeeq"))
        }
    }
}
