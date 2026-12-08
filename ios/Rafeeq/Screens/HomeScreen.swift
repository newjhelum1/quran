import RafeeqCore
import SwiftUI

/// The Rafeeq tab, as the Android app's HomeScreen.
struct HomeScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(Features.self) private var features
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language

    @State private var now = LocalDateTime.now()
    @State private var folded: CGFloat = 0
    @State private var cache = HomeCache()
    /// Set, Home is drawn as a still picture of itself (the countdown tip's choices): big
    /// countdown or slim bar as given, without the tip or the search button.
    var previewBigCountdown: Bool? = nil

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let date = now.date
        let location = settings.location
        let day = cache.day(location, date, settings)
        let hijri = settings.hijriCorrection.hijri(date)
        let layout = HomeLayout.shared
        let upcoming = Countdown.at(now, cache.occasions(location, date, settings, features.homeCountdown))
        // The big banner, unless the person chose the slim bar under the title instead.
        let big = previewBigCountdown ?? layout.bigCountdown
        let countdown = big ? upcoming : nil
        let sky = CountdownColors.of(dark: p.dark)
        // While the sky shows, the app bar takes its colour (night or dawn), easing back as the banner folds away.
        let night = countdown == nil ? 0 : 1 - folded / countdownHeight

        VStack(spacing: 0) {
            AppBar(title: tr("appTitle"), divider: countdown == nil, countdown: !big, background: p.background.mix(sky.top, night), content: p.title.mix(sky.ink, night)) {
                LocationPill(
                    label: location?.city ?? location?.country ?? tr("locationNotSet"),
                    ink: p.title.mix(sky.ink, night),
                    fill: p.card.opacity(0.7).mix(p.dark ? .white.opacity(0.12) : sky.ink.opacity(0.08), night)
                ) { nav.push(.location) }
                Spacer().frame(width: 12)
            }
            .animation(Motion.easeOut(Motion.fast), value: countdown == nil)
            ScrollView {
                VStack(spacing: 0) {
                    if let countdown {
                        CountdownBanner(state: countdown, second: now.second)
                            // A tap opens the countdown's sheet: big or slim, and Customize Home.
                            .pressable { if previewBigCountdown == nil { CountdownSheet.shared.show() } }
                            .opacity(1 - Double(folded / countdownHeight) * 0.8)
                            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .scrollView).minY } action: { y in
                                folded = min(max(-y, 0), countdownHeight)
                            }
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    content(day: day, hijri: hijri)
                        .padding(.horizontal, 12)
                        .padding(.top, 12)
                        .padding(.bottom, tabBottomPadding)
                        .frame(maxWidth: 760)
                }
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
            .overlay(alignment: .top) {
                // As the banner folds under the app bar it turns into the slim bar the other screens show.
                if let countdown {
                    let shown = min(max((folded - (countdownHeight - countdownStripHeight - 24)) / 24, 0), 1)
                    CountdownStripBar(state: countdown)
                        .opacity(shown)
                        .allowsHitTesting(false)
                }
            }
        }
        .background(p.background)
        // Once: the big countdown can shrink to the slim bar (Settings › Customize Home).
        .countdownTip(showing: previewBigCountdown == nil && countdown != nil && nav.tab == .home && nav.path.isEmpty)
        .overlay(alignment: .bottomTrailing) {
            if previewBigCountdown == nil {
                SearchFab().padding(.horizontal, 16).padding(.bottom, 16)
            }
        }
        .task {
            // The clock ticks every second, just after the second turns: waking a hair early
            // or late used to show one second twice and then skip the next.
            while !Task.isCancelled {
                let ms = Int(Date().timeIntervalSince1970 * 1000) % 1000
                try? await Task.sleep(for: .milliseconds(1000 - ms + 15), tolerance: .milliseconds(5))
                now = .now()
            }
        }
    }

    /// Where now sits on the line of the five prayers: 0 at Fajr, 4 at Isha, in between by time.
    private func dayPosition(_ times: [LocalDateTime?]) -> Double {
        let at = times.compactMap { $0 }
        guard at.count == 5 else { return 0 }
        if now < at[0] { return 0 }
        for i in 0..<4 where now < at[i + 1] {
            let span = Double(at[i].millis(until: at[i + 1]))
            return Double(i) + (span > 0 ? Double(at[i].millis(until: now)) / span : 0)
        }
        return 4
    }

    private func content(day: PrayerDay?, hijri: HijriDate?) -> some View {
        let date = now.date
        let prayerTimes = { nav.push(.prayerTimes) }
        let today = day?.today
        let local = { (millis: Int?) -> LocalDateTime? in millis.flatMap { day?.local($0) } }

        return VStack(alignment: .leading, spacing: 0) {
            let layout = HomeLayout.shared
            TodayDates(hijri: hijriLong(hijri), date: date, language: language)
            let pair = day?.previousAndNext(now)
            let five: [(String, Int?, Prayer)] = [
                ("prayerFajr", today?.fajr, .fajr),
                ("prayerDhuhr", today?.dhuhr, .dhuhr),
                ("prayerAsr", today?.asr, .asr),
                ("prayerMaghrib", today?.maghrib, .maghrib),
                ("prayerIsha", today?.isha, .isha),
            ]
            if layout.prayerCard {
            Spacer().frame(height: 16)
            PrayerDayCard(
                nextPrayer: tr(prayerNameKey(pair?.next.prayer ?? .none, today: date)),
                countdown: formatCountdown(millis: pair.map { now.millis(until: $0.next.time) }),
                prayers: five.map { key, at, prayer in
                    TimelineItem(label: tr(key), time: time(local(at)), active: prayer == pair?.previous.prayer)
                },
                position: dayPosition(five.map { local($0.1) }),
                progress: day?.progress(now) ?? 0,
                scene: PrayerScene.at(now, day),
                action: prayerTimes
            )
            }

            Spacer().frame(height: 24)
            SectionTitle(tr("homeExplore"))
            Spacer().frame(height: 12)
            ExploreGrid()

            if layout.today {
            Spacer().frame(height: 24)
            SectionTitle(tr("homeToday"))
            Spacer().frame(height: 12)
            HStack(spacing: 8) {
                TimeCard(icon: .twilight, label: tr("homeSuhurEnd"), time: time(local(today?.fajr)?.plusMinutes(-1)), action: prayerTimes)
                TimeCard(icon: .sunny, label: tr("iftar"), time: time(local(today?.maghrib)), action: prayerTimes)
                TimeCard(icon: .nightlight, label: tr("homeTahajjud"), time: time(day?.tahajjudStart), action: prayerTimes)
            }
            }

            if layout.forbidden {
            Spacer().frame(height: 24)
            SectionTitle(tr("homeForbiddenSalatTimes"))
            Spacer().frame(height: 12)
            VStack(spacing: 10) {
                let sunrise = local(today?.sunrise), dhuhr = local(today?.dhuhr), maghrib = local(today?.maghrib)
                ForbiddenCard(label: tr("prayerSunrise"), start: time(sunrise), end: time(sunrise?.plusMinutes(15)), scene: .sunrise, action: prayerTimes)
                ForbiddenCard(label: tr("homeNoon"), start: time(dhuhr?.plusMinutes(-10)), end: time(dhuhr), scene: .noon, action: prayerTimes)
                ForbiddenCard(label: tr("homeSunset"), start: time(maghrib?.plusMinutes(-15)), end: time(maghrib), scene: .sunset, action: prayerTimes)
            }
            }

            if layout.share {
            Spacer().frame(height: 24)
            SectionTitle(tr("homeShareRafeeq"))
            Spacer().frame(height: 12)
            SharingCard()
            }
        }
    }
}

