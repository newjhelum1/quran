import RafeeqCore
import SwiftUI

/// Automatic, Light and Dark side by side, each a little phone showing Home in that look,
/// with a round tick under it, as in iOS's Display settings.
struct OnboardingThemePicker: View {
    var body: some View {
        let settings = RafeeqCore.Settings.shared
        HStack(spacing: 0) {
            ForEach([ThemeMode.system, .light, .dark], id: \.self) { mode in
                OnboardingThemeOption(mode: mode, chosen: settings.themeMode == mode) {
                    withAnimation(.smooth) { settings.setThemeMode(mode) }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 12)
        .haptic(.selection, trigger: settings.themeMode)
    }
}

private struct OnboardingThemeOption: View {
    let mode: ThemeMode
    let chosen: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                OnboardingThemePhone(mode: mode)
                    .frame(width: 72, height: 142)
                Text(themeLabel(mode))
                    .settingsFont(.subheadline)
                    .foregroundStyle(Color.primary)
                Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(chosen ? p.accent : Color(uiColor: .tertiaryLabel))
                    .contentTransition(.symbolEffect(.replace))
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(themeLabel(mode))
        .accessibilityAddTraits(chosen ? [.isButton, .isSelected] : .isButton)
    }
}

/// A little phone showing the Home screen in a theme, drawn rather than pictured: the date,
/// today's prayers with the next one picked out, the ayah of the day and the tab bar;
/// Automatic is light on the left and dark on the right.
private struct OnboardingThemePhone: View {
    let mode: ThemeMode

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 15, style: .continuous)
        ZStack {
            MiniHome(dark: mode == .dark)
            if mode == .system {
                // Dark on exactly the right half.
                MiniHome(dark: true)
                    .mask {
                        HStack(spacing: 0) {
                            Color.clear
                            Color.black
                        }
                    }
            }
        }
        .clipShape(shape)
        .overlay { shape.strokeBorder(Color(hex: 0x1C1C1E), lineWidth: 2.5) }
        .overlay(alignment: .top) {
            Capsule().fill(Color.black).frame(width: 18, height: 5).padding(.top, 5)
        }
        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
    }
}

/// Home, very small, in light or dark.
private struct MiniHome: View {
    let dark: Bool
    @Environment(\.palette) private var p

    var body: some View {
        let ground = dark ? Color.black : Color(hex: 0xF2F2F7)
        let card = dark ? Color(hex: 0x1C1C1E) : Color.white
        let ink = dark ? Color.white.opacity(0.9) : Color.black.opacity(0.85)
        let faint = dark ? Color.white.opacity(0.25) : Color.black.opacity(0.14)
        ZStack(alignment: .top) {
            ground
            VStack(alignment: .leading, spacing: 4) {
                // The title and the date under it.
                Capsule().fill(ink).frame(width: 26, height: 5)
                Capsule().fill(faint).frame(width: 34, height: 3)
                // Today's prayers, the next one in the accent.
                VStack(alignment: .leading, spacing: 3.5) {
                    Capsule().fill(p.accent).frame(width: 20, height: 3)
                    Capsule().fill(ink).frame(width: 30, height: 5)
                    ForEach(0..<4, id: \.self) { row in
                        HStack(spacing: 3) {
                            Circle().fill(row == 1 ? p.accent : faint).frame(width: 3.5, height: 3.5)
                            Capsule().fill(row == 1 ? p.accent : faint).frame(width: 14, height: 2.5)
                            Spacer(minLength: 0)
                            Capsule().fill(row == 1 ? p.accent : faint).frame(width: 9, height: 2.5)
                        }
                        .padding(.vertical, 1)
                        .padding(.horizontal, 2)
                        .background(row == 1 ? p.accent.opacity(0.15) : .clear, in: .rect(cornerRadius: 2))
                    }
                }
                .padding(5)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(card, in: .rect(cornerRadius: 6, style: .continuous))
                // The ayah of the day.
                VStack(alignment: .trailing, spacing: 3) {
                    Capsule().fill(ink.opacity(0.7)).frame(width: 30, height: 3)
                    Capsule().fill(faint).frame(maxWidth: .infinity).frame(height: 2.5)
                    Capsule().fill(faint).frame(width: 28, height: 2.5)
                }
                .padding(5)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .background(card, in: .rect(cornerRadius: 6, style: .continuous))
            }
            .padding(.horizontal, 6)
            .padding(.top, 15)
            // The tab bar, Home chosen.
            HStack(spacing: 7) {
                Circle().fill(p.accent).frame(width: 4.5, height: 4.5)
                ForEach(0..<3, id: \.self) { _ in Circle().fill(faint).frame(width: 4.5, height: 4.5) }
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(card.opacity(0.95), in: .capsule)
            .shadow(color: .black.opacity(dark ? 0 : 0.08), radius: 1.5, y: 0.5)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .padding(.bottom, 6)
        }
    }
}
