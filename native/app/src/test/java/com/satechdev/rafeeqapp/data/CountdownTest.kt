package com.satechdev.rafeeqapp.data

import com.satechdev.rafeeqapp.data.hijri.HijriCorrection
import com.satechdev.rafeeqapp.data.hijri.HijriDate
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.LocalDate
import java.time.LocalDateTime

class CountdownTest {
    private val maghrib = { d: LocalDate -> d.atTime(18, 0) }
    private fun state(now: LocalDateTime, config: String = "", correction: HijriCorrection = HijriCorrection.None) =
        Countdown.at(now, Countdown.occasions(now.toLocalDate(), correction, config, maghrib))

    private val ramadan = HijriDate.toGregorian(1448, 9, 1)
    private val fitr = HijriDate.toGregorian(1448, 10, 1)
    private val adha = HijriDate.toGregorian(1448, 12, 10)

    @Test
    fun ramadanCountsDownToMaghribTheEveningBefore() {
        val now = ramadan.minusDays(10).atTime(18, 0)
        val s = state(now)!!
        assertEquals(Countdown.Kind.Ramadan, s.occasion.kind)
        assertEquals(java.time.Duration.ofDays(9), s.left)
    }

    @Test
    fun greetsThroughTheDayThenHides() {
        assertTrue(state(ramadan.minusDays(1).atTime(19, 0))!!.greeting)
        assertTrue(state(ramadan.atTime(23, 0))!!.greeting)
        assertNull(state(ramadan.plusDays(1).atTime(12, 0)))
    }

    @Test
    fun eidsShowAWeekBefore() {
        assertNull(state(fitr.minusDays(9).atTime(12, 0)))
        assertEquals(Countdown.Kind.EidUlFitr, state(fitr.minusDays(5).atTime(12, 0))!!.occasion.kind)
        assertNull(state(adha.minusDays(9).atTime(12, 0)))
        assertEquals(Countdown.Kind.EidUlAdha, state(adha.minusDays(3).atTime(12, 0))!!.occasion.kind)
    }

    @Test
    fun remoteConfigCanHideShiftAndWiden() {
        val now = ramadan.minusDays(10).atTime(12, 0)
        assertNull(state(now, """{"ramadan":{"enabled":false}}"""))
        assertNull(state(now, """{"enabled":false}"""))
        assertNull(state(ramadan.minusDays(100).atTime(12, 0)))
        assertEquals(Countdown.Kind.Ramadan, state(ramadan.minusDays(100).atTime(12, 0), """{"ramadan":{"show_days":120}}""")!!.occasion.kind)
        val shifted = state(now, """{"ramadan":{"shift_days":1}}""")!!
        assertEquals(ramadan.plusDays(1), shifted.occasion.day)
        assertEquals(Countdown.Kind.Ramadan, state(now, "not json")!!.occasion.kind)
    }
}
