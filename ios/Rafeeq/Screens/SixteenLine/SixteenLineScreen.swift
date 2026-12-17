import RafeeqCore
import SwiftUI
import UIKit

/// The page the 16 line reader was last on, as the Android app's sixteen_line_quran_last_page.
let sixteenLineLastPage = "sixteen_line_quran_last_page"
private let autoScrollKey = "isQuranAutoScrollEnabled"

/// A jump picked in the index, taken up by the reader.
@MainActor @Observable
final class SixteenLineJump {
    static let shared = SixteenLineJump()
    var to: SixteenLinePosition?
    /// A page to turn to with the page's own motion: the buttons and arrow keys.
    var turn: Int?
}

/// The IndoPak 16 line mushaf, read page by page under the system bar (the surah, juz and
/// page in its middle open the index). Pages turn like paper, the next one coming from the
/// left as in a printed mushaf; two fingers zoom up to three times.
struct SixteenLineScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @State private var quran: SixteenLineQuran?
    @State private var text: QuranText?
    @State private var failed = false
    @State private var page = max(1, RafeeqCore.Settings.shared.int(sixteenLineLastPage) ?? 1)
    /// A wide window (iPad on its side, the Mac) shows two pages open side by side, as a book.
    @State private var spread = false
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let urdu = language.rtl
        VStack(spacing: 0) {
            Group {
                if let quran, let text {
                    MushafPager(quran: quran, englishNames: text.surahs.map(\.englishName), page: $page, spread: spread)
                        // Made afresh as the window turns wide or narrow: the spine moves.
                        .id(spread)
                } else if failed {
                    ContentUnavailableView(tr("legalRetry"), systemImage: "exclamationmark.triangle")
                } else {
                    ProgressView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()
            .overlay { if let quran, text != nil { turnButtons(quran) } }
            .onGeometryChange(for: Bool.self) { geo in
                // Two pages when each still gets most of a page's own width.
                geo.size.width >= 900 && geo.size.width > geo.size.height * 1.2
            } action: { spread = $0 }
            // The player sits under the page while something is recited.
            MiniPlayerSlot(place: .elsewhere, floating: true)
        }
        .background(p.background)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // The surah, juz and page in the middle; a tap opens the index.
            ToolbarItem(placement: .principal) {
                Button {
                    if quran != nil { nav.push(.sixteenLineIndex(page: page)) }
                } label: {
                    VStack(spacing: 0) {
                        if let quran, let text {
                            let surah = quran.surahForPage(page)
                            Text(urdu ? SurahNames.urdu[surah] : text.surah(surah).englishName)
                                .settingsFont(.headline)
                                .foregroundStyle(Color.primary)
                            Text("\(tr("juz")) \(localNumber(quran.juzForPage(page))) · \(tr("sixteenLinePageNumber", localNumber(page)))")
                                .settingsFont(.caption)
                                .foregroundStyle(Color.secondary)
                                .contentTransition(.numericText())
                                .animation(.smooth, value: page)
                        } else {
                            Text(tr("sixteenLineQuran")).settingsFont(.headline)
                        }
                    }
                    .lineLimit(1)
                }
                .buttonStyle(.plain)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button(tr("sixteenLineGoTo"), systemImage: "list.bullet") {
                    if quran != nil { nav.push(.sixteenLineIndex(page: page)) }
                }
            }
        }
        .macTitle(macTitle(urdu))
        .onChange(of: page) { RafeeqCore.Settings.shared.setInt(sixteenLineLastPage, page) }
        .task {
            do {
                text = try await AppData.shared.quran()
                quran = try await AppData.shared.sixteenLineQuran()
                page = min(max(page, 1), quran?.pageCount ?? 1)
            } catch {
                failed = true
            }
        }
    }
}

extension SixteenLineScreen {
    /**
     * Turning without a swipe, as on the Mac or an iPad with a keyboard: an arrow at each side
     * and the arrow keys. A mushaf is read right to left, so the next page is to the left.
     */
    fileprivate func turnButtons(_ quran: SixteenLineQuran) -> some View {
        let step = spread ? 2 : 1
        let right = spread && page % 2 == 0 ? page - 1 : page
        let next = right + step <= quran.pageCount ? right + step : nil
        let previous = right - step >= 1 ? right - step : nil
        return HStack {
            turnButton("chevron.left", tr("sixteenLineNextPage"), next, key: .leftArrow)
            Spacer()
            turnButton("chevron.right", tr("sixteenLinePreviousPage"), previous, key: .rightArrow)
        }
        .padding(.horizontal, 10)
        // The arrows themselves only where a pointer is: swipes turn the page on a touch screen.
        .opacity(sizeClass == .regular ? 1 : 0)
        .allowsHitTesting(sizeClass == .regular)
        .environment(\.layoutDirection, .leftToRight)
    }

