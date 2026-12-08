import RafeeqCore
import SwiftUI

/// Today's prayers with their reminders, the forbidden times and Suhoor, as the Android app's PrayerTimesScreen.
struct PrayerTimesScreen: View {
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    @State private var dialog: ForbiddenRow?

    var body: some View {
        let location = RafeeqCore.Settings.shared.location
        VStack(spacing: 0) {
            AppBar(title: tr("prayerTimes"), onBack: { nav.pop() }) {
                LocationPill(label: location?.city.flatMap { $0.isEmpty ? nil : $0 } ?? tr("locationNotSet")) { nav.push(.location) }
                Spacer().frame(width: 12)
            }
            ScrollView {
                Group {
                    if let location {
                        PrayerTimesContent(location: location) { dialog = $0 }
                    } else {
                        NoLocation { nav.push(.location) }
                    }
                }
                .padding(12)
                .padding(.bottom, screenBottomPadding)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
        }
        .background(p.background)
        .overlay {
            if let dialog { ForbiddenDialog(row: dialog) { self.dialog = nil } }
        }
    }
}

/// Shown until a location is set.
struct NoLocation: View {
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        VStack(spacing: 0) {
            Icon(.locationOff, p.accent, 38)
            Spacer().frame(height: 12)
            Txt(tr("locationRequiredTitle"), 18, p.title, .bold, align: .center)
            Spacer().frame(height: 8)
            Txt(tr("locationRequiredDescription"), 14, p.subtitle, align: .center, leading: 14 * 0.4)
            Spacer().frame(height: 18)
            HStack(spacing: 8) {
                Icon(.location, p.checkForeground, 18)
                Txt(tr("grantLocationPermission"), 14, p.checkForeground, .medium)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(p.accent, in: Capsule())
            .pressable(action)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .card(p.card, radius: 16)
    }
}

private struct PrayerRow: Identifiable {
    let id: String
    let prayer: Prayer
    let name: String
    let start: LocalDateTime
    let icon: Glyph
}

private struct ForbiddenRow: Identifiable {
    var id: String { label }
    let label: String
    let start: String
    let end: String
    let icon: Glyph
}

private struct PrayerTimesContent: View {
    let location: UserLocation
    @Environment(Navigator.self) private var nav
    @Environment(\.palette) private var p
    let onForbidden: (ForbiddenRow) -> Void
    @State private var nowMillis = Int(Date().timeIntervalSince1970 * 1000)

    var body: some View {
        let settings = RafeeqCore.Settings.shared
        let date = LocalDate.today()
        let day = PrayerDay.of(location, date, settings.calcMethod, settings.asrMethod, settings.highLatitude)
        let t = day.today
        let rows = prayerRows(day, date)
        let ranges: [(Prayer, Int, Int)] = [
            (.fajr, t.fajr, t.dhuhr), (.dhuhr, t.dhuhr, t.asr), (.asr, t.asr, t.maghrib),
            (.maghrib, t.maghrib, t.isha), (.isha, t.isha, day.tomorrow.fajr),
        ]
        let active = ranges.first { nowMillis >= $0.1 && nowMillis < $0.2 }?.0
        let sunrise = day.local(t.sunrise), dhuhr = day.local(t.dhuhr), maghrib = day.local(t.maghrib)
        let forbidden = [
            ForbiddenRow(label: tr("prayerSunrise"), start: time(sunrise), end: time(sunrise.plusMinutes(15)), icon: .twilight),
            ForbiddenRow(label: tr("homeNoon"), start: time(dhuhr.plusMinutes(-10)), end: time(dhuhr), icon: .sunny),
            ForbiddenRow(label: tr("homeSunset"), start: time(maghrib.plusMinutes(-15)), end: time(maghrib), icon: .twilight),
        ]

        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(tr("prayerTimes"))
            ForEach(rows) { row in
                PrayerTimeCard(name: row.name, time: time(row.start), active: row.prayer == active) {
                    nav.push(.notificationEditor(row.id))
                }
            }
            SectionLabel(tr("homeForbiddenSalatTimes"))
            ForEach(forbidden) { row in
                ForbiddenTimeCard(row: row) { onForbidden(row) }
            }
            Spacer().frame(height: 8)
            SectionLabel(tr("suhoor"))
            HStack(spacing: 8) {
                NightCard(label: tr("homeSuhurEnd"), time: time(day.local(t.fajr).plusMinutes(-1)), icon: .twilight)
                NightCard(label: tr("iftar"), time: time(maghrib), icon: .sunny)
                NightCard(label: tr("homeTahajjud"), time: time(day.tahajjudStart), icon: .nightlight)
            }
        }
        .task {
            // Ticks on the minute so the highlighted prayer moves on while the screen is open.
            while !Task.isCancelled {
                let ms = Int(Date().timeIntervalSince1970 * 1000)
                try? await Task.sleep(for: .milliseconds(60_000 - ms % 60_000))
                nowMillis = Int(Date().timeIntervalSince1970 * 1000)
            }
        }
    }
}

private extension PrayerTimesContent {
    private func prayerRows(_ day: PrayerDay, _ date: LocalDate) -> [PrayerRow] {
        let t = day.today
        var rows = [
            PrayerRow(id: "fajr", prayer: .fajr, name: tr("prayerFajr"), start: day.local(t.fajr), icon: .twilight),
            PrayerRow(id: "dhuhr", prayer: .dhuhr, name: tr(date.isFriday ? "prayerJumma" : "prayerDhuhr"), start: day.local(t.dhuhr), icon: .sunny),
            PrayerRow(id: "asr", prayer: .asr, name: tr("prayerAsr"), start: day.local(t.asr), icon: .cloudy),
            PrayerRow(id: "maghrib", prayer: .maghrib, name: tr("prayerMaghrib"), start: day.local(t.maghrib), icon: .twilight),
            PrayerRow(id: "isha", prayer: .isha, name: tr("prayerIsha"), start: day.local(t.isha), icon: .nightlight),
        ]
        // Eid prayer, half an hour after sunrise, from the last days of Ramadan to 1 Shawwal.
        if let hijri = HijriDate.of(date), (hijri.month == 9 && hijri.day >= 29) || (hijri.month == 10 && hijri.day == 1) {
            rows.append(PrayerRow(id: "eid", prayer: .none, name: tr("eidPrayer"), start: day.local(t.sunrise).plusMinutes(30), icon: .mosque))
        }
        return rows
    }
}

private struct SectionLabel: View {
    let text: String
    @Environment(\.palette) private var p

