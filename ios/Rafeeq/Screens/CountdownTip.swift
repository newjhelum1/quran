import RafeeqCore
import SwiftUI

private let tipSeenKey = "homeCountdownTipSeen.v1"

extension View {
    /// Once, while Home shows the big Ramadan or Eid countdown: a sheet showing it can shrink
    /// to the slim bar under the title, both pictured to pick from, and the way to Customize
    /// Home. Waits until the first-launch note has been read.
    func countdownTip(showing: Bool) -> some View { modifier(CountdownTip(showing: showing)) }
}

private struct CountdownTip: ViewModifier {
    let showing: Bool
    @State private var visible = false
    @State private var height: CGFloat = 560
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p

    func body(content: Content) -> some View {
        content
            .task(id: showing) {
                let settings = RafeeqCore.Settings.shared
                guard showing, !settings.flag(tipSeenKey), settings.flag(firstNoteSeenKey) else { return }
                try? await Task.sleep(for: .milliseconds(1500)) // let Home settle and the countdown be seen first
                guard !Task.isCancelled, SheetBlur.shared.open == 0 else { return }
                settings.setFlag(tipSeenKey)
                visible = true
            }
            .sheet(isPresented: $visible) {
                TipContent(onHeight: { height = $0 }, done: { visible = false }, customize: {
                    visible = false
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

/// A small picture of Home with the big countdown or the slim bar; picking it switches Home to it.
private struct LayoutChoice: View {
    let big: Bool
    let selected: Bool
    let label: String
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        let sky = CountdownColors.of(dark: p.dark)
        let skyFill = LinearGradient(colors: [sky.top, sky.middle, sky.bottom], startPoint: .top, endPoint: .bottom)
        let edge = selected ? p.accent : p.divider
        VStack(spacing: 10) {
            VStack(spacing: 0) {
                // The title bar.
                HStack {
                    Capsule().fill(big ? sky.ink.opacity(0.7) : p.title.opacity(0.6)).frame(width: 34, height: 6)
                    Spacer()
                    Capsule().fill(p.subtitle.opacity(0.25)).frame(width: 22, height: 8)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(big ? sky.top : p.background)
                if big {
                    VStack(spacing: 5) {
                        Capsule().fill(sky.inkSoft.opacity(0.7)).frame(width: 40, height: 3)
                        Text("61:00:14").font(.system(size: 15, weight: .bold)).foregroundStyle(sky.ink)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .background(skyFill)
                } else {
                    HStack(spacing: 4) {
                        Circle().fill(sky.moon).frame(width: 4, height: 4)
                        Capsule().fill(sky.inkSoft).frame(width: 30, height: 3)
                        Capsule().fill(sky.ink).frame(width: 18, height: 4)
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 14)
                    .background(skyFill)
                }
                // Home's cards, more of them in sight with the slim bar.
                VStack(alignment: .leading, spacing: 6) {
                    Capsule().fill(p.subtitle.opacity(0.3)).frame(width: 44, height: 4)
                    RoundedRectangle(cornerRadius: 8).fill(p.card).frame(height: 34)
                    ForEach(0..<2, id: \.self) { _ in
                        HStack(spacing: 5) {
                            ForEach(0..<3, id: \.self) { _ in RoundedRectangle(cornerRadius: 7).fill(p.card).frame(height: 30) }
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(8)
            }
            .frame(height: 176)
            .background(p.background)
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
        .animation(.easeInOut(duration: 0.18), value: selected)
        .pressable(scale: 0.96, action)
    }
}