/// Today's prayer times and the countdown's dates, worked out once a day rather than every second.
@MainActor
private final class HomeCache {
    private var dayKey: String?
    private var cachedDay: PrayerDay?
    private var occasionsKey: String?
    private var cachedOccasions: [Countdown.Occasion] = []

    private func key(_ location: UserLocation?, _ date: LocalDate, _ s: RafeeqCore.Settings) -> String {
        "\(String(describing: location))|\(date)|\(s.calcMethod)|\(s.asrMethod)|\(s.highLatitude)"
    }

    func day(_ location: UserLocation?, _ date: LocalDate, _ s: RafeeqCore.Settings) -> PrayerDay? {
        let k = key(location, date, s)
        if k != dayKey {
            dayKey = k
            cachedDay = location.map { PrayerDay.of($0, date, s.calcMethod, s.asrMethod, s.highLatitude) }
        }
        return cachedDay
    }

    func occasions(_ location: UserLocation?, _ date: LocalDate, _ s: RafeeqCore.Settings, _ config: String) -> [Countdown.Occasion] {
        let k = key(location, date, s) + "|\(s.hijriCorrection)|\(config)"
        if k != occasionsKey {
            occasionsKey = k
            cachedOccasions = Countdown.occasions(today: date, correction: s.hijriCorrection, config: config) { d in
                guard let location else { return d.atTime(18, 0) }
                let day = PrayerDay.of(location, d, s.calcMethod, s.asrMethod, s.highLatitude)
                return day.local(day.today.maghrib)
            }
        }
        return cachedOccasions
    }
}

