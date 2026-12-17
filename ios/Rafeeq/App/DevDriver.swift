#if DEBUG && targetEnvironment(macCatalyst)
import RafeeqCore
import SwiftUI
import UIKit

/**
 * Debug builds on the Mac only: lets a script on the Mac drive the app and see it, without
 * screen-recording rights. Write commands, one per line, to /tmp/rafeeq-dev/cmd; the app runs
 * them and writes "ack". Commands:
 *   size W H       the window's size, in points
 *   tab home|quran|qibla|settings
 *   push <route>   prayerTimes, hijri, asma, nabi, namaz, wudu, reader <surah>, sixteen, picture,
 *                  version, insights, notifications, quranSettings, feedback
 *   pop | root
 *   theme light|dark|system
 *   lang en|ur
 *   onboard on|off
 *   lahore         a manual location, for the prayer times
 *   wait <ms>
 *   snap <name>    the window, as /tmp/rafeeq-dev/<name>.png
 */
@MainActor
enum DevDriver {
    private static let dir = URL(fileURLWithPath: "/private/tmp/rafeeq-dev")

    static func start() {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        Task { @MainActor in
            let file = dir.appendingPathComponent("cmd")
            while true {
                try? await Task.sleep(for: .milliseconds(250))
                guard let text = try? String(contentsOf: file, encoding: .utf8) else { continue }
                try? FileManager.default.removeItem(at: file)
                var log: [String] = []
                for line in text.split(separator: "\n") {
                    log.append(await run(line.split(separator: " ").map(String.init)))
                }
                try? log.joined(separator: "\n").write(to: dir.appendingPathComponent("ack"), atomically: true, encoding: .utf8)
            }
        }
    }