    init(_ text: String) { self.text = text }

    var body: some View { Txt(text, 15, p.title, .semibold).padding(.top, 8) }
}

private struct PrayerTimeCard: View {
    let name: String
    let time: String
    let active: Bool
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Txt(name, 16, active ? p.selectedTitle : p.title, .bold)
                Txt(time, 14, active ? p.selectedSubtitle : p.subtitle, family: .sans, tabular: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Reminders come with notifications (step 6); until then the bell is outlined.
            Icon(.bell, active ? p.selectedTitle : p.title, 20).frame(width: 48, height: 48)
        }
        .padding(.leading, 12)
        .padding(.vertical, 10)
        .card(active ? p.selectedCard : p.card)
        .animation(.easeInOut(duration: Motion.fast), value: active)
        .pressable(action)
    }
}

private struct ForbiddenTimeCard: View {
    let row: ForbiddenRow
    let action: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        HStack(spacing: 12) {
            Icon(row.icon, p.accent, 24)
            VStack(alignment: .leading, spacing: 4) {
                Txt(row.label, 16, p.title, .semibold)
                Txt("\(row.start) – \(row.end)", 14, p.subtitle, family: .sans, tabular: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Icon(.infoCircle, p.title, 20).frame(width: 48, height: 48)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .card(p.card)
        .pressable(action)
    }
}

private struct NightCard: View {
    let label: String
    let time: String
    let icon: Glyph
    @Environment(\.palette) private var p

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Icon(icon, p.accent, 23)
            Spacer().frame(height: 12)
            Txt(label, 12, p.subtitle, lines: 1)
            Spacer().frame(height: 4)
            Txt(time, 14, p.title, .bold, family: .sans, lines: 1, tabular: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.top, 12)
        .padding(.bottom, 11)
        .card(p.card, radius: 14)
    }
}

private struct ForbiddenDialog: View {
    let row: ForbiddenRow
    let dismiss: () -> Void
    @Environment(\.palette) private var p

    var body: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea().onTapGesture(perform: dismiss)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 10) {
                    Icon(row.icon, p.accent, 26)
                    Txt(row.label, 19, p.title, .bold)
                }
                Spacer().frame(height: 16)
                Txt("\(row.start) – \(row.end)", 16, p.title, family: .sans, tabular: true)
                Spacer().frame(height: 12)
                Txt("Avoid voluntary prayer during this interval.", 14, p.subtitle, family: .sans, leading: 14 * 0.35)
                Spacer().frame(height: 20)
                Txt(tr("cancel"), 14, p.accent, .medium)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(p.subtitle.opacity(0.5), lineWidth: 1))
                    .pressable(dismiss)
            }
            .padding(24)
            .card(p.card)
            .padding(.horizontal, 24)
        }
    }
}