private struct TodayDates: View {
    let hijri: String
    let date: LocalDate
    let language: AppLanguage
    @Environment(\.palette) private var p

    var body: some View {
        let calendar = Calendar(identifier: .gregorian)
        let day = calendar.date(from: DateComponents(year: date.year, month: date.month, day: date.day)) ?? Date()
        let locale = Locale(identifier: language.code)
        let month = day.formatted(Date.FormatStyle(locale: locale, calendar: calendar).month(.wide))
        let weekday = day.formatted(Date.FormatStyle(locale: locale, calendar: calendar).weekday(.wide))
        VStack(alignment: .leading, spacing: 2) {
            Txt(hijri, 16, p.title, .semibold)
            Txt("\(localNumber(date.day)) \(month), \(localNumber(date.year))", 14, p.subtitle)
            Txt(weekday, 14, p.subtitle)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// The day's prayers on a sky drawn for the time of day, no photo: the time left until the
/// next prayer at the top, then the sun's path across the day with the five prayers on it,
/// the sun (or the moon, below the horizon) where now is, and the five names and times.
private struct PrayerDayCard: View {
    let nextPrayer: String
    let countdown: String
    let prayers: [TimelineItem]
    let position: Double
    /// How far it is from the prayer in its time to the next, 0 to 1.
    let progress: Double
    let scene: PrayerScene
    let action: () -> Void

    @Environment(\.palette) private var p

    var body: some View {
        let sky = DaySky(scene)
        let ink = sky.ink
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [sky.top, sky.bottom], startPoint: .top, endPoint: .bottom)
            if sky.stars { Stars(ink: .white) }
            VStack(alignment: .leading, spacing: 0) {
                // The next prayer's time is in the row below; the top keeps to the countdown.
                VStack(alignment: .leading, spacing: 0) {
                    Txt(tr("timeUntilPrayer", nextPrayer), 13, ink.opacity(0.85), .medium, lines: 1)
                        .id(nextPrayer)
                        .transition(.opacity)
                    Txt(countdown, 28, ink, .semibold, lines: 1, tracking: 1, tabular: true)
                }
                .padding(.horizontal, 14)
                .animation(Motion.easeOut(Motion.page), value: nextPrayer)
                SunPath(count: prayers.count, position: position, ink: ink, sky: sky.top)
                    .frame(maxHeight: .infinity)
                VStack(spacing: 5) {
                    HStack(spacing: 0) {
                        ForEach(prayers.indices, id: \.self) { i in
                            let active = prayers[i].active
                            VStack(spacing: 2) {
                                Txt(prayers[i].label, 12, ink.opacity(active ? 1 : 0.75), active ? .bold : .medium, lines: 1)
                                Txt(prayers[i].time, 13, ink.opacity(active ? 1 : 0.9), active ? .bold : .semibold, lines: 1, align: .center, tabular: true)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                    if let current = prayers.firstIndex(where: { $0.active }) {
                        PrayerTrack(count: prayers.count, current: current, progress: progress, ink: ink, accent: p.accent)
                    }
                }
                .padding(.horizontal, 6)
            }
            .padding(.top, 12)
            .padding(.bottom, 6)
        }
        .animation(.easeOut(duration: 1.6), value: scene)
        .frame(height: 196)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .pressable(action)
    }
}

/// Under the prayers: the accent underline at the one in its time, and dots on to the next
/// that light up one by one as its time comes closer; when it comes the underline moves on.
/// From Isha the dots run off the end and come back in at the start, to tomorrow's Fajr.
private struct PrayerTrack: View {
    let count: Int
    let current: Int
    let progress: Double
    let ink: Color
    let accent: Color
    @Environment(\.appLanguage) private var language

    private let underline: CGFloat = 24
    private let gap: CGFloat = 7
    private let dot: CGFloat = 3.5

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let column = width / CGFloat(count)
            let center = { (i: Int) in column / 2 + column * CGFloat(i) }
            let clear = underline / 2 + gap
            // The dots, left to right as if in English; mirrored below for Urdu.
            let spots: [CGFloat] = {
                func run(_ from: CGFloat, _ to: CGFloat) -> [CGFloat] {
                    guard to > from else { return [] }
                    let n = Int((to - from) / gap) + 1
                    let step = n > 1 ? (to - from) / CGFloat(n - 1) : 0
                    return (0..<n).map { from + step * CGFloat($0) }
                }
                if current < count - 1 {
                    return run(center(current) + clear, center(current + 1) - clear)
                }
                return run(center(current) + clear, width - dot) + run(dot, center(0) - clear)
            }()
            let lit = spots.isEmpty ? 0 : min(spots.count, Int(progress * Double(spots.count)) + 1)
            let x = { (ltr: CGFloat) in language.rtl ? width - ltr : ltr }
            ZStack(alignment: .topLeading) {
                ForEach(spots.indices, id: \.self) { i in
                    Circle()
                        .fill(i < lit ? ink : ink.opacity(0.28))
                        .frame(width: dot, height: dot)
                        .position(x: x(spots[i]), y: geo.size.height / 2)
                }
                Capsule()
                    .fill(accent)
                    .frame(width: underline, height: 3)
                    .position(x: x(center(current)), y: geo.size.height / 2)
            }
            .animation(Motion.easeOut(Motion.page), value: current)
            .animation(.easeOut(duration: 0.3), value: lit)
        }
        .frame(height: 4)
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// The sky for each part of the day, and the text colour that reads on it.
private struct DaySky {
    let top: Color
    let bottom: Color
    let night: Bool
    let stars: Bool
    var ink: Color { night ? .white : Color(hex: 0x0B0D0E) }

    init(_ scene: PrayerScene) {
        switch scene {
        case .isha: (top, bottom, night, stars) = (Color(hex: 0x0A1430), Color(hex: 0x1F2D57), true, true)
        case .fajr: (top, bottom, night, stars) = (Color(hex: 0x16224A), Color(hex: 0xC9827A), true, true)
        case .sunrise: (top, bottom, night, stars) = (Color(hex: 0xB3D8F2), Color(hex: 0xFBDDB9), false, false)
        case .dhuhr: (top, bottom, night, stars) = (Color(hex: 0xA6D6F5), Color(hex: 0xE8F6FD), false, false)
        case .asr: (top, bottom, night, stars) = (Color(hex: 0xBDDDF1), Color(hex: 0xF8E4BE), false, false)
        case .sunset: (top, bottom, night, stars) = (Color(hex: 0x3A3F7E), Color(hex: 0xEE8A5E), true, false)
        case .maghrib: (top, bottom, night, stars) = (Color(hex: 0x1E1C4C), Color(hex: 0x9A4F78), true, true)
        }
    }
}

/// A scatter of small stars in the upper sky, the same every time.
private struct Stars: View {
    let ink: Color

    var body: some View {
        Canvas { context, size in
            var seed: UInt64 = 0x9E3779B97F4A7C15
            func next() -> CGFloat {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return CGFloat(seed >> 33) / CGFloat(1 << 31)
            }
            for _ in 0..<34 {
                let x = next() * size.width, y = next() * size.height * 0.62
                let r = 0.5 + next() * 1.1
                context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)),
                             with: .color(ink.opacity(0.25 + next() * 0.55)))
            }
        }
        .allowsHitTesting(false)
    }
}

/// The sun's path over the day: low at Fajr, highest at Dhuhr, down to the horizon at
/// Maghrib and under it by Isha. The five prayers are dots on it, above their columns; the
/// path is drawn solid up to now and dashed after, with the sun (or the moon, under the
/// horizon) glowing where now is.
private struct SunPath: View {
    let count: Int
    let position: Double
    let ink: Color
    /// The sky behind, for the moon's dark side.
    let sky: Color
    @Environment(\.appLanguage) private var language

