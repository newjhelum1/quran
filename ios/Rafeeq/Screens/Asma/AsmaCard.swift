import RafeeqCore
import SwiftUI

/// A name on a card the colour of a list's rows: its number, a heart when kept, the name in
/// Arabic, its transliteration and meaning.
struct AsmaCard: View {
    let item: AsmaName
    let action: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let favourite = RafeeqCore.Settings.shared.isAsmaFavourite(item.ref)
        Button(action: action) {
            VStack(spacing: 4) {
                HStack {
                    Text(localNumber(item.number))
                        .settingsFont(.caption)
                        .bold()
                        .monospacedDigit()
                        .foregroundStyle(p.accent)
                    Spacer()
                    if favourite {
                        Image(systemName: "heart.fill")
                            .font(.caption)
                            .foregroundStyle(p.accent)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                AsmaArabic(text: item.name, size: 40)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(item.transliteration)
                    .settingsFont(.headline)
                    .foregroundStyle(Color.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text(item.meaning(urdu: language == .urdu))
                    .settingsFont(.footnote)
                    .foregroundStyle(Color.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(12)
            .frame(height: 170)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: .rect(cornerRadius: 18))
            .contentShape(.rect(cornerRadius: 18))
            .animation(.smooth, value: favourite)
        }
        .buttonStyle(HomePress())
        .accessibilityElement(children: .combine)
    }
}
