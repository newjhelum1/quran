import SwiftUI

/// Rafeeq on the Apple Watch: the next prayer with its countdown, today's times and the Qibla,
/// a page each (turn the crown or swipe up), with complications for the watch face.
@main
struct RafeeqWatchApp: App {
    @State private var store = WatchStore.shared

    var body: some Scene {
        WindowGroup {
            WatchRoot()
                .environment(store)
                .task {
                    store.start()
                    #if DEBUG
                    // For trying it on the Simulator, which has no iPhone to send settings.
                    if ProcessInfo.processInfo.arguments.contains("-locate") { store.locate() }
                    #endif
                }
        }
    }
}

struct WatchRoot: View {
    @Environment(WatchStore.self) private var store
    @State private var page = WatchRoot.firstPage

    var body: some View {
        Group {
            if let config = store.config {
                TabView(selection: $page) {
                    NextPrayerPage(config: config).tag(0)
                    TodayPage(config: config).tag(1)
                    QiblaPage(config: config).tag(2)
                }
                .tabViewStyle(.verticalPage)
                .environment(\.layoutDirection, config.urdu ? .rightToLeft : .leftToRight)
            } else {
                WaitingPage()
            }
        }
    }
}

extension WatchRoot {
    /// The next prayer; for trying the pages on the Simulator, "-page 1" opens another.
    static var firstPage: Int {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-page"), i + 1 < args.count, let page = Int(args[i + 1]) { return page }
        #endif
        return 0
    }
}

/// Nothing to work from yet: the iPhone hasn't sent its place and the watch has none.
private struct WaitingPage: View {
    @Environment(WatchStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                Image(systemName: "location.circle.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(WatchColor.gold)
                Text(tr("watchNeedsLocation"))
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                Button(tr("watchUseLocation")) { store.locate() }
                    .tint(WatchColor.gold)
                    .disabled(store.locating)
                if store.locating { ProgressView() }
            }
            .padding(.horizontal, 4)
        }
    }
}