    /// Each prayer's height over the horizon, Fajr to Isha, as a share of the arc's height.
    private static let heights: [CGFloat] = [-0.12, 1, 0.58, 0, -0.3]

    var body: some View {
        GeometryReader { geo in
            let rtl = language.rtl
            let width = geo.size.width - 12
            let column = width / CGFloat(count)
            let horizon = geo.size.height * 0.68
            let lift = geo.size.height * 0.56
            let point = { (i: Int) -> CGPoint in
                let i = min(max(i, 0), count - 1)
                let ltr = 6 + column / 2 + column * CGFloat(i)
                return CGPoint(x: rtl ? geo.size.width - ltr : ltr, y: horizon - Self.heights[i] * lift)
            }
            // A smooth curve through the five points (Catmull-Rom).
            let along = { (s: Double) -> CGPoint in
                let s = min(max(s, 0), Double(count - 1))
                let i = min(Int(s), count - 2)
                let t = CGFloat(s - Double(i))
                let p0 = point(i - 1), p1 = point(i), p2 = point(i + 1), p3 = point(i + 2)
                func c(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
                    0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
                }
                return CGPoint(x: c(p0.x, p1.x, p2.x, p3.x), y: c(p0.y, p1.y, p2.y, p3.y))
            }
            let reached = min(max(position, 0), Double(count - 1))
            let sun = along(reached)
            let up = sun.y < horizon
            ZStack(alignment: .topLeading) {
                // The glow the sun or moon throws on the sky.
                Circle()
                    .fill(RadialGradient(colors: [(up ? Color(hex: 0xFFD27A) : .white).opacity(up ? 0.55 : 0.22), .clear],
                                         center: .center, startRadius: 0, endRadius: 60))
                    .frame(width: 120, height: 120)
                    .position(sun)
                Canvas { context, size in
                    // The land under the horizon, a shade darker.
                    context.fill(Path(CGRect(x: 0, y: horizon, width: size.width, height: size.height - horizon)),
                                 with: .linearGradient(Gradient(colors: [ink.opacity(0.10), ink.opacity(0.02)]),
                                                       startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: size.height)))
                    var line = Path()
                    line.move(to: CGPoint(x: 0, y: horizon))
                    line.addLine(to: CGPoint(x: size.width, y: horizon))
                    context.stroke(line, with: .color(ink.opacity(0.22)), lineWidth: 1)

                    func curve(from a: Double, to b: Double) -> Path {
                        var path = Path()
                        guard b > a else { return path }
                        path.move(to: along(a))
                        var s = a
                        while s < b { s = min(s + 0.04, b); path.addLine(to: along(s)) }
                        return path
                    }
                    context.stroke(curve(from: reached, to: Double(count - 1)), with: .color(ink.opacity(0.35)),
                                   style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [3, 5]))
                    context.stroke(curve(from: 0, to: reached), with: .color(ink.opacity(0.9)),
                                   style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    for i in 0..<count {
                        let at = point(i)
                        let r: CGFloat = 3.5
                        context.fill(Path(ellipseIn: CGRect(x: at.x - r, y: at.y - r, width: r * 2, height: r * 2)),
                                     with: .color(Double(i) <= reached + 0.001 ? ink : ink.opacity(0.4)))
                    }
                }
                // The sun, warm and bright; or the moon, pale, once it is under the horizon.
                Group {
                    if up {
                        Circle()
                            .fill(RadialGradient(colors: [Color(hex: 0xFFF4C9), Color(hex: 0xFFB648)], center: .center, startRadius: 0, endRadius: 10))
                            .frame(width: 20, height: 20)
                            .shadow(color: Color(hex: 0xFFB648).opacity(0.8), radius: 8)
                    } else {
                        // A crescent: the sky's colour laid over most of a pale disc.
                        Circle()
                            .fill(Color(hex: 0xF3F0E4))
                            .overlay { Circle().fill(sky).offset(x: 5, y: -3) }
                            .clipShape(Circle())
                            .frame(width: 16, height: 16)
                            .shadow(color: .white.opacity(0.6), radius: 7)
                    }
                }
                .position(sun)
                    .animation(Motion.easeOut(Motion.page), value: up)
            }
        }
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// Explore's items, in order: the id (also its title's key) and icon. Customize Home lists
/// the same ones.
@MainActor func exploreCatalog(asmaUnNabi: Bool) -> [(id: String, icon: Glyph)] {
    var items: [(id: String, icon: Glyph)] = [
        ("quran", .quranSolid), ("prayerTimes", .mosque), ("dailyPrayerLabel", .menuBookRounded),
        ("qibla", .kaabaSolid), ("homeCalendar", .islamicCalendar), ("homeAllahsNames", .allahSolid),
    ]
    // Hidden until the list is verified; switched on from Remote Config.
    if asmaUnNabi { items.append(("homeProphetsNames", .muhammadSolid)) }
    items.append(("homeAyahPicture", .photoOnRectangle))
    items.append(("sixteenLineQuran", .quranBookSolid))
    return items
}

private struct ExploreItem: Identifiable {
    let id: String
    let icon: Glyph
    let action: () -> Void
}

private struct ExploreGrid: View {
    @Environment(Navigator.self) private var nav
    @Environment(Features.self) private var features
    @Environment(\.palette) private var p

