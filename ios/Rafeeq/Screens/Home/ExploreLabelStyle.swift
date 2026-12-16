import SwiftUI

/// An Explore tile's icon and name side by side, the icon in a fixed column so the names line up.
struct ExploreLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            configuration.icon.frame(width: 26)
            configuration.title
        }
    }
}
