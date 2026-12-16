import SwiftUI

/// A segmented choice's pages: only the chosen one shows, and only a tap on its segment changes
/// it (no sideways swipe). The others stay laid out behind it, hidden, so each page keeps its
/// own place in its list; the change is a quick crossfade.
struct SegmentPager<Page: Hashable & CaseIterable & Identifiable, Content: View>: View where Page.AllCases: RandomAccessCollection {
    @Binding var selection: Page
    @ViewBuilder let content: (Page) -> Content
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ForEach(Array(Page.allCases)) { page in
                let shown = page == selection
                content(page)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .opacity(shown ? 1 : 0)
                    .allowsHitTesting(shown)
                    .accessibilityHidden(!shown)
            }
        }
        .frame(maxHeight: .infinity)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: selection)
        .haptic(.selection, trigger: selection)
    }
}
