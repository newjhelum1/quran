import SwiftUI

/// The card, in its style and shape: Arabic and translation sized to fit, the reference in a top corner
/// and the Rafeeq mark in the opposite bottom one. It is laid out the same way in
/// either app language.
struct PictureCard: View {
    let arabic: String
    let translation: String?
    let translationRtl: Bool
    let reference: String
    let showArabic: Bool
    let showTranslation: Bool
    let loading: Bool
    let urduMode: Bool
    let indoPak: Bool
    let style: PictureStyle
    let ratio: PictureRatio

    var body: some View {
        let hasArabic = showArabic && !arabic.trimmingCharacters(in: .whitespaces).isEmpty
        let hasTranslation = showTranslation && !(translation ?? "").trimmingCharacters(in: .whitespaces).isEmpty
        GeometryReader { geo in
            // Sized by the card's area, so a tall or wide one reads as well as a square.
            let inner = (geo.size.width * geo.size.height).squareRoot() - 80
            let edge = style.inset(min(geo.size.width, geo.size.height))
            let arabicMax = min(max(inner * 0.13, 22), 42)
            let translationMax = min(max(inner * 0.065, 12), 20) + (translationRtl ? 3 : 0)
            ZStack {
                PictureBackdrop(style: style)
                Group {
                    if loading {
                        ProgressView().tint(style.ink)
                    } else {
                        // Space shared by how much each has to say.
                        let arabicLoad = Double(arabic.count) * 1.25
                        let translationLoad = Double(translation?.count ?? 0)
                        let arabicShare = hasArabic && hasTranslation
                            ? min(max((arabicLoad / (arabicLoad + translationLoad) * 10).rounded(), 3), 7) / 10 : 1
                        SharedColumn(firstShare: hasArabic && hasTranslation ? arabicShare : 1, spacing: 8) {
                            if hasArabic {
                                Text(verbatim: arabic)
                                    .font(indoPak ? AppFont.indopak(arabicMax * 1.08) : AppFont.quran(arabicMax))
                                    .foregroundStyle(style.ink)
                                    .lineSpacing(arabicMax * 0.35)
                                    .multilineTextAlignment(.center)
                                    .minimumScaleFactor(0.1)
                                    .environment(\.layoutDirection, .rightToLeft)
                            }
                            if hasTranslation, let translation {
                                Text(verbatim: translation)
                                    .font(translationRtl ? AppFont.urdu(translationMax) : AppFont.sans(translationMax))
                                    .foregroundStyle(style.sub)
                                    .lineSpacing(translationMax * (translationRtl ? 0.2 : 0.3))
                                    .multilineTextAlignment(.center)
                                    .minimumScaleFactor(0.1)
                                    .environment(\.layoutDirection, translationRtl ? .rightToLeft : .leftToRight)
                            }
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 32)
                .padding(.bottom, 48)
                .padding(edge)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(.easeOut(duration: 0.26), value: "\(arabic.count)\(translation?.count ?? 0)\(hasArabic)\(hasTranslation)\(loading)")
            }
            .overlay(alignment: urduMode ? .topTrailing : .topLeading) {
                Txt(reference, urduMode ? 15 : 12, style.sub, .semibold, family: urduMode ? .urdu : .sans)
                    .padding(12)
                    .padding(edge)
            }
            .overlay(alignment: urduMode ? .bottomLeading : .bottomTrailing) {
                CalligraphyMark(color: style.ink).aspectRatio(contentMode: .fit).frame(width: 24, height: 24)
                    .padding(12)
                    .padding(edge)
            }
        }
        .aspectRatio(ratio.value, contentMode: .fit)
        .environment(\.layoutDirection, .leftToRight)
    }
}