    private func turnButton(_ icon: String, _ label: String, _ target: Int?, key: KeyEquivalent) -> some View {
        Button {
            if let target { SixteenLineJump.shared.turn = target }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(p.accent)
                .frame(width: 40, height: 64)
                .background(p.card.opacity(0.92), in: Capsule())
                .overlay(Capsule().strokeBorder(p.accent.opacity(0.25), lineWidth: 1))
                .shadow(color: .black.opacity(0.08), radius: 4, y: 1)
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .keyboardShortcut(key, modifiers: [])
        .disabled(target == nil)
        .opacity(target == nil ? 0.3 : 1)
        .accessibilityLabel(label)
        .help(label)
    }

    /// The Mac's toolbar shows the surah and page as the window's title.
    fileprivate func macTitle(_ urdu: Bool) -> String {
        guard let quran, let text else { return tr("sixteenLineQuran") }
        let surah = quran.surahForPage(page)
        return "\(urdu ? SurahNames.urdu[surah] : text.surah(surah).englishName) · \(tr("sixteenLinePageNumber", localNumber(page)))"
    }
}

/// The pages, turned with the system's page curl around a spine on the right.
private struct MushafPager: UIViewControllerRepresentable {
    let quran: SixteenLineQuran
    let englishNames: [String]
    @Binding var page: Int
    /// Two pages, the spine in the middle: the earlier page on the right, as in a printed mushaf.
    let spread: Bool
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var audio = QuranAudio.shared
    @State private var jump = SixteenLineJump.shared

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIPageViewController {
        let spine: UIPageViewController.SpineLocation = spread ? .mid : .max
        let pager = UIPageViewController(
            transitionStyle: still ? .scroll : .pageCurl,
            navigationOrientation: .horizontal,
            options: still ? nil : [.spineLocation: NSNumber(value: spine.rawValue)]
        )
        pager.isDoubleSided = spread && !still
        pager.dataSource = context.coordinator
        pager.delegate = context.coordinator
        pager.view.backgroundColor = UIColor(p.background)
        // The curl's own taps would turn the page where an ayah was meant.
        for gesture in pager.gestureRecognizers where gesture is UITapGestureRecognizer {
            pager.view.removeGestureRecognizer(gesture)
        }
        context.coordinator.pager = pager
        pager.setViewControllers(context.coordinator.controllers(page), direction: .forward, animated: false)
        return pager
    }

    func updateUIViewController(_ pager: UIPageViewController, context: Context) {
        let coordinator = context.coordinator
        coordinator.parent = self
        let playing = playingKey
        // A jump from the index.
        if let to = jump.to {
            jump.to = nil
            coordinator.highlight = to.line.map { (to.page, $0) }
            coordinator.show(to.page, animated: false)
        }
        // A turn from the arrows, with the page's own motion.
        if let turn = jump.turn {
            jump.turn = nil
            // After this update: the page it sets would be lost inside one.
            DispatchQueue.main.async { coordinator.show(turn, animated: true) }
        }
        // Turn to follow the recitation.
        if playing != coordinator.followed {
            coordinator.followed = playing
            if let playing, audio.state.isPlaying, let target = quran.ayahPages[playing], target != coordinator.current,
               RafeeqCore.Settings.shared.bool(autoScrollKey, default: true) {
                coordinator.show(target, animated: true)
            }
        }
        coordinator.refresh()
    }

    /// The ayah being recited, as surah * 1000 + ayah.
    var playingKey: Int? {
        let state = audio.state
        guard state.isVisible, let ayah = state.currentAyah else { return nil }
        return ayah.surahNumber * 1000 + ayah.numberInSurah
    }

    @MainActor
    final class Coordinator: NSObject, UIPageViewControllerDataSource, UIPageViewControllerDelegate {
        var parent: MushafPager
        weak var pager: UIPageViewController?
        var current: Int
        var followed: Int?
        var highlight: (page: Int, line: Int)?
        private var zoomed = false

