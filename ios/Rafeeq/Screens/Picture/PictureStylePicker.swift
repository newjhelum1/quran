import SwiftUI

/// The picture's styles as small tiles of themselves in a row that scrolls sideways, the
/// chosen one ringed and ticked.
struct PictureStylePicker: View {
    @Binding var style: PictureStyle
    @Environment(\.palette) private var p

    var body: some View {
        ScrollView(.horizontal) {
        HStack(spacing: 6) {
            ForEach(PictureStyle.allCases) { option in
                let chosen = option == style
                Button {
                    withAnimation(.smooth) { style = option }
                } label: {
                    VStack(spacing: 6) {
                        // A little of the style itself, on a tile, so a torn sheet looks torn here too.
                        PictureBackdrop(style: option)
                            .frame(width: 46, height: 46)
                            .background(Color(uiColor: .tertiarySystemFill))
                            .clipShape(.rect(cornerRadius: 11, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color(uiColor: .separator), lineWidth: 0.5) }
                            .overlay {
                                if chosen {
                                    Image(systemName: "checkmark")
                                        .font(.footnote.bold())
                                        .foregroundStyle(option.ink)
                                        .transition(.scale.combined(with: .opacity))
                                }
                            }
                            .padding(3)
                            .overlay { RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(chosen ? p.accent : .clear, lineWidth: 2) }
                        Text(tr(option.titleKey))
                            .settingsFont(.caption)
                            .foregroundStyle(chosen ? p.accent : Color.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    .frame(width: 64)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr(option.titleKey))
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .padding(.vertical, 6)
        }
        .scrollIndicators(.hidden)
        .haptic(.selection, trigger: style)
    }
}
