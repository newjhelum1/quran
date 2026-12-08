import SwiftUI

/// Shrinks a touch while pressed and springs back on release, as the Android app's
/// Modifier.pressable. No highlight.
struct Pressable: ButtonStyle {
    var scale: CGFloat = 0.98
    @Environment(\.accessibilityReduceMotion) private var still

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed && !still
        configuration.label
            .contentShape(Rectangle())
            .scaleEffect(pressed ? scale : 1)
            .animation(Motion.easeOut(configuration.isPressed ? Motion.press : Motion.release), value: configuration.isPressed)
    }
}

extension View {
    /// The view as a button that shrinks a touch while pressed.
    func pressable(scale: CGFloat = 0.98, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { self }.buttonStyle(Pressable(scale: scale))
    }
}

/// Room under a tab's list; the tab bar and mini player keep their own room in the safe area.
let tabBottomPadding: CGFloat = 24
/// Room under a pushed screen's list; the home indicator and the mini player keep their own
/// room in the safe area, as on the tabs.
let screenBottomPadding: CGFloat = 24

/// The app bar: 56 tall under the status bar, a back arrow when [onBack] is set,
/// the title and a hairline below.
struct AppBar<Actions: View>: View {
    let title: String
    var onBack: (() -> Void)?
    var divider = true
    /// The slim Ramadan/Eid countdown under the bar, while one is near; Home has its banner instead.
    var countdown = true
    var background: Color?
    var content: Color?
    @ViewBuilder var actions: () -> Actions

    @Environment(\.palette) private var p
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        let ink = content ?? p.title
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                if let onBack {
                    Icon(.arrowBack, ink, 24)
                        .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                        .frame(width: 56, height: 56)
                        .pressable(scale: 0.9, onBack)
                } else {
                    Spacer().frame(width: 12)
                }
                Txt(title, 18, ink, .semibold, lines: 1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                actions()
            }
            .frame(height: 56)
            if divider { Rectangle().fill(p.divider).frame(height: 1) }
            if countdown { CountdownStrip() }
        }
        .background((background ?? p.background).ignoresSafeArea(edges: .top))
    }
}

extension AppBar where Actions == EmptyView {
    init(_ title: String, onBack: (() -> Void)? = nil, divider: Bool = true) {
        self.init(title: title, onBack: onBack, divider: divider) { EmptyView() }
    }
}

/// The location chip in the Home and Prayer Times app bars.
struct LocationPill: View {
    let label: String
    var ink: Color?
    var fill: Color?
    let action: () -> Void

    @Environment(\.palette) private var p

    var body: some View {
        let fg = ink ?? p.title
        HStack(spacing: 4) {
            Icon(.location, fg, 16)
            Txt(label, 13, fg, .medium, family: .sans, lines: 1).frame(maxWidth: 145, alignment: .leading).fixedSize(horizontal: true, vertical: false)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(fill ?? p.card.opacity(0.7), in: Capsule())
        .pressable(action)
    }
}

/// A section title on Home and the lists.
struct SectionTitle: View {
    let text: String
    @Environment(\.palette) private var p

    init(_ text: String) { self.text = text }

    var body: some View {
        Txt(text, 15, p.subtitle, .semibold).frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A settings row: icon, title, subtitle, on a rounded card.
struct SettingsCard: View {
    let icon: Glyph
    /// A mark from the assets (as GitHub's), drawn in the icon's colour in place of [icon].
    var mark: String?
    let title: String
    var subtitle: String?
    var toggle: Bool?
    var foreground: Color?
    var action: (() -> Void)?

    @Environment(\.palette) private var p

    var body: some View {
        let row = HStack(spacing: 12) {
            Group {
                if let mark {
                    Image(mark).renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(foreground ?? p.accent)
                        .frame(width: 21, height: 21)
                } else {
                    Icon(icon, foreground ?? p.accent, 22)
                }
            }
            .frame(width: 24)
            VStack(alignment: .leading, spacing: 4) {
                Txt(title, 14, p.title, .semibold, lines: 2)
                if let subtitle { Txt(subtitle, 14, p.subtitle) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let toggle { AppSwitch(on: toggle) { action?() } }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 14)
        .background(p.card, in: RoundedRectangle(cornerRadius: 12))
        if let action { row.pressable(action) } else { row }
    }
}

/// A choice in a picker. The selected card fades to the selected colour and its check pops in.
struct PickerTile: View {
    let title: String
    let selected: Bool
    var subtitle: String?
    let action: () -> Void

    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Txt(title, 15, selected ? p.selectedTitle : p.title, .semibold, lines: 2)
                if let subtitle { Txt(subtitle, 14, selected ? p.selectedSubtitle : p.subtitle, lines: 1) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if selected {
                Icon(.checkMark, p.selectedCard, 14)
                    .frame(width: 20, height: 20)
                    .background(p.selectedTitle, in: Circle())
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(12)
        .background(selected ? p.selectedCard : p.card, in: RoundedRectangle(cornerRadius: 12))
        .animation(still ? nil : .spring(response: 0.35, dampingFraction: 0.55), value: selected)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .pressable(action)
    }
}

/// An iOS-style switch in the app's accent.
struct AppSwitch: View {
    let on: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Toggle("", isOn: Binding(get: { on }, set: { _ in action() }))
            .labelsHidden()
            .tint(p.accent)
    }
}

/// A plain card with the app's rounding.
extension View {
    func card(_ color: Color, radius: CGFloat = 12) -> some View {
        background(color, in: RoundedRectangle(cornerRadius: radius))
    }
}

/// Tab labels with an accent line under the selected one that slides to the next.
struct Tabs: View {
    let labels: [String]
    let selected: Int
    let select: (Int) -> Void
    @Environment(\.palette) private var p
    @Namespace private var line

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                ForEach(labels.indices, id: \.self) { i in
                    let on = i == selected
                    Txt(labels[i], 15, on ? p.title : p.subtitle, on ? .semibold : .medium, lines: 1)
                        .fixedSize()
                        .frame(maxHeight: .infinity)
                        .overlay(alignment: .bottom) {
                            if on {
                                Rectangle().fill(p.accent).frame(height: 2)
                                    .matchedGeometryEffect(id: "line", in: line)
                            }
                        }
                        .padding(.horizontal, 14)
                        .contentShape(Rectangle())
                        .onTapGesture { select(i) }
                }
            }
            .padding(.horizontal, 8)
            .animation(.spring(response: 0.4, dampingFraction: 0.8), value: selected)
        }
        .frame(height: 48)
    }
}