    private func open(_ id: String) {
        switch id {
        case "quran": nav.tab = .quran
        case "prayerTimes": nav.push(.prayerTimes)
        case "dailyPrayerLabel": nav.push(.namaz(tab: 0))
        case "qibla": nav.tab = .qibla
        case "homeCalendar": nav.push(.hijriCalendar)
        case "homeAllahsNames": nav.push(.asmaList(nabi: false))
        case "homeProphetsNames": nav.push(.asmaList(nabi: true))
        case "homeAyahPicture": nav.push(.ayahPicture(surah: nil, ayah: nil, asma: nil, nabi: false))
        default: nav.push(.sixteenLine)
        }
    }

    var body: some View {
        let items = exploreCatalog(asmaUnNabi: features.asmaUnNabi)
            .filter { HomeLayout.shared.shows($0.id) }
            .map { item in ExploreItem(id: item.id, icon: item.icon) { open(item.id) } }
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(items) { item in
                ExploreCard(label: tr(item.id), icon: item.icon, action: item.action)
                    .aspectRatio(1.18, contentMode: .fit)
            }
        }
    }
}

private struct ExploreCard: View {
    let label: String
    let icon: Glyph
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        ZStack {
            Txt(label, 13, p.title, .medium, lines: 2)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            Icon(icon, p.highlight, 36)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        }
        .padding(10)
        .card(p.card)
        .pressable(scale: 0.95, action)
    }
}

