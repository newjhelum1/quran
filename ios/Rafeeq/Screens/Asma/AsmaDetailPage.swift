import RafeeqCore
import SwiftUI

/// A name's page: the name large in Arabic with its transliteration and meaning, then its
/// meaning in the other language and, where there is one, its explanation.
struct AsmaDetailPage: View {
    let item: AsmaName
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language == .urdu
        let description = item.description(urdu: urdu)
        let other = urdu ? item.meaning : item.urduMeaning
        List {
            Section {
                VStack(spacing: 6) {
                    Text("\(asmaTitle(nabi: item.nabi)) · \(localNumber(item.number))")
                        .settingsFont(.footnote)
                        .bold()
                        .foregroundStyle(p.accent)
                    AsmaArabic(text: item.name, size: 84, min: 30)
                        .frame(height: 170)
                    Text(item.transliteration)
                        .settingsFont(.title2)
                        .bold()
                        .multilineTextAlignment(.center)
                    Text(item.meaning(urdu: urdu))
                        .settingsFont(.body)
                        .foregroundStyle(Color.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
            }
            // The other language's meaning, so both are always a glance away.
            if !other.isEmpty {
                Section {
                    if urdu {
                        Text(other).settingsFont(.body)
                    } else {
                        Text(other)
                            .font(AppFont.urdu(22))
                            .lineSpacing(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .environment(\.layoutDirection, .rightToLeft)
                    }
                } header: {
                    SettingsSectionHeader(title: tr("asmaulhusnaMeaning"))
                }
            }
            if !description.isEmpty {
                Section {
                    Text(description)
                        .settingsFont(.body)
                        .lineSpacing(4)
                } header: {
                    SettingsSectionHeader(title: tr("asmaulhusnaExplanation"))
                }
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .contentMargins(.horizontal, 12, for: .scrollContent)
    }
}
