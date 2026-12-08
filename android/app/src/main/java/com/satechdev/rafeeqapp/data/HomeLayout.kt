package com.satechdev.rafeeqapp.data

import android.content.Context
import android.content.SharedPreferences
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

/**
 * What Home shows, as the person set it in Settings › Customize Home: the big Ramadan and
 * Eid countdown or the slim bar, the prayer card, the Explore items one by one (at least
 * [MIN_EXPLORE] stay), Today, the forbidden salat times and the share card. The dates at the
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
    var prayerCard: Boolean get() = flag("prayerCard"); set(on) = save("prayerCard", on)
    var today: Boolean get() = flag("today"); set(on) = save("today", on)
    var forbidden: Boolean get() = flag("forbidden"); set(on) = save("forbidden", on)
    var share: Boolean get() = flag("share"); set(on) = save("share", on)

    /** The Explore items turned off, by id. */
    var hiddenExplore by mutableStateOf(emptySet<String>()); private set

    fun init(context: Context) {
        prefs = context.applicationContext.getSharedPreferences("home_layout", Context.MODE_PRIVATE)
        for (key in listOf("bigCountdown", "prayerCard", "today", "forbidden", "share")) state[key] = prefs.getBoolean(key, true)
        hiddenExplore = prefs.getStringSet("hiddenExplore", emptySet())?.toSet() ?: emptySet()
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
