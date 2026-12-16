import SwiftUI

/// The surah's Play: Liquid Glass in the app's colour where the system has it, a filled
/// capsule before.
struct ProminentPlayStyle: ViewModifier {
    let tint: Color

    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.buttonStyle(.glassProminent).tint(tint)
        } else {
            content.buttonStyle(.borderedProminent).buttonBorderShape(.capsule).tint(tint)
        }
    }
}
