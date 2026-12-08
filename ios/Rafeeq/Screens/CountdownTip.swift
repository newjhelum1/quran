import RafeeqCore
import SwiftUI

private let tipSeenKey = "homeCountdownTipSeen.v1"

/// The countdown's sheet: big or slim, both pictured, and the way to Customize Home. It opens
/// once by itself and on a tap on the countdown; RootView presents it.
@MainActor @Observable final class CountdownSheet {
    static let shared = CountdownSheet()
    var visible = false
    func show() { visible = true }
}

extension View {
    /// Once, while Home shows the big Ramadan or Eid countdown: opens the countdown's sheet.
    /// Waits until the first-launch note has been read.
    func countdownTip(showing: Bool) -> some View { modifier(CountdownTip(showing: showing)) }

    /// Presents the countdown's sheet whenever it is asked for.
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

private struct CountdownSheetHost: ViewModifier {
    @State private var height: CGFloat = 560
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p

    func body(content: Content) -> some View {
        let sheet = CountdownSheet.shared
        content
            .sheet(isPresented: Binding(get: { sheet.visible }, set: { sheet.visible = $0 })) {
                TipContent(onHeight: { height = $0 }, done: { sheet.visible = false }, customize: {
                    sheet.visible = false
                    Task {
                        try? await Task.sleep(for: .milliseconds(350))
                        nav.push(.customizeHome)
                    }
                })
                .presentationDetents([.height(height)])
                .presentationDragIndicator(.visible)
                .presentationBackground(p.background)
                .blursBehind()
            }
    }
}

private struct TipContent: View {
    let onHeight: (CGFloat) -> Void
    let done: () -> Void
    let customize: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let layout = HomeLayout.shared
        let urdu = language.rtl
        ScrollView {
            VStack(spacing: 0) {
                Txt(tr("countdownTipTitle"), 20, p.title, .bold, align: .center, leading: urdu ? 6 : 2).frame(maxWidth: .infinity)
                Spacer().frame(height: 8)
                Txt(tr("countdownTipBody"), 15, p.subtitle, align: .center, leading: urdu ? 8 : 4).frame(maxWidth: .infinity)
                Spacer().frame(height: 18)
                HStack(spacing: 10) {
                    LayoutChoice(big: true, selected: layout.bigCountdown, label: tr("countdownTipBig")) { layout.setBigCountdown(true) }
                    LayoutChoice(big: false, selected: !layout.bigCountdown, label: tr("countdownTipSlim")) { layout.setBigCountdown(false) }
                }
                Spacer().frame(height: 20)
                Pill(label: tr("gotIt"), filled: true, action: done)
                Spacer().frame(height: 8)
                Pill(label: tr("customizeHome"), filled: false, icon: .tune, action: customize)
            }
            .padding(.horizontal, 12)
            .padding(.top, 28)
            .padding(.bottom, 12)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { onHeight($0) }
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

/// Home itself, small, with the big countdown or the slim bar; picking it switches Home to it.
private struct LayoutChoice: View {
    let big: Bool
    let selected: Bool
    let label: String
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        let edge = selected ? p.accent : p.divider
        // The top of Home as wide as the phone, scaled down to the tile; only the tile takes taps.
        let width = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.bounds.width ?? 390
        VStack(spacing: 10) {
            Color.clear
                .aspectRatio(1 / 1.25, contentMode: .fit)
                .overlay(alignment: .topLeading) {
                    GeometryReader { g in
                        HomeScreen(previewBigCountdown: big)
                            .frame(width: width, height: width * 1.25)
                            .scaleEffect(g.size.width / width, anchor: .topLeading)
                    }
                    .allowsHitTesting(false)
                }
                .clipShape(RoundedRectangle(cornerRadius: 18))
                .overlay(RoundedRectangle(cornerRadius: 18).stroke(edge, lineWidth: selected ? 2 : 1))
            HStack(spacing: 8) {
                ZStack {
                    Circle().fill(selected ? p.accent : p.background)
                    Circle().stroke(edge, lineWidth: 1.5)
                    if selected { Icon(.check, p.background, 14) }
                }
                .frame(width: 20, height: 20)
                Txt(label, 14, selected ? p.title : p.subtitle, .semibold, lines: 1)
            }
        }
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
        .animation(.easeInOut(duration: 0.18), value: selected)
        .pressable(scale: 0.96, action)
    }
}
