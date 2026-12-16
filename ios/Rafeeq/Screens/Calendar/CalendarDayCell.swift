import SwiftUI

/// A day: the Hijri date over the Gregorian one, as iOS's calendars draw them: today in the
/// app's colour, the chosen day white on it.
struct CalendarDayCell: View {
    let day: Int
    let gregorian: Int
    let today: Bool
    let selected: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Text(localNumber(day))
                    .settingsFont(.body)
                    .fontWeight(today || selected ? .bold : .regular)
                    .foregroundStyle(selected ? Color.white : today ? p.accent : Color.primary)
                Text(String(gregorian))
                    .font(.caption2)
                    .foregroundStyle(selected ? Color.white.opacity(0.85) : Color.secondary)
            }
            .monospacedDigit()
            .frame(width: 44, height: 46)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.accent)
                } else if today {
                    RoundedRectangle(cornerRadius: 14, style: .continuous).fill(p.accent.opacity(0.12))
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .animation(.smooth(duration: 0.2), value: selected)
        .haptic(.selection, trigger: selected) { _, now in now }
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