        init(_ parent: MushafPager) {
            self.parent = parent
            current = parent.spread && parent.page % 2 == 0 ? parent.page - 1 : parent.page
            followed = parent.playingKey
        }

        func controller(_ page: Int) -> PageController {
            let controller = PageController(page: page)
            controller.view.backgroundColor = UIColor(parent.p.background)
            controller.host.rootView = content(page)
            return controller
        }

        /// Two pages turn as one sheet of a book, with the curl: one controller each.
        private var curlSpread: Bool { parent.spread && !parent.still }
        /// Two pages slide as one, without the curl (Reduce Motion): one controller holds both.
        private var pairs: Bool { parent.spread && parent.still }
        /// How many pages one turn moves.
        private var step: Int { pairs ? 2 : 1 }

        /// The right page of the spread a page is in: the odd one.
        private func right(_ page: Int) -> Int { page % 2 == 1 ? page : page - 1 }

        /// The left page facing [right]; 0 (empty) after a last odd page.
        private func left(_ right: Int) -> Int { right + 1 > parent.quran.pageCount ? 0 : right + 1 }

        /// What the pager shows for [page]: the page, or its spread ([left, right] with the curl).
        func controllers(_ page: Int) -> [UIViewController] {
            if curlSpread { return [controller(left(right(page))), controller(right(page))] }
            return [controller(pairs ? right(page) : page)]
        }

        private func content(_ page: Int) -> AnyView {
            guard pairs else { return single(page) }
            // Left then right, whatever the language's direction.
            return AnyView(
                HStack(spacing: 0) {
                    single(left(page))
                    single(page)
                }
                .environment(\.layoutDirection, .leftToRight)
            )
        }

        private func single(_ page: Int) -> AnyView {
            guard page > 0 else { return AnyView(Color.clear) }
            let line = highlight.flatMap { $0.page == page ? $0.line : nil }
            // In a spread each page leans on the spine (the right page on its left edge); alone
            // it sits in the middle. In Urdu "leading" is the right.
            let towardLeft = (page % 2 == 1) != parent.language.rtl
            let alignment: Alignment = parent.spread ? (towardLeft ? .leading : .trailing) : .center
            return AnyView(
                PageFit(alignment: alignment) {
                    ZoomablePage(onZoom: { [weak self] in self?.setZoomed($0) }) {
                        SixteenLinePage(
                            quran: self.parent.quran,
                            page: page,
                            englishNames: self.parent.englishNames,
                            highlightLine: line,
                            playing: self.parent.playingKey
                        ) { [weak self] key in self?.tap(key) }
                    }
                }
                .id(page)
                .environment(\.palette, parent.p)
                .environment(\.appLanguage, parent.language)
                .environment(\.layoutDirection, parent.language.rtl ? .rightToLeft : .leftToRight)
            )
        }

        /// Redraws the pages on show, for what is recited or pointed out now.
        func refresh() {
            for case let controller as PageController in pager?.viewControllers ?? [] {
                controller.host.rootView = content(controller.page)
            }
        }

        func show(_ page: Int, animated: Bool) {
            // In a spread the open pages are known by the right one.
            let page = parent.spread ? right(page) : page
            guard let pager, page != current || !animated else { return }
            // The pager runs backwards: the next page is "before", coming from the left.
            let forward = page < current
            current = page
            parent.page = page
            pager.setViewControllers(controllers(page), direction: forward ? .forward : .reverse, animated: animated && !parent.still)
        }

        private func tap(_ key: Int) {
            let audio = QuranAudio.shared
            if key == parent.playingKey, !audio.state.isComplete {
                audio.togglePlayPause()
            } else {
                Task { await audio.playSurah(key / 1000, startAyah: key % 1000) }
            }
        }

        /// While zoomed, one finger moves around the page instead of turning it.
        private func setZoomed(_ value: Bool) {
            guard value != zoomed else { return }
            zoomed = value
            pager?.dataSource = value ? nil : self
        }

        func pageViewController(_ pager: UIPageViewController, viewControllerBefore controller: UIViewController) -> UIViewController? {
            guard let page = (controller as? PageController)?.page, page > 0, page + step <= parent.quran.pageCount else { return nil }
            return self.controller(page + step)
        }

