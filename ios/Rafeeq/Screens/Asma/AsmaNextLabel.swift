import SwiftUI

/// The next name's button: its name, then the chevron that points onward.
struct AsmaNextLabel: View {
    let title: String

    var body: some View {
        HStack(spacing: 4) {
            Text(title)
            Image(systemName: "chevron.forward")
        }
    }
}
