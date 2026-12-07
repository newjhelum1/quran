import SwiftUI

/// The app's first screen while the iOS port is being built: the logo, and a line
/// in each of the app's fonts to show they load.
struct RootView: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let palette = scheme == .dark ? Palette.dark : Palette.light
        VStack(spacing: 20) {
            if let logo = UIImage(named: "logo.png") {
                Image(uiImage: logo)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 120, height: 120)
            }
            Text("بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ")
                .font(AppFont.quran(30))
                .foregroundStyle(palette.title)
            Text("رفیق")
                .font(AppFont.urdu(28))
                .foregroundStyle(palette.accent)
            Text("Rafeeq for iOS")
                .font(AppFont.sans(18))
                .foregroundStyle(palette.subtitle)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
        .environment(\.palette, palette)
    }
}

#Preview {
    RootView().environment(Features.shared)
}
