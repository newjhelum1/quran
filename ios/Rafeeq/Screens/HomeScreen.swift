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

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let date = now.date
        let location = settings.location
        let day = cache.day(location, date, settings)
        let hijri = settings.hijriCorrection.hijri(date)
        let countdown = Countdown.at(now, cache.occasions(location, date, settings, features.homeCountdown))
        let sky = CountdownColors.of(dark: p.dark)
        // While the sky shows, the app bar takes its colour (night or dawn), easing back as the banner folds away.
        let night = countdown == nil ? 0 : 1 - folded / countdownHeight

        VStack(spacing: 0) {
            AppBar(title: tr("appTitle"), divider: countdown == nil, countdown: false, background: p.background.mix(sky.top, night), content: p.title.mix(sky.ink, night)) {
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
        .overlay(alignment: .bottomTrailing) {
            SearchFab().padding(.horizontal, 16).padding(.bottom, 16)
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
            TodayDates(hijri: hijriLong(hijri), date: date, language: language)
            Spacer().frame(height: 16)
            let pair = day?.previousAndNext(now)
            let five: [(String, Int?, Prayer)] = [
                ("prayerFajr", today?.fajr, .fajr),
                ("prayerDhuhr", today?.dhuhr, .dhuhr),
                ("prayerAsr", today?.asr, .asr),
                ("prayerMaghrib", today?.maghrib, .maghrib),
                ("prayerIsha", today?.isha, .isha),
            ]
            PrayerDayCard(
                nextPrayer: tr(prayerNameKey(pair?.next.prayer ?? .none, today: date)),
                nextTime: time(pair?.next.time),
                countdown: formatCountdown(millis: pair.map { now.millis(until: $0.next.time) }),
                prayers: five.map { key, at, prayer in
                    TimelineItem(label: tr(key), time: time(local(at)), active: prayer == pair?.previous.prayer)
                },
                position: dayPosition(five.map { local($0.1) }),
                scene: PrayerScene.at(now, day),
                action: prayerTimes
            )

            Spacer().frame(height: 24)
            SectionTitle(tr("homeExplore"))
            Spacer().frame(height: 12)
            ExploreGrid()

            Spacer().frame(height: 24)
            SectionTitle(tr("homeToday"))
            Spacer().frame(height: 12)
            HStack(spacing: 8) {
                TimeCard(icon: .twilight, label: tr("homeSuhurEnd"), time: time(local(today?.fajr)?.plusMinutes(-1)), action: prayerTimes)
                TimeCard(icon: .sunny, label: tr("iftar"), time: time(local(today?.maghrib)), action: prayerTimes)
                TimeCard(icon: .nightlight, label: tr("homeTahajjud"), time: time(day?.tahajjudStart), action: prayerTimes)
            }

            Spacer().frame(height: 24)
            SectionTitle(tr("homeForbiddenSalatTimes"))
            Spacer().frame(height: 12)
            VStack(spacing: 10) {
                let sunrise = local(today?.sunrise), dhuhr = local(today?.dhuhr), maghrib = local(today?.maghrib)
                ForbiddenCard(label: tr("prayerSunrise"), start: time(sunrise), end: time(sunrise?.plusMinutes(15)), scene: .sunrise, action: prayerTimes)
                ForbiddenCard(label: tr("homeNoon"), start: time(dhuhr?.plusMinutes(-10)), end: time(dhuhr), scene: .noon, action: prayerTimes)
                ForbiddenCard(label: tr("homeSunset"), start: time(maghrib?.plusMinutes(-15)), end: time(maghrib), scene: .sunset, action: prayerTimes)
            }

            Spacer().frame(height: 24)
            SectionTitle(tr("homeShareRafeeq"))
            Spacer().frame(height: 12)
            SharingCard()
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

/// The day's prayers on the photo for the time of day: the time left until the next one at
/// the top, and all five along a line at the bottom, the one in its time marked, the line
/// filled up to now. Each text sits on a soft fade of the opposite shade, so it reads on
/// light photos and dark ones alike.
private struct PrayerDayCard: View {
    let nextPrayer: String
    let nextTime: String
    let countdown: String
    let prayers: [TimelineItem]
    let position: Double
    let scene: PrayerScene
    let action: () -> Void

    @Environment(\.palette) private var p
    @Environment(\.accessibilityReduceMotion) private var still

    var body: some View {
        let topInk = scene.lightTop ? Color.white : Color(hex: 0x14292D)
        let topVeil = scene.lightTop ? Color.black : Color.white
        let ink = scene.lightBottom ? Color.white : Color(hex: 0x14292D)
        let veil = scene.lightBottom ? Color.black : Color.white
        ZStack(alignment: .topLeading) {
            (p.dark ? Color(hex: 0x193438) : Color(hex: 0xC8EDF7))
            PrayerSceneArt(scene: scene)
            LinearGradient(stops: [.init(color: topVeil.opacity(0.42), location: 0), .init(color: .clear, location: 0.5)], startPoint: .top, endPoint: .bottom)
            LinearGradient(stops: [.init(color: .clear, location: 0.42), .init(color: veil.opacity(0.62), location: 1)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Txt(tr("timeUntilPrayer", nextPrayer), 14, topInk.opacity(0.9), .medium, lines: 1)
                            .id(nextPrayer)
                            .transition(.opacity)
                        Txt(countdown, 32, topInk, .semibold, lines: 1, tracking: 1, tabular: true)
                    }
                    Spacer(minLength: 0)
                    Txt(nextTime, 15, topInk, .semibold, lines: 1, tabular: true)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(topInk.opacity(0.16), in: Capsule())
                        .padding(.top, 2)
                }
                .animation(Motion.easeOut(Motion.page), value: nextPrayer)
                Spacer(minLength: 12)
                DayLine(count: prayers.count, position: position, current: prayers.firstIndex { $0.active }, ink: ink)
                Spacer().frame(height: 8)
                HStack(spacing: 0) {
                    ForEach(prayers.indices, id: \.self) { i in
                        let active = prayers[i].active
                        VStack(spacing: 2) {
                            Txt(prayers[i].label, 12, ink.opacity(active ? 1 : 0.85), active ? .bold : .medium, lines: 1)
                            Txt(prayers[i].time, 13, ink, active ? .bold : .semibold, lines: 1, align: .center, tabular: true)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .padding(.bottom, 10)
        }
        .animation(.easeOut(duration: 1.6), value: scene)
        .frame(height: 216)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .pressable(action)
    }
}

/// The five prayers' dots on a line, the line filled up to now and the prayer in its time a
/// bigger dot. The dots sit over the columns below them.
private struct DayLine: View {
    let count: Int
    let position: Double
    let current: Int?
    let ink: Color
    @Environment(\.appLanguage) private var language

    var body: some View {
        GeometryReader { geo in
            // Laid out left to right and mirrored by hand in Urdu, where Fajr is on the right.
            let rtl = language.rtl
            let width = geo.size.width
            let column = width / CGFloat(count)
            let x = { (at: Double) -> CGFloat in
                let ltr = column / 2 + column * CGFloat(at)
                return rtl ? width - ltr : ltr
            }
            let reached = min(max(position, 0), Double(count - 1))
            let lineStart = min(x(0), x(Double(count - 1)))
            let lineLength = abs(x(Double(count - 1)) - x(0))
            let fillLength = abs(x(reached) - x(0))
            ZStack(alignment: .leading) {
                Capsule().fill(ink.opacity(0.3))
                    .frame(width: lineLength, height: 3)
                    .offset(x: lineStart)
                Capsule().fill(ink)
                    .frame(width: fillLength, height: 3)
                    .offset(x: rtl ? x(0) - fillLength : x(0))
                    .animation(Motion.easeOut(Motion.page), value: position)
                ForEach(0..<count, id: \.self) { i in
                    let big = i == current
                    let size: CGFloat = big ? 16 : 8
                    Circle()
                        .fill(Double(i) <= reached + 0.001 ? ink : ink.opacity(0.45))
                        .overlay { if big { Circle().stroke(ink.opacity(0.35), lineWidth: 5).padding(-4) } }
                        .frame(width: size, height: size)
                        .offset(x: x(Double(i)) - size / 2)
                        .animation(Motion.easeOut(Motion.page), value: big)
                }
            }
            .frame(width: width, height: geo.size.height, alignment: .leading)
        }
        .frame(height: 20)
        .environment(\.layoutDirection, .leftToRight)
    }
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

    var body: some View {
        var items = [
            ExploreItem(id: "quran", icon: .quranSolid) { nav.tab = .quran },
            ExploreItem(id: "dailyPrayerLabel", icon: .menuBookRounded) { nav.push(.namaz(tab: 0)) },
            ExploreItem(id: "qibla", icon: .kaabaSolid) { nav.tab = .qibla },
            ExploreItem(id: "homeCalendar", icon: .islamicCalendar) { nav.push(.hijriCalendar) },
            ExploreItem(id: "homeAllahsNames", icon: .allahSolid) { nav.push(.asmaList(nabi: false)) },
        ]
        // Hidden until the list is verified; switched on from Remote Config.
        if features.asmaUnNabi {
            items.append(ExploreItem(id: "homeProphetsNames", icon: .muhammadSolid) { nav.push(.asmaList(nabi: true)) })
        }
        items.append(ExploreItem(id: "homeAyahPicture", icon: .photoOnRectangle) { nav.push(.ayahPicture(surah: nil, ayah: nil, asma: nil, nabi: false)) })
        items.append(ExploreItem(id: "sixteenLineQuran", icon: .quranBookSolid) { nav.push(.sixteenLine) })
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
