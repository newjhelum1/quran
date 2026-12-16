package com.satechdev.rafeeqapp.ui

import com.satechdev.rafeeqapp.data.prayer.PrayerDay
import com.satechdev.rafeeqapp.data.prayer.local
import java.time.LocalDateTime
import java.time.LocalTime

/** The part of the day, which sets the Home prayer card's sky (HomeScreen.kt DaySky). */
enum class PrayerScene {
    Fajr, Sunrise, Dhuhr, Asr, Sunset, Maghrib, Isha;

    companion object {
        /** Sunrise shows for this long after the sun is up, then the day scene. */
        private const val SUNRISE_MINUTES = 30L
        /** Sunset shows for this long before Maghrib. */
        private const val SUNSET_MINUTES = 20L

        /** The scene for [now]: from today's prayer times, or the clock alone without a location. */
        fun at(now: LocalDateTime, day: PrayerDay?): PrayerScene {
            val t = day?.today
            val date = now.toLocalDate()
            fun clock(h: Int, m: Int = 0) = date.atTime(LocalTime.of(h, m))
            val fajr = t?.fajr?.local() ?: clock(4, 30)
            val sunrise = t?.sunrise?.local() ?: clock(6)
            val asr = t?.asr?.local() ?: clock(15, 30)
            val maghrib = t?.maghrib?.local() ?: clock(18)
            val isha = t?.isha?.local() ?: clock(19, 30)
            return when {
                now.isBefore(fajr) -> Isha
                now.isBefore(sunrise) -> Fajr
                now.isBefore(sunrise.plusMinutes(SUNRISE_MINUTES)) -> Sunrise
                now.isBefore(asr) -> Dhuhr
                now.isBefore(maghrib.minusMinutes(SUNSET_MINUTES)) -> Asr
                now.isBefore(maghrib) -> Sunset
                now.isBefore(isha) -> Maghrib
                else -> Isha
            }
        }
    }
}