private struct TimelineItem {
    let label: String
    let time: String
    let active: Bool
}

private struct TimeCard: View {
    let icon: Glyph
    let label: String
    let time: String
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Icon(icon, p.accent, 25)
            Spacer().frame(height: 16)
            Txt(label, 13, p.subtitle, lines: 1)
            Spacer().frame(height: 3)
            Txt(time, 15, p.title, .semibold, lines: 1, tabular: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .card(p.card)
        .pressable(action)
    }
}

private struct ForbiddenCard: View {
    let label: String
    let start: String
    let end: String
    let scene: SceneArt
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 12) {
            SceneArtwork(scene: scene)
                .frame(width: 80, height: 64)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 10))
            VStack(alignment: .leading, spacing: 4) {
                Txt(label, 14, p.subtitle, .medium)
                HStack(spacing: 8) {
                    Txt(start, 14, p.title, .semibold, lines: 1)
                    Rectangle().fill(p.selectedCard).frame(height: 1)
                    Txt(end, 14, p.title, .semibold, lines: 1)
                }
            }
        }
        .background(p.background, in: RoundedRectangle(cornerRadius: 10))
        .pressable(action)
    }
}

private struct SharingCard: View {
    @Environment(\.palette) private var p

    var body: some View {
        let hadith = tr("homeHadithText")
        let source = tr("homeHadithSource")
        let text = "\(hadith)\n\n\(source)\n\n\(tr("shareThisApp")): https://rafeeq.teamsazen.com"
        VStack(alignment: .leading, spacing: 12) {
            Txt(tr("homeAdFreeMessage"), 17, p.accent, .semibold, leading: 17 * 0.4)
            Txt(hadith, 16, p.title, leading: 16 * 0.55)
            Txt(source, 12, p.subtitle)
            ShareLink(item: text) {
                Txt(tr("homeShareNow"), 15, p.checkForeground, .semibold)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .card(p.accent)
            }
            .buttonStyle(Pressable())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .card(p.card)
    }
}

/// Search everything: the floating button above the bottom bar.
private struct SearchFab: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var still
    @State private var discovered = RafeeqCore.Settings.shared.flag("appSearchDiscovered")
    @State private var intro = false
    @State private var characters = 0

