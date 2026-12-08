package com.satechdev.rafeeqapp.ui

import org.junit.Assert.assertEquals
import org.junit.Test
import java.time.LocalDateTime

class PrayerSceneTest {
    private fun at(h: Int, m: Int = 0) = PrayerScene.at(LocalDateTime.of(2026, 12, 1, h, m), null)

    @Test
    fun scenesFollowTheDayWithoutALocation() {
        assertEquals(PrayerScene.Isha, at(2))
        assertEquals(PrayerScene.Fajr, at(5))
        assertEquals(PrayerScene.Sunrise, at(6, 10))
        assertEquals(PrayerScene.Dhuhr, at(9))
        assertEquals(PrayerScene.Dhuhr, at(13))
        assertEquals(PrayerScene.Asr, at(16))
        assertEquals(PrayerScene.Sunset, at(17, 50))
        assertEquals(PrayerScene.Maghrib, at(18, 30))
        assertEquals(PrayerScene.Isha, at(21))
    }
}
