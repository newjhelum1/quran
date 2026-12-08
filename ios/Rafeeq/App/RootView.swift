import RafeeqCore
import SwiftUI

/// The app's first screen while the iOS port is being built: the logo, today's Hijri
/// date and prayer times from RafeeqCore, and a check that the Quran data loads.
struct RootView: View {
    @Environment(\.colorScheme) private var scheme
    @State private var loaded = "Loading the Quran…"

    var body: some View {
        let palette = scheme == .dark ? Palette.dark : Palette.light
        let settings = RafeeqCore.Settings.shared
        // No location yet (that is step 5): Karachi stands in.
        let location = settings.location ?? UserLocation(latitude: 24.8607, longitude: 67.0011, city: "Karachi")
        let today = LocalDate.today()
        let day = PrayerDay.of(location, today, settings.calcMethod, settings.asrMethod, settings.highLatitude)
        let hijri = settings.hijriCorrection.hijri(today)
        let next = day.previousAndNext(.now()).next

        ScrollView {
            VStack(spacing: 18) {
                if let logo = UIImage(named: "logo.png") {
                    Image(uiImage: logo).resizable().scaledToFit().frame(width: 96, height: 96)
                }
                Text("بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ")
                    .font(AppFont.quran(28))
                    .foregroundStyle(palette.title)
                if let hijri {
                    Text(verbatim: "\(hijri.day) \(HijriNames.english[hijri.month - 1]) \(hijri.year)")
                        .font(AppFont.sans(18))
                        .foregroundStyle(palette.accent)
                    Text(verbatim: "\(hijri.day) \(HijriNames.urdu[hijri.month - 1]) \(hijri.year)")
                        .font(AppFont.urdu(20))
                        .foregroundStyle(palette.accent)
                }
                VStack(spacing: 8) {
                    Text(location.city ?? "").font(AppFont.sans(15)).foregroundStyle(palette.subtitle)
                    ForEach([Prayer.fajr, .sunrise, .dhuhr, .asr, .maghrib, .isha], id: \.self) { prayer in
                        HStack {
                            Text(prayerNameKey(prayer, today: today).replacingOccurrences(of: "prayer", with: ""))
                            Spacer()
                            Text(formatTime(day.local(day.today.time(for: prayer)!), settings.timeFormat, rtl: false))
                        }
                        .font(AppFont.sans(17))
                        .foregroundStyle(prayer == next.prayer ? palette.accent : palette.title)
                    }
                }
                .padding(16)
                .background(palette.card, in: RoundedRectangle(cornerRadius: 16))
                Text(loaded)
                    .font(AppFont.sans(13))
                    .foregroundStyle(palette.subtitle)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.background)
        .environment(\.palette, palette)
        .task { await check() }
    }

    /// Loads the bundled data and times it.
    private func check() async {
        let clock = ContinuousClock()
        do {
            var quran: QuranText?
            var sixteen: SixteenLineQuran?
            var names: (allah: [AsmaName], nabi: [AsmaName])?
            var found = 0
            let quranTime = try await clock.measure { quran = try await AppData.shared.quran() }
            let pagesTime = try await clock.measure { sixteen = try await AppData.shared.sixteenLineQuran() }
            names = try await AppData.shared.asma()
            let searchTime = try await clock.measure {
                let texts = try await AppData.shared.quranSearch()
                found = QuranSearch.find(texts, "الرحمن الرحيم").first?.total ?? 0
            }
            func ms(_ d: Duration) -> Int { Int(d.components.seconds * 1000 + d.components.attoseconds / 1_000_000_000_000_000) }
            loaded = """
            \(quran!.ayahs.count) ayahs (\(ms(quranTime)) ms) · \(sixteen!.pageCount) mushaf pages (\(ms(pagesTime)) ms)
            \(names!.allah.count) + \(names!.nabi.count) names · search found \(found) ayahs (\(ms(searchTime)) ms)
            """
        } catch {
            loaded = "Could not load: \(error.localizedDescription)"
        }
    }
}

#Preview {
    RootView().environment(Features.shared)
}
