package com.satechdev.rafeeqapp.data

import android.content.Context
import android.content.SharedPreferences
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.satechdev.rafeeqapp.data.audio.QuranAudio
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import org.json.JSONObject
import java.time.LocalDate
import java.time.temporal.ChronoUnit

/** What Insights measures over time: time in the app, listening to the Quran (open or not), and reading it in the reader. */
enum class InsightMetric(val stored: String) { App("app"), Listening("listening"), Reading("reading") }

/**
 * What the person has done with the app, kept on this device only (never sent anywhere):
 * seconds a day in the app, listening to the Quran (in the background too) and reading it in
 * the reader, the azans that played, the times the app was shared, the pictures shared, and
 * when it was first opened. A tick every few seconds adds to today's totals:
 * - the app, while it is on screen;
 * - listening, while a recitation plays, whatever is on screen;
 * - reading, while the reader is on screen and was scrolled or tapped in the last minute.
 * Kept in the same keys as the iOS app's.
 */
object Insights {
    private const val TICK = 5
    /** Reading stops counting after this long without a scroll or tap. */
    private const val IDLE_MS = 60_000L
    /** Days kept: a little over a year. */
    private const val KEEP = 400

    private var prefs: SharedPreferences? = null
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private var ticker: Job? = null
    private var active = false
    private var reading = false
    private var lastTouch = 0L

    /** Seconds a day, by "yyyy-MM-dd" and then metric. */
    var days by mutableStateOf<Map<String, Map<String, Int>>>(emptyMap())
        private set
    var shares by mutableIntStateOf(0)
        private set
    /** Ayah and name pictures sent or saved from the share sheet. */
    var pictures by mutableIntStateOf(0)
        private set
    var azans by mutableIntStateOf(0)
        private set
    /** When the app was first installed, as epoch milliseconds. */
    var joined = System.currentTimeMillis()
        private set
    /** When Insights began counting: nothing from before it is in the numbers. */
    var started = System.currentTimeMillis()
        private set

    private fun prefs(context: Context): SharedPreferences =
        prefs ?: context.applicationContext.getSharedPreferences("insights", Context.MODE_PRIVATE).also { prefs = it }

    fun init(context: Context) {
        val p = prefs(context)
        started = p.getLong("started", 0L).takeIf { it > 0 } ?: System.currentTimeMillis().also { p.edit().putLong("started", it).apply() }
        joined = p.getLong("joined", 0L).takeIf { it > 0 } ?: runCatching {
            context.packageManager.getPackageInfo(context.packageName, 0).firstInstallTime
        }.getOrDefault(System.currentTimeMillis()).coerceAtMost(System.currentTimeMillis()).also { p.edit().putLong("joined", it).apply() }
        days = parse(p.getString("days", null))
        shares = p.getInt("shares", 0)
        pictures = p.getInt("pictures", 0)
        azans = p.getInt("azans", 0)
        if (ticker == null) {
            ticker = scope.launch {
                while (isActive) {
                    delay(TICK * 1000L)
                    count()
                }
            }
        }
    }

    fun setActive(on: Boolean) { active = on }

    /** The reader came on screen, or went. */
    fun readerShown(on: Boolean) {
        reading = on
        touch()
    }

    /** A scroll or tap in the reader: the person is reading. */
    fun touch() { lastTouch = System.currentTimeMillis() }

    fun countShare(context: Context) {
        shares += 1
        prefs(context).edit().putInt("shares", shares).apply()
    }

    fun countPicture(context: Context) {
        pictures += 1
        prefs(context).edit().putInt("pictures", pictures).apply()
    }

    /** An azan reminder played (from the reminder's receiver, so maybe with the app closed). */
    fun countAzan(context: Context) {
        val p = prefs(context)
        azans = p.getInt("azans", 0) + 1
        p.edit().putInt("azans", azans).apply()
    }

    // ---------- Reading the numbers ----------

    fun seconds(metric: InsightMetric, day: LocalDate): Int = days[key(day)]?.get(metric.stored) ?: 0

    /** The seconds over the [count] days ending [daysAgo] days before today. */
    fun seconds(metric: InsightMetric, count: Int, daysAgo: Int = 0): Int {
        val today = LocalDate.now()
        return (daysAgo until daysAgo + count).sumOf { seconds(metric, today.minusDays(it.toLong())) }
    }

    fun total(metric: InsightMetric): Int = days.values.sumOf { it[metric.stored] ?: 0 }

    /** Whole days since the app was first opened, today included. */
    val daysSinceJoined: Int
        get() {
            val first = java.time.Instant.ofEpochMilli(joined).atZone(java.time.ZoneId.systemDefault()).toLocalDate()
            return (ChronoUnit.DAYS.between(first, LocalDate.now()).toInt() + 1).coerceAtLeast(1)
        }

    val daysActive: Int get() = days.values.count { (it[InsightMetric.App.stored] ?: 0) > 0 }

    /** Days in a row with the app opened, up to today (or yesterday, if not yet today). */
    val streak: Int
        get() {
            var day = LocalDate.now()
            if (seconds(InsightMetric.App, day) == 0) day = day.minusDays(1)
            var run = 0
            while (seconds(InsightMetric.App, day) > 0) {
                run++
                day = day.minusDays(1)
            }
            return run
        }

    // ---------- Counting ----------

    private fun count() {
        val playing = QuranAudio.state.isPlaying
        val reads = active && reading && System.currentTimeMillis() - lastTouch < IDLE_MS
        if (!active && !playing) return
        val key = key(LocalDate.now())
        val today = days[key].orEmpty().toMutableMap()
        if (active) today[InsightMetric.App.stored] = (today[InsightMetric.App.stored] ?: 0) + TICK
        if (playing) today[InsightMetric.Listening.stored] = (today[InsightMetric.Listening.stored] ?: 0) + TICK
        if (reads) today[InsightMetric.Reading.stored] = (today[InsightMetric.Reading.stored] ?: 0) + TICK
        val all = days.toMutableMap()
        all[key] = today
        while (all.size > KEEP) all.remove(all.keys.min())
        days = all
        prefs?.edit()?.putString("days", JSONObject(all.mapValues { JSONObject(it.value) }).toString())?.apply()
    }

    private fun parse(json: String?): Map<String, Map<String, Int>> = runCatching {
        val o = JSONObject(json ?: return emptyMap())
        o.keys().asSequence().associateWith { day ->
            val d = o.getJSONObject(day)
            d.keys().asSequence().associateWith { d.getInt(it) }
        }
    }.getOrDefault(emptyMap())

    private fun key(date: LocalDate) = "%04d-%02d-%02d".format(date.year, date.monthValue, date.dayOfMonth)
}
