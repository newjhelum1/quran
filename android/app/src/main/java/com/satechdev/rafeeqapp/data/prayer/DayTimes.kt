package com.satechdev.rafeeqapp.data.prayer

import androidx.annotation.StringRes
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.AppLanguage
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.ui.Glyph
import java.time.LocalDate
import java.time.LocalDateTime

/**
 * A time of the day, in the order the day runs: Suhoor (in Ramadan), the five prayers with
 * sunrise, noon and sunset between them (each a short span), Iftar (in Ramadan) and Tahajjud.
 * Home's Today, Customize Today and Prayer Times list them; the iOS app's DayTime.
 */
enum class DayTime(val notifKey: NotifKey) {
    Suhoor(NotifKey.Suhoor), Fajr(NotifKey.Fajr), Sunrise(NotifKey.Sunrise), Noon(NotifKey.Noon), Dhuhr(NotifKey.Dhuhr),
    Asr(NotifKey.Asr), Sunset(NotifKey.Sunset), Iftar(NotifKey.Iftar), Maghrib(NotifKey.Maghrib), Isha(NotifKey.Isha),
    Tahajjud(NotifKey.Tahajjud);

    /** The same id as the iOS app's. */
    val id get() = name.replaceFirstChar(Char::lowercase)

    val isPrayer get() = this in listOf(Fajr, Dhuhr, Asr, Maghrib, Isha)
    val ramadanOnly get() = this == Suhoor || this == Iftar

    /** Its name; Dhuhr is Jumma on a Friday. */
    @StringRes
    fun label(friday: Boolean = false): Int = when (this) {
        Suhoor -> R.string.homeSuhurEnd
        Fajr -> R.string.prayerFajr
        Sunrise -> R.string.prayerSunrise
        Noon -> R.string.homeNoon
        Dhuhr -> if (friday) R.string.prayerJumma else R.string.prayerDhuhr
        Asr -> R.string.prayerAsr
        Sunset -> R.string.homeSunset
        Iftar -> R.string.iftar
        Maghrib -> R.string.prayerMaghrib
        Isha -> R.string.prayerIsha
        Tahajjud -> R.string.homeTahajjud
    }

    /** What it is, under its switch in Customize Today. */
    @get:StringRes
    val subtitle: Int?
        get() = when (this) {
            Sunrise -> R.string.todaySunriseSubtitle
            Noon -> R.string.todayNoonSubtitle
            Sunset -> R.string.todaySunsetSubtitle
            Tahajjud -> R.string.todayTahajjudSubtitle
            Suhoor, Iftar -> R.string.todayRamadanSubtitle
            else -> null
        }

    val icon: Glyph
        get() = when (this) {
            Fajr, Sunrise, Sunset, Maghrib, Suhoor -> Glyph.Twilight
            Noon, Dhuhr, Iftar -> Glyph.Sunny
            Asr -> Glyph.Cloudy
            Isha, Tahajjud -> Glyph.Nightlight
        }

    /** On Today unless turned off: the prayers (always), sunrise, and Suhoor and Iftar (in Ramadan). */
    val onTodayByDefault get() = isPrayer || this == Sunrise || ramadanOnly
}

/** One time of the day: when it starts, and for a span (sunrise, noon, sunset, Tahajjud) when it ends. */
class DayTimeEntry(val time: DayTime, val start: LocalDateTime, val end: LocalDateTime? = null)

/**
 * The day's times in order. Sunrise lasts 15 minutes, noon is the 10 before Dhuhr and sunset
 * the 15 before Maghrib; Tahajjud runs from its start to the next Fajr; Suhoor ends a minute
 * before Fajr and Iftar is at Maghrib, in Ramadan only.
 */
fun PrayerDay.times(ramadan: Boolean): List<DayTimeEntry> {
    val t = today
    val sunrise = t.sunrise.local()
    val dhuhr = t.dhuhr.local()
    val maghrib = t.maghrib.local()
    return buildList {
        if (ramadan) add(DayTimeEntry(DayTime.Suhoor, t.fajr.local().minusMinutes(1)))
        add(DayTimeEntry(DayTime.Fajr, t.fajr.local()))
        add(DayTimeEntry(DayTime.Sunrise, sunrise, sunrise.plusMinutes(15)))
        add(DayTimeEntry(DayTime.Noon, dhuhr.minusMinutes(10), dhuhr))
        add(DayTimeEntry(DayTime.Dhuhr, dhuhr))
        add(DayTimeEntry(DayTime.Asr, t.asr.local()))
        add(DayTimeEntry(DayTime.Sunset, maghrib.minusMinutes(15), maghrib))
        if (ramadan) add(DayTimeEntry(DayTime.Iftar, maghrib))
        add(DayTimeEntry(DayTime.Maghrib, maghrib))
        add(DayTimeEntry(DayTime.Isha, t.isha.local()))
        add(DayTimeEntry(DayTime.Tahajjud, tahajjudStart, tomorrow.fajr.local()))
    }
}

/** Whether [date] falls in Ramadan, by the Hijri calendar with the person's correction. */
fun isRamadan(date: LocalDate) = Settings.hijriCorrection.hijri(date).month == 9

/** "07:15 – 07:30 AM": AM or PM once when both ends share it. */
fun formatTimeRange(start: LocalDateTime, end: LocalDateTime, format: TimeFormat, language: AppLanguage): String {
    val a = formatTime(start, format, TIME_LTR)
    val b = formatTime(end, format, TIME_LTR)
    val sa = a.lastIndexOf(' ')
    val sb = b.lastIndexOf(' ')
    val value = if (sa > 0 && sb > 0 && a.substring(sa) == b.substring(sb)) "${a.substring(0, sa)} – $b" else "$a – $b"
    return if (language.rtl) "⁦$value⁩" else value
}

/** A day time as Today and Prayer Times show it: one time, or a span. */
fun formatDayTime(entry: DayTimeEntry, format: TimeFormat, language: AppLanguage) =
    entry.end?.let { formatTimeRange(entry.start, it, format, language) } ?: formatTime(entry.start, format, language)

/** Any left-to-right language, for formatting a part without its isolation marks. */
private val TIME_LTR = AppLanguage.English