        func pageViewController(_ pager: UIPageViewController, viewControllerAfter controller: UIViewController) -> UIViewController? {
            guard let page = (controller as? PageController)?.page else { return nil }
            // After an empty last page comes the odd page it faces.
            if page == 0 { return self.controller(parent.quran.pageCount) }
            guard page - step >= 1 else { return nil }
            return self.controller(page - step)
        }

        func pageViewController(_ pager: UIPageViewController, didFinishAnimating finished: Bool, previousViewControllers: [UIViewController], transitionCompleted completed: Bool) {
            // The page open: in a spread the right one, the earlier of the two.
            let open = (pager.viewControllers ?? []).compactMap { ($0 as? PageController)?.page }.filter { $0 > 0 }
            guard completed, let page = open.min() else { return }
            current = page
            if highlight?.page != page { highlight = nil }
            parent.page = page
        }

        func pageViewController(_ pager: UIPageViewController, spineLocationFor orientation: UIInterfaceOrientation) -> UIPageViewController.SpineLocation {
            pager.isDoubleSided = curlSpread
            return parent.still ? .none : parent.spread ? .mid : .max
        }
    }
}

/// One page in the pager.
private final class PageController: UIViewController {
    let page: Int
    let host = UIHostingController(rootView: AnyView(EmptyView()))

    init(page: Int) {
        self.page = page
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func viewDidLoad() {
        super.viewDidLoad()
        host.view.backgroundColor = .clear
        host.sizingOptions = []
        host.safeAreaRegions = []
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
}

/// A page at most as wide as a printed one for its height, so a wide window doesn't stretch its
/// lines apart; on a phone it fills the width as before.
private struct PageFit<Content: View>: View {
    let alignment: Alignment
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { geo in
            content()
                .frame(width: min(geo.size.width, geo.size.height * 0.72), height: geo.size.height)
                .frame(width: geo.size.width, height: geo.size.height, alignment: alignment)
        }
    }
}

/// Two fingers zoom the page up to three times, keeping the pinched spot under them;
/// while zoomed one finger moves around it. Letting go near full size settles back.
private struct ZoomablePage<Content: View>: View {
    let onZoom: (Bool) -> Void
    @ViewBuilder let content: () -> Content
    @State private var scale: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var startScale: CGFloat = 1
    @State private var startOffset: CGSize = .zero
    @State private var pinching = false
    @State private var dragStart: CGSize?

    var body: some View {
        GeometryReader { geo in
            content()
                .scaleEffect(scale, anchor: .topLeading)
                .offset(offset)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                .clipped()
                .contentShape(Rectangle())
                .gesture(
                    MagnifyGesture()
                        .onChanged { value in
                            if !pinching {
                                pinching = true
                                startScale = scale
                                startOffset = offset
                            }
                            let s = min(max(startScale * value.magnification, 1), 3)
                            // Keep the spot first pinched under the fingers.
                            let focal = CGPoint(x: value.startAnchor.x * geo.size.width, y: value.startAnchor.y * geo.size.height)
                            let spot = CGPoint(x: (focal.x - startOffset.width) / startScale, y: (focal.y - startOffset.height) / startScale)
                            scale = s
                            offset = clamp(CGSize(width: focal.x - spot.x * s, height: focal.y - spot.y * s), s, geo.size)
                            onZoom(s > 1)
                        }
                        .onEnded { _ in
                            pinching = false
                            if scale < 1.05 {
                                withAnimation(Motion.easeOut(0.2)) { scale = 1; offset = .zero }
                                onZoom(false)
                            }
                        }
                )
                .simultaneousGesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { value in
                            guard scale > 1, !pinching else { return }
                            let start = dragStart ?? offset
                            dragStart = start
                            offset = clamp(CGSize(width: start.width + value.translation.width, height: start.height + value.translation.height), scale, geo.size)
                        }
                        .onEnded { _ in dragStart = nil },
                    including: scale > 1 ? .all : .subviews
                )
        }
        .onDisappear { onZoom(false) }
    }

    private func clamp(_ o: CGSize, _ s: CGFloat, _ size: CGSize) -> CGSize {
        CGSize(width: min(max(o.width, size.width * (1 - s)), 0), height: min(max(o.height, size.height * (1 - s)), 0))
    }
}