    var body: some View {
        let urdu = language.rtl
        let message = urdu ? "رفیق میں کچھ بھی تلاش کریں" : "Find anything in Rafeeq"
        VStack(alignment: .trailing, spacing: 0) {
            if !discovered && intro {
                VStack(alignment: .trailing, spacing: 0) {
                    VStack(alignment: .leading, spacing: 6) {
                        Txt(urdu ? "رفیق میں نیا" : "NEW IN RAFEEQ", 11, p.accent, .semibold)
                        // Reserve the final text size so typing never moves the bubble.
                        ZStack(alignment: .topLeading) {
                            Txt(message, 15, .clear)
                            Txt(String(message.prefix(characters)), 15, p.title)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(p.card, in: RoundedRectangle(cornerRadius: 16))
                    .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                    Rectangle()
                        .fill(p.card)
                        .frame(width: 12, height: 12)
                        .rotationEffect(.degrees(45))
                        .offset(y: -6)
                        .padding(.trailing, 22)
                    Spacer().frame(height: 2)
                }
                .frame(maxWidth: 280, alignment: .trailing)
                .transition(still ? .opacity : .opacity.combined(with: .scale(scale: 0.95, anchor: .bottomTrailing)).combined(with: .offset(y: 8)))
                .pressable(open)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(message)
            }
            Icon(.search, p.checkForeground, 26)
                .frame(width: 58, height: 58)
                .background(p.accent, in: RoundedRectangle(cornerRadius: 20))
                .searchZoomSource()
                .pressable(scale: 0.9, open)
                .accessibilityLabel(tr("search"))
        }
        .task(id: "\(discovered)\(message)") {
            characters = 0
            guard !discovered else { return }
            try? await Task.sleep(for: .seconds(1))
            if Task.isCancelled { return }
            if still {
                characters = message.count
                intro = true
                return
            }
            withAnimation(Motion.easeOut(0.26)) { intro = true }
            // Reveal whole Urdu words to keep the joined letter forms.
            let letters = Array(message)
            for end in 1...letters.count {
                if !urdu || end == letters.count || letters[end] == " " {
                    characters = end
                    try? await Task.sleep(for: .milliseconds(urdu ? 140 : 35))
                    if Task.isCancelled { return }
                }
            }
        }
    }

    private func open() {
        discovered = true
        RafeeqCore.Settings.shared.setFlag("appSearchDiscovered")
        SearchState.shared.query = ""
        nav.push(.search)
    }
}
