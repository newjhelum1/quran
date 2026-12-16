import SwiftUI

/// The bottom bar's style as an iOS sheet: both bars, one above the other, previewed, to pick from.
struct NativeTabBarSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var end: CGFloat = 0

    var body: some View {
        let layout = HomeLayout.shared
        NavigationStack {
            List {
                Section {
                    TabBarOptionTile(iconsOnly: false, title: tr("tabBarLabels"), selected: !layout.tabIconsOnly) {
                        layout.setTabIconsOnly(false)
                    }
                    TabBarOptionTile(iconsOnly: true, title: tr("tabBarIconsOnly"), selected: layout.tabIconsOnly) {
                        layout.setTabIconsOnly(true)
                    }
                    .marksSheetEnd($end)
                }
            }
            .contentMargins(.horizontal, 12, for: .scrollContent)
            // Set on the list itself too: the sheet holds every row, so nothing scrolls or bounces.
            .scrollDisabled(true)
            .scrollBounceBehavior(.basedOnSize)
            .navigationTitle(tr("tabBarStyle"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(tr("done")) { dismiss() }
                }
            }
        }
        .fitsSheetToContent(end: end)
        .presentationDragIndicator(.visible)
        .followsAppSettings()
    }
}
