import RafeeqCore
import SwiftUI

/// Where the Qibla is worked out from, as a grouped row: a tap opens the location sheet.
struct QiblaLocationRow: View {
    let location: UserLocation?
    @Environment(\.palette) private var p

    var body: some View {
        Button { LocationSheet.shared.show() } label: {
            HStack(spacing: 14) {
                Image(systemName: "location")
                    .font(.title3)
                    .foregroundStyle(p.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(tr("location")).settingsFont(.body).foregroundStyle(Color.primary)
                    Text(place).settingsFont(.subheadline).foregroundStyle(Color.secondary).lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .font(.footnote.bold())
                    .foregroundStyle(Color(.tertiaryLabel))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: Self.corner, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// A grouped list's row corner: rounder from iOS 26.
    private static var corner: CGFloat {
        if #available(iOS 26, *) { 26 } else { 10 }
    }

    private var place: String {
        guard let location else { return tr("locationNotSet") }
        let place = [location.city, location.country]
            .compactMap { $0?.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: ", ")
        return place.isEmpty ? String(format: "%.2f, %.2f", location.latitude, location.longitude) : place
    }
}
