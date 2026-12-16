import RafeeqCore
import SwiftUI

/// The Ramadan or Eid countdown as Home's first card; a tap asks whether to keep it.
struct HomeCountdownSection: View {
    let state: Countdown.State
    let second: Int

    var body: some View {
        Section {
            Button(action: CountdownSheet.shared.show) {
                HomeCountdownCard(state: state, second: second)
            }
            .buttonStyle(HomePress(scale: 0.98))
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }
}
