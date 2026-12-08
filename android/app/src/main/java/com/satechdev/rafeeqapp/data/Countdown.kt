package com.satechdev.rafeeqapp.data

import com.satechdev.rafeeqapp.data.hijri.HijriCorrection
import com.satechdev.rafeeqapp.data.hijri.HijriDate
import org.json.JSONObject
import java.time.Duration
import java.time.LocalDate
import java.time.LocalDateTime

/**
 * The Home countdown to Ramadan and the two Eids.
 *
 * Each occasion starts at Maghrib the evening before its Hijri day (the
 * Islamic day begins at sunset). The banner appears [Occasion.showDays] before
 * that, counts down, then greets ("Ramadan Mubarak", "Eid Mubarak") until the
 * end of the day itself, and hides. Dates follow the app's Umm al-Qura
 * calendar and the user's Hijri correction.
 *
 * Everything is on by default, and Remote Config key `home_countdown` can
 * change it without an update (Features.homeCountdown, cached for offline):
 *
 * ```json
 * {
 *   "enabled": true,
 *   "ramadan":     { "enabled": true, "show_days": 90, "shift_days": 0 },
 *   "eid_ul_fitr": { "enabled": true, "show_days": 7,  "shift_days": 0 },
 *   "eid_ul_adha": { "enabled": true, "show_days": 7,  "shift_days": 0 }
 * }
 * ```
 *
 * `shift_days` moves an occasion by whole days, for when the moon is sighted
 * a day earlier or later than the calendar. Any missing or broken field
 * keeps its default.
 */
object Countdown {
    enum class Kind(val key: String, val month: Int, val day: Int, val showDays: Long) {
        Ramadan("ramadan", 9, 1, 90),
        EidUlFitr("eid_ul_fitr", 10, 1, 7),
        EidUlAdha("eid_ul_adha", 12, 10, 7),
    }

    /** One occasion: when the banner appears, when the countdown ends, and the day it greets. */
    data class Occasion(val kind: Kind, val showFrom: LocalDateTime, val start: LocalDateTime, val day: LocalDate) {
        /** The greeting lasts until the end of the day itself. */
        val greetUntil: LocalDateTime get() = day.plusDays(1).atStartOfDay()
    }

    /** What the banner shows at a moment: time left, or the greeting once it has begun. */
    data class State(val occasion: Occasion, val left: Duration?) {
        val greeting get() = left == null
    }

    private data class Rule(val enabled: Boolean, val showDays: Long, val shiftDays: Long)

    /**
     * The occasions near [today] (this Hijri year's and next), worked out once
     * a day. [maghrib] gives a day's Maghrib (from the prayer times, or a
     * fallback without a location).
     */
    fun occasions(today: LocalDate, correction: HijriCorrection, config: String, maghrib: (LocalDate) -> LocalDateTime): List<Occasion> {
        val json = runCatching { JSONObject(config.ifBlank { "{}" }) }.getOrDefault(JSONObject())
        if (!json.optBoolean("enabled", true)) return emptyList()
        val year = correction.hijri(today).year
        return Kind.entries.flatMap { kind ->
            val rule = rule(json.optJSONObject(kind.key), kind)
            if (!rule.enabled) emptyList() else listOf(year, year + 1).mapNotNull { occasion(kind, it, rule, correction, maghrib) }
        }
    }

    /** What the banner shows at [now], or null when nothing is near. */
    fun at(now: LocalDateTime, occasions: List<Occasion>): State? = occasions
        .filter { !now.isBefore(it.showFrom) && now.isBefore(it.greetUntil) }
        .minByOrNull { it.start }
        ?.let { State(it, if (now.isBefore(it.start)) Duration.between(now, it.start) else null) }

    private fun rule(json: JSONObject?, kind: Kind) = Rule(
        enabled = json?.optBoolean("enabled", true) ?: true,
        showDays = (json?.optLong("show_days", kind.showDays) ?: kind.showDays).coerceIn(0, 400),
        shiftDays = (json?.optLong("shift_days", 0) ?: 0).coerceIn(-5, 5),
    )

    private fun occasion(kind: Kind, hijriYear: Int, rule: Rule, correction: HijriCorrection, maghrib: (LocalDate) -> LocalDateTime): Occasion? {
        // The user's correction moves the Hijri date forward by its days, so the
        // Gregorian day of a Hijri date moves back by the same amount.
        val day = runCatching { HijriDate.toGregorian(hijriYear, kind.month, kind.day) }.getOrNull()
            ?.minusDays(correction.days)?.plusDays(rule.shiftDays) ?: return null
        val start = maghrib(day.minusDays(1))
        return Occasion(kind, start.minusDays(rule.showDays), start, day)
    }
}
