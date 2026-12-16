import SwiftUI
import UIKit

/// The system's own search bar (UISearchBar, as in Settings and Mail), for a list that has no
/// navigation bar to hang `searchable()` on: the app hides the system bar everywhere but the
/// developer screens. Cancel slides in while it is typed in and clears it.
struct SystemSearchBar: UIViewRepresentable {
    @Binding var text: String
    /// Whether it has the keyboard; set false to put the keyboard away, true to bring it up.
    @Binding var active: Bool
    let placeholder: String
    let urdu: Bool

    func makeUIView(context: Context) -> UISearchBar {
        let bar = UISearchBar()
        bar.searchBarStyle = .minimal
        bar.autocorrectionType = .no
        bar.autocapitalizationType = .none
        bar.returnKeyType = .search
        bar.delegate = context.coordinator
        bar.searchTextField.adjustsFontForContentSizeCategory = true
        return bar
    }

    func updateUIView(_ bar: UISearchBar, context: Context) {
        context.coordinator.parent = self
        if bar.text != text { bar.text = text }
        bar.placeholder = placeholder
        bar.semanticContentAttribute = urdu ? .forceRightToLeft : .forceLeftToRight
        bar.searchTextField.font = urdu
            ? UIFontMetrics(forTextStyle: .body).scaledFont(for: UIFont(name: "NotoNastaliqUrdu-Regular", size: 15) ?? .preferredFont(forTextStyle: .body))
            : .preferredFont(forTextStyle: .body)
        // Cancel in the app's language, not the phone's.
        UIBarButtonItem.appearance(whenContainedInInstancesOf: [UISearchBar.self]).title = tr("cancel")
        if !active && bar.searchTextField.isFirstResponder { bar.resignFirstResponder() }
        if active && !bar.searchTextField.isFirstResponder {
            Task { @MainActor in bar.becomeFirstResponder() }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    @MainActor final class Coordinator: NSObject, UISearchBarDelegate {
        var parent: SystemSearchBar

        init(parent: SystemSearchBar) { self.parent = parent }

        func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
            parent.text = searchText
        }

        func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
            searchBar.setShowsCancelButton(true, animated: true)
            parent.active = true
        }

        func searchBarTextDidEndEditing(_ searchBar: UISearchBar) {
            // With a search left in it, Cancel stays to clear it.
            if (searchBar.text ?? "").isEmpty { searchBar.setShowsCancelButton(false, animated: true) }
            parent.active = false
        }

        func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
            searchBar.text = ""
            parent.text = ""
            searchBar.resignFirstResponder()
            searchBar.setShowsCancelButton(false, animated: true)
        }

        func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
            searchBar.resignFirstResponder()
        }
    }
}
