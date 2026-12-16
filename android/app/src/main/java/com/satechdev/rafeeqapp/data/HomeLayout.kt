package com.satechdev.rafeeqapp.data

import android.content.Context
import android.content.SharedPreferences
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.satechdev.rafeeqapp.data.prayer.DayTime

/**
 * What Home shows, as the person set it in Settings › Customize Home: the big Ramadan and
 * Eid countdown or the slim bar, the prayer card, the Explore items one by one (at least
 * [MIN_EXPLORE] stay), Today, the ayah of the day and the share card. The dates at the
 * top always show. Everything is on until turned off. Same keys as the iOS app.
 */
object HomeLayout {
    /** The fewest Explore items Home keeps. */
    const val MIN_EXPLORE = 3

    private lateinit var prefs: SharedPreferences

    private val state = mutableStateMapOf<String, Boolean>()
    private fun flag(key: String) = state[key] ?: true
    private fun save(key: String, on: Boolean) { state[key] = on; prefs.edit().putBoolean(key, on).apply() }

    /** Off: no banner, the slim countdown bar sits under the title instead. */
    var bigCountdown: Boolean get() = flag("bigCountdown"); set(on) = save("bigCountdown", on)
    /** The Ramadan and Eid countdown at all: off hides it on Home and under every other screen's bar. */
    var countdown: Boolean get() = flag("countdown"); set(on) = save("countdown", on)
    var prayerCard: Boolean get() = flag("prayerCard"); set(on) = save("prayerCard", on)
    var today: Boolean get() = flag("today"); set(on) = save("today", on)
    var dailyAyah: Boolean get() = flag("dailyAyah"); set(on) = save("dailyAyah", on)
    var share: Boolean get() = flag("share"); set(on) = save("share", on)

    /** The bottom bar shows its icons only, no names (Settings › Bottom bar); names by default. */
    var tabIconsOnly: Boolean get() = state["tabIconsOnly"] ?: false; set(on) = save("tabIconsOnly", on)

    /**
     * Where Home's search is (Settings › Search button): "floating" (the round button),
     * "appBar" (an icon in the top bar) or "field" (a search bar at the top of Home).
     */
    private var place by mutableStateOf("floating")
    var searchPlace: String get() = place; set(value) { place = value; prefs.edit().putString("searchPlace", value).apply() }

    /** The Explore items turned off, by id. */
    var hiddenExplore by mutableStateOf(emptySet<String>()); private set

    /** Today's times turned on or off in Customize Today, by DayTime id; the rest keep their default. */
    private val todayTimes = mutableStateMapOf<String, Boolean>()

    fun init(context: Context) {
        prefs = context.applicationContext.getSharedPreferences("home_layout", Context.MODE_PRIVATE)
        for (key in listOf("bigCountdown", "countdown", "prayerCard", "today", "dailyAyah", "share")) state[key] = prefs.getBoolean(key, true)
        state["tabIconsOnly"] = prefs.getBoolean("tabIconsOnly", false)
        place = prefs.getString("searchPlace", null) ?: "floating"
        hiddenExplore = prefs.getStringSet("hiddenExplore", emptySet())?.toSet() ?: emptySet()
        for (time in DayTime.entries) {
            val key = "today.${time.id}"
            if (prefs.contains(key)) todayTimes[time.id] = prefs.getBoolean(key, time.onTodayByDefault)
        }
    }

    /** Whether Today lists [time]: the five prayers always do. */
    fun showsOnToday(time: DayTime) = time.isPrayer || (todayTimes[time.id] ?: time.onTodayByDefault)

    fun setOnToday(time: DayTime, on: Boolean) {
        if (time.isPrayer) return
        todayTimes[time.id] = on
        prefs.edit().putBoolean("today.${time.id}", on).apply()
    }

    fun shows(explore: String) = explore !in hiddenExplore

    /** Shows or hides an Explore item; false when hiding it would leave fewer than [MIN_EXPLORE] of [available]. */
    fun setExplore(id: String, on: Boolean, available: List<String>): Boolean {
        if (!on && available.count(::shows) <= MIN_EXPLORE) return false
        hiddenExplore = if (on) hiddenExplore - id else hiddenExplore + id
        prefs.edit().putStringSet("hiddenExplore", hiddenExplore).apply()
        return true
    }
}
