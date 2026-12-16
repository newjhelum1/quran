import SwiftUI

/// A Home section's title, as Settings titles its groups, with Edit on the trailing side
/// where the section can be customised.
struct HomeSectionHeader: View {
    let title: String
    var edit: (() -> Void)?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            SettingsSectionHeader(title: title)
            Spacer(minLength: 8)
            if let edit {
                Button(tr("homeEdit"), action: edit)
                    .settingsFont(.footnote)
                    .textCase(nil)
                    .buttonStyle(.borderless)
            }
        }
    }
}
