import SwiftUI

/// A label whose icon sits by the first line of a title that may wrap.
struct TopAlignedLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            configuration.icon
            configuration.title
        }
    }
}