    private static var window: UIWindow? {
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows).first { $0.isKeyWindow } ??
        UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows).first
    }

    private static func run(_ args: [String]) async -> String {
        guard let command = args.first else { return "" }
        let nav = Navigator.shared
        let settings = RafeeqCore.Settings.shared
        switch command {
        case "size":
            guard args.count == 3, let w = Double(args[1]), let h = Double(args[2]), let scene = window?.windowScene else { return "size?" }
            scene.requestGeometryUpdate(.Mac(systemFrame: CGRect(x: 60, y: 60, width: w, height: h)))
            try? await Task.sleep(for: .milliseconds(600))
        case "tab":
            let tabs: [String: Navigator.Tab] = ["home": .home, "quran": .quran, "qibla": .qibla, "settings": .settings]
            guard args.count == 2, let tab = tabs[args[1]] else { return "tab?" }
            nav.path.removeAll()
            nav.tab = tab
        case "push":
            guard args.count >= 2, let route = route(args) else { return "push?" }
            nav.push(route)
        case "front":
            // The window active (coloured buttons, the sidebar's accent), as a user sees it.
            if let app = (NSClassFromString("NSApplication") as? NSObject.Type)?.value(forKey: "sharedApplication") as? NSObject {
                _ = app.perform(NSSelectorFromString("activateIgnoringOtherApps:"), with: true)
            }
            try? await Task.sleep(for: .milliseconds(500))
        case "page":
            // As the sidebar opens it: its own row picked, nothing under it.
            guard args.count >= 2, let route = route(args) else { return "page?" }
            nav.path.removeAll()
            nav.open(route)
        case "pop": nav.pop()
        case "dismiss":
            window?.rootViewController?.dismiss(animated: false)
            try? await Task.sleep(for: .milliseconds(400))
        case "root": nav.path.removeAll()
        case "search": nav.searchRequests += 1
        case "dumpsearch":
            guard let bar = window.flatMap({ find(UISearchBar.self, in: $0) }) else { return "no bar" }
            return dump(bar, 0)
        case "turn":
            guard args.count == 2, let page = Int(args[1]) else { return "turn?" }
            SixteenLineJump.shared.turn = page
        case "play":
            // A surah, paused at once: the mini player shows, nothing is heard for long.
            await QuranAudio.shared.playSurah(Int(args.count == 2 ? args[1] : "1") ?? 1, startAyah: 1)
            try? await Task.sleep(for: .milliseconds(800))
            if QuranAudio.shared.state.isPlaying { QuranAudio.shared.togglePlayPause() }
        case "theme":
            guard args.count == 2, let mode = ThemeMode(rawValue: args[1]) else { return "theme?" }
            settings.setThemeMode(mode)
        case "lang":
            guard args.count == 2, let language = AppLanguage(rawValue: args[1]) else { return "lang?" }
            settings.setLanguage(language)
            AppDirection.apply(language)
        case "onboard":
            nav.onboarded = args.count == 2 && args[1] == "on"
            if nav.onboarded { settings.setFlag(onboardingDone) }
        case "lahore":
            settings.setLocation(UserLocation(latitude: 31.5204, longitude: 74.3587, city: "Lahore", country: "Pakistan", countryCode: "PK", source: "manual"))
        case "wait":
            try? await Task.sleep(for: .milliseconds(Int(args.count == 2 ? args[1] : "500") ?? 500))
        case "snap":
            // "snap <name> 2" for a Retina picture, as the store's screenshots need.
            guard args.count >= 2, let window else { return "snap?" }
            try? await Task.sleep(for: .milliseconds(150))
            let format = UIGraphicsImageRendererFormat()
            format.scale = args.count > 2 ? Double(args[2]) ?? 1 : 1
            let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
                window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
                // Sheets and alerts over it, each where it sits in the window.
                var shown = window.rootViewController?.presentedViewController
                while let vc = shown, let view = vc.view {
                    let frame = view.convert(view.bounds, to: view.window?.coordinateSpace ?? window.coordinateSpace)
                    let inWindow = (view.window ?? window).convert(frame, to: window)
                    UIColor.black.withAlphaComponent(0.25).setFill()
                    UIRectFillUsingBlendMode(window.bounds, .normal)
                    view.drawHierarchy(in: inWindow, afterScreenUpdates: true)
                    shown = vc.presentedViewController
                }
            }
            try? image.pngData()?.write(to: dir.appendingPathComponent("\(args[1]).png"))
            let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
            let sheets = sequence(first: window.rootViewController, next: { $0?.presentedViewController }).compactMap { $0 }.dropFirst()
            return "snap \(Int(window.bounds.width))x\(Int(window.bounds.height)) windows \(windows.count) sheets \(sheets.map { "\(type(of: $0)) \($0.view.frame)" })"
        case "snapw":
            // The whole Mac window, its title bar and toolbar too, through AppKit.
            guard args.count == 2 else { return "snapw?" }
            try? await Task.sleep(for: .milliseconds(150))
            return macWindowShot(args[1])
        default:
            return "? \(command)"
        }
        return "ok \(command)"
    }

    private static func macWindowShot(_ name: String) -> String {
        guard let app = (NSClassFromString("NSApplication") as? NSObject.Type)?.value(forKey: "sharedApplication") as? NSObject,
              let windows = app.value(forKey: "windows") as? [NSObject],
              let window = windows.first(where: { ($0.value(forKey: "isVisible") as? Bool) == true }),
              let content = window.value(forKey: "contentView") as? NSObject,
              let frame = content.value(forKey: "superview") as? NSObject,
              let bounds = (frame.value(forKey: "bounds") as? NSValue)?.cgRectValue else { return "snapw: no window" }
        typealias RepFor = @convention(c) (AnyObject, Selector, CGRect) -> AnyObject?
        typealias Cache = @convention(c) (AnyObject, Selector, CGRect, AnyObject) -> Void
        typealias Png = @convention(c) (AnyObject, Selector, UInt, NSDictionary) -> NSData?
        let repSel = NSSelectorFromString("bitmapImageRepForCachingDisplayInRect:")
        let cacheSel = NSSelectorFromString("cacheDisplayInRect:toBitmapImageRep:")
        let pngSel = NSSelectorFromString("representationUsingType:properties:")
        let repFor = unsafeBitCast(frame.method(for: repSel), to: RepFor.self)
        guard let rep = repFor(frame, repSel, bounds) as? NSObject else { return "snapw: no bitmap" }
        unsafeBitCast(frame.method(for: cacheSel), to: Cache.self)(frame, cacheSel, bounds, rep)
        // NSBitmapImageRep.FileType.png
        guard let data = unsafeBitCast(rep.method(for: pngSel), to: Png.self)(rep, pngSel, 4, [:]) else { return "snapw: no png" }
        try? (data as Data).write(to: dir.appendingPathComponent("\(name).png"))
        return "snapw \(Int(bounds.width))x\(Int(bounds.height))"
    }

    private static func route(_ args: [String]) -> Route? {
        let number = args.count > 2 ? Int(args[2]) : nil
        switch args[1] {
        case "prayerTimes": return .prayerTimes
        case "hijri": return .hijriCalendar
        case "asma": return .asmaList(nabi: false)
        case "nabi": return .asmaList(nabi: true)
        case "namaz": return .namaz(tab: number ?? 0)
        case "wudu": return .wudu
        case "reader": return .quranReader(surah: number ?? 1, ayah: nil, juz: nil)
        case "sixteen": return .sixteenLine
        case "picture": return .ayahPicture(surah: nil, ayah: nil, asma: nil, nabi: false)
        case "version": return .version
        case "insights": return .insights
        case "notifications": return .notificationSettings
        case "quranSettings": return .quranSettings
        case "feedback": return .feedback
        default: return nil
        }
    }

    private static func find<T: UIView>(_ type: T.Type, in view: UIView) -> T? {
        if let view = view as? T { return view }
        for sub in view.subviews { if let found = find(type, in: sub) { return found } }
        return nil
    }

    private static func dump(_ view: UIView, _ depth: Int) -> String {
        let l = view.layer
        var line = String(repeating: "  ", count: depth) + "\(type(of: view)) \(view.frame) bg \(view.backgroundColor.map { "\($0)" } ?? "nil") shadow \(l.shadowOpacity) r \(l.shadowRadius) border \(l.borderWidth) hidden \(view.isHidden) alpha \(view.alpha)"
        if let image = view as? UIImageView { line += " image \(image.image.map { "\($0.size)" } ?? "nil")" }
        return ([line] + view.subviews.map { dump($0, depth + 1) }).joined(separator: "\n")
    }
}
#endif
