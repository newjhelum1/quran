import RafeeqCore
import SwiftUI

/// Where prayer times are worked out for: the phone's own position, ticked once it is in use,
/// or a country and city chosen in the location sheet.
struct OnboardingLocationRows: View {
    let locating: Bool
    let automatic: () -> Void
    let manual: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        let location = RafeeqCore.Settings.shared.location
        let isManual = location?.source == "manual"
        Section {
            Button(action: automatic) {
                LabeledContent {
                    if locating {
                        ProgressView()
                    } else if location != nil && !isManual {
                        Image(systemName: "checkmark").bold().foregroundStyle(p.accent)
                    }
                } label: {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("allowLocation")).settingsFont(.body).foregroundStyle(Color.primary)
                            if let location, !isManual, let city = location.city {
                                Text(city).settingsFont(.subheadline).foregroundStyle(Color.secondary)
                            }
                        }
                    } icon: {
                        Image(systemName: "location.fill").foregroundStyle(p.accent)
                    }
                }
            }
        } footer: {
            Text(tr("allowLocationDescription")).settingsFont(.footnote)
        }
        Section {
            Button(action: manual) {
                LabeledContent {
                    if isManual {
                        Image(systemName: "checkmark").bold().foregroundStyle(p.accent)
                    } else {
                        Image(systemName: "chevron.forward")
                            .font(.footnote.bold())
                            .foregroundStyle(Color(uiColor: .tertiaryLabel))
                    }
                } label: {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("manualLocation")).settingsFont(.body).foregroundStyle(Color.primary)
                            if isManual, let location {
                                Text([location.city, location.country].compactMap { $0 }.joined(separator: ", "))
                                    .settingsFont(.subheadline)
                                    .foregroundStyle(Color.secondary)
                            }
                        }
                    } icon: {
                        Image(systemName: "map.fill").foregroundStyle(p.accent)
                    }
                }
            }
        } footer: {
            Text(tr("manualLocationDescription")).settingsFont(.footnote)
        }
    }
}
