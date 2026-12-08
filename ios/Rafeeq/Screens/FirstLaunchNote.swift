import RafeeqCore
import SwiftUI

private let seenKey = "firstNoteSeen.v1"

extension View {
    /// The one-time note: the content was prepared with care, any mistake was never
    /// intended, and here is how to report one. Shown once, a moment after Home first
    /// appears; only its buttons close it, and it never comes back after that.
    func firstLaunchNote(onHome: Bool) -> some View { modifier(FirstLaunchNote(onHome: onHome)) }
}

private struct FirstLaunchNote: ViewModifier {
    let onHome: Bool
    @State private var seen = RafeeqCore.Settings.shared.flag(seenKey)
    @State private var visible = false
    @State private var height: CGFloat = 640
    @Environment(\.palette) private var p
    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        content
            .task(id: onHome && !seen) {
                guard onHome && !seen else { return }
                try? await Task.sleep(for: .milliseconds(700)) // let Home settle first
                if !Task.isCancelled { visible = true }
            }
            .sheet(isPresented: $visible) {
                NoteContent(
                    onHeight: { height = $0 },
                    begin: close,
                    report: {
                        close()
                        openURL(URL(string: Links.reportMistake)!) { opened in
                            if !opened { Toast.show(Links.reportEmail) }
                        }
                    }
                )
                .presentationDetents([.height(height)])
                .presentationBackground(p.background)
                .interactiveDismissDisabled()
            }
    }

    private func close() {
        RafeeqCore.Settings.shared.setFlag(seenKey)
        seen = true
        visible = false
    }
}

private struct NoteContent: View {
    let onHeight: (CGFloat) -> Void
    let begin: () -> Void
    let report: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        ScrollView {
            VStack(spacing: 0) {
                Logo()
                Txt(tr("firstNoteTitle"), 22, p.title, .bold, align: .center, leading: urdu ? 8 : 22 * 0.05)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 18)
                    .reveal(0.16)
                Txt(tr("firstNoteMessage"), 16, p.subtitle, align: .center, leading: urdu ? 6 : 16 * 0.25)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 10)
                    .reveal(0.24)
                VStack(spacing: 4) {
                    Txt(tr("firstNoteDua"), 20, p.title, family: .urdu, align: .center)
                        .frame(maxWidth: .infinity)
                        .environment(\.layoutDirection, .rightToLeft)
                    if !urdu {
                        Text(tr("firstNoteDuaEnglish"))
                            .font(AppFont.sans(13))
                            .italic()
                            .foregroundStyle(p.subtitle)
                            .multilineTextAlignment(.center)
                            .lineSpacing(13 * 0.2)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .frame(maxWidth: .infinity)
                .background(p.accent.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
                .padding(.top, 16)
                .reveal(0.32)
                Pill(label: tr("firstNoteBegin"), filled: true, action: begin).padding(.top, 24).reveal(0.4)
                Pill(label: tr("reportMistake"), filled: false, icon: .mail, action: report).padding(.top, 10).reveal(0.46)
            }
            .padding(.horizontal, 24)
            .padding(.top, 32)
            .padding(.bottom, 8)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            // The sheet takes the note's height, so nothing empty sits under the buttons.
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { onHeight($0) }
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

/// The app's logo, a square with softly rounded corners, springing in with a soft frame behind it.
private struct Logo: View {
    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = false
    @State private var ring = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(p.accent.opacity(0.1))
                .frame(width: 148, height: 148)
                .scaleEffect(ring ? 1 : 0.7)
                .opacity(ring ? 1 : 0)
            AppLogo(size: 120, corner: 4)
                .scaleEffect(shown ? 1 : 0.6)
                .opacity(shown ? 1 : 0)
        }
        .frame(width: 148, height: 148)
        .onAppear {
            if still {
                shown = true
                ring = true
                return
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.55).delay(0.12)) { shown = true }
            withAnimation(Motion.easeOut(0.9).delay(0.26)) { ring = true }
        }
    }
}

private struct Pill: View {
    let label: String
    let filled: Bool
    var icon: Glyph?
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        let fg = filled ? p.checkForeground : p.accent
        HStack(spacing: 8) {
            if let icon { Icon(icon, fg, 22) }
            Txt(label, 16, fg, .semibold, lines: 1)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 52)
        .background(filled ? p.accent : p.accent.opacity(0.1), in: Capsule())
        .pressable(scale: 0.97, action)
    }
}

private struct Reveal: ViewModifier {
    let delay: Double
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 14)
            .onAppear {
                if still { shown = true } else { withAnimation(Motion.easeOut(0.42).delay(delay)) { shown = true } }
            }
    }
}

private extension View {
    func reveal(_ delay: Double) -> some View { modifier(Reveal(delay: delay)) }
}
