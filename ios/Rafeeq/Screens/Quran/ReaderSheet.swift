import SwiftUI

/// What the reader's menu and title open, each as an iOS sheet: the section's own list (a
/// surah's or a juz's, from the title), surahs, juz, the ayahs, the view settings, the
/// translations and the reciters.
enum ReaderSheet: String, Identifiable {
    case section, surah, juz, ayah, settings, translation, reciter

    var id: String { rawValue }
}

/// A reader sheet's frame: its own navigation (so settings can go on to the translations or
/// reciters), Done, and the app's look.
struct ReaderSheetFrame<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            content()
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(tr("done")) { dismiss() }
                    }
                }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .followsAppSettings()
    }
}
