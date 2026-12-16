import SwiftUI

/// The app icon as a picture, light or dark with the app's theme.
struct AppLogo: View {
    var size: CGFloat
    var corner: CGFloat?
    @Environment(\.palette) private var p

    var body: some View {
        let name = (Brand.quran ? "QuranLogo" : "RafeeqLogo") + (p.dark ? "" : "Light")
        Image(name)
            .resizable()
            .scaledToFill()
            .frame(width: size, height: size)
            .clipShape(.rect(cornerRadius: corner ?? size / 2, style: .continuous))
    }
}
