import SwiftUI

/// Share Now in white on the share gradient, a capsule as tall as a large button.
struct ShareNowLabel: View {
    var body: some View {
        Label(tr("homeShareNow"), systemImage: "square.and.arrow.up")
            .settingsFont(.body)
            .bold()
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 50)
            .background(ShareGradient.linear, in: Capsule())
            .shadow(color: ShareGradient.colors[1].opacity(0.3), radius: 8, y: 3)
            .contentShape(Capsule())
    }
}
