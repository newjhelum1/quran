import RafeeqCore
import SwiftUI

let firstNoteSeenKey = "firstNoteSeen.v1"

extension View {
    /// The one-time note: the content was prepared with care, any mistake was never
    /// intended, and here is how to report one. Shown once, a moment after Home first
    /// appears; only its buttons close it, and it never comes back after that.
    func firstLaunchNote(onHome: Bool) -> some View { modifier(FirstLaunchNote(onHome: onHome)) }
}

private struct FirstLaunchNote: ViewModifier {
    let onHome: Bool
    @State private var seen = RafeeqCore.Settings.shared.flag(firstNoteSeenKey)
    @State private var visible = false
    @State private var height: CGFloat = 640
    @Environment(\.palette) private var p

    func body(content: Content) -> some View {
        content
            .task(id: onHome && !seen) {
                guard onHome && !seen else { return }
                try? await Task.sleep(for: .milliseconds(700)) // let Home settle first
                if !Task.isCancelled { visible = true }
            }
            .sheet(isPresented: $visible) {
                NoteContent(onHeight: { height = $0 }, begin: close)
                    .presentationDetents([.height(height)])
                    .presentationDragIndicator(.hidden)
                    .interactiveDismissDisabled()
                    .tint(p.accent)
                    .blursBehind()
            }
    }

    private func close() {
        RafeeqCore.Settings.shared.setFlag(firstNoteSeenKey)
        seen = true
        visible = false
    }
}

/// The note as an iOS sheet: a symbol, the title, the message, the dua on a soft card, and Begin.
private struct NoteContent: View {
    let onHeight: (CGFloat) -> Void
    let begin: () -> Void
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    var body: some View {
        let urdu = language.rtl
        ScrollView {
            VStack(spacing: 0) {
                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 54))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(p.accent)
                    .padding(.top, 32)
                    .reveal(0.05)
                    .accessibilityHidden(true)
                Text(tr("firstNoteTitle"))
                    .settingsFont(.title2)
                    .bold()
                    .multilineTextAlignment(.center)
                    .padding(.top, 14)
                    .reveal(0.12)
                Text(tr("firstNoteMessage"))
                    .settingsFont(.body)
                    .foregroundStyle(Color.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 10)
                    .reveal(0.2)
                VStack(spacing: 6) {
                    Txt(tr("firstNoteDua"), 19, p.title, family: .urdu, align: .center)
                        .frame(maxWidth: .infinity)
                        .environment(\.layoutDirection, .rightToLeft)
                    if !urdu {
                        Text(tr("firstNoteDuaEnglish"))
                            .settingsFont(.footnote)
                            .italic()
                            .foregroundStyle(Color.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity)
                .background(Color(uiColor: .tertiarySystemFill), in: .rect(cornerRadius: 18, style: .continuous))
                .padding(.top, 18)
                .reveal(0.28)
                Button(action: begin) {
                    Text(tr("firstNoteBegin"))
                        .settingsFont(.headline)
                        .frame(maxWidth: .infinity, minHeight: 34)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .padding(.top, 22)
                .reveal(0.36)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 12)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            // The sheet takes the note's height, so nothing empty sits under the button.
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { onHeight($0) }
        }
        .scrollBounceBehavior(.basedOnSize)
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
