import RafeeqCore
import SwiftUI

private let tipSeenKey = "homeCountdownPromptSeen.v2"

/// The countdown's question: keep it on Home or hide it (Customize Home brings it back). It
/// asks once by itself and on a tap on the countdown; RootView presents it.
@MainActor @Observable final class CountdownSheet {
    static let shared = CountdownSheet()
    var visible = false
    func show() { visible = true }
}

extension View {
    /// Once, while Home shows the Ramadan or Eid countdown: opens the countdown's sheet.
    /// Waits until the first-launch note has been read.
    func countdownTip(showing: Bool) -> some View { modifier(CountdownTip(showing: showing)) }

    /// Asks the countdown's question whenever it is asked for.
    func countdownSheetHost() -> some View { modifier(CountdownSheetHost()) }
}

private struct CountdownTip: ViewModifier {
    let showing: Bool

    func body(content: Content) -> some View {
        content.task(id: showing) {
            let settings = RafeeqCore.Settings.shared
            guard showing, !settings.flag(tipSeenKey), settings.flag(firstNoteSeenKey) else { return }
            try? await Task.sleep(for: .milliseconds(1500)) // let Home settle and the countdown be seen first
            guard !Task.isCancelled, SheetBlur.shared.open == 0 else { return }
            settings.setFlag(tipSeenKey)
            CountdownSheet.shared.show()
        }
    }
}

/// The question, as an iOS alert: Keep It, or Hide It, which folds the countdown away.
private struct CountdownSheetHost: ViewModifier {
    func body(content: Content) -> some View {
        let sheet = CountdownSheet.shared
        content
            .alert(tr("countdownPromptTitle"), isPresented: Binding(get: { sheet.visible }, set: { sheet.visible = $0 })) {
                Button(tr("countdownKeep"), role: .cancel) {}
                Button(tr("countdownHide"), role: .destructive, action: hide)
            } message: {
                Text(tr("countdownPromptBody"))
            }
    }

    private func hide() {
        withAnimation(.smooth(duration: 0.45)) { HomeLayout.shared.setCountdown(false) }
    }
}
