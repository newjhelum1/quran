package com.satechdev.rafeeqapp.data.prayer

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.res.ColorStateList
import android.content.res.Configuration
import android.content.res.Resources
import android.graphics.drawable.Icon
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import com.satechdev.rafeeqapp.MainActivity
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.AppLanguage
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.hijri.HijriNames
import com.satechdev.rafeeqapp.ui.localDigits
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale
import kotlin.math.roundToInt

/**
 * The ongoing "live prayer" notification: the next prayer with a countdown,
 * the day's arc, the five times, and a button to mute that day's azan.
 *
 * Everything comes from [Settings], so it keeps itself current without the
 * app open: it redraws at each prayer time (exact alarm) and every 15
 * minutes (inexact, non-waking) to move the progress, and whenever
 * [Reminders.schedule] runs (start, settings changes, reboot, the daily refresh).
 */
object LivePrayer {
    const val NOTIFICATION_ID = 7400
    private const val CHANNEL_ID = "rafeeq_live_prayer"
    private const val TICK_MS = 15 * 60 * 1000L

    private const val RC_TRANSITION = 7401
    private const val RC_TICK = 7402
    private const val RC_MUTE = 7403
    private const val RC_UNMUTE = 7404
    private const val RC_OPEN = 7405
    private const val RC_DELETE = 7406

    private const val PREFS = "rafeeq_live_prayer"
    private const val KEY_MUTED_DATE = "muted_date"
    private const val KEY_DISMISSED_UNTIL = "dismissed_until"

    // Rafeeq teal: the app's light accent, and a lighter cut for dark shades.
    private const val ACCENT_LIGHT = 0xFF157E7B.toInt()
    private const val ACCENT_DARK = 0xFF5CC2BC.toInt()

    private val colIds = intArrayOf(R.id.lp_col0, R.id.lp_col1, R.id.lp_col2, R.id.lp_col3, R.id.lp_col4)
    private val nameIds = intArrayOf(R.id.lp_name0, R.id.lp_name1, R.id.lp_name2, R.id.lp_name3, R.id.lp_name4)
    private val timeIds = intArrayOf(R.id.lp_time0, R.id.lp_time1, R.id.lp_time2, R.id.lp_time3, R.id.lp_time4)

    private val dailyKeys = listOf(NotifKey.Fajr, NotifKey.Dhuhr, NotifKey.Asr, NotifKey.Maghrib, NotifKey.Isha)

    // Short month names, so the date fits beside the place.
    private val englishMonths = listOf(
        "Muharram", "Safar", "Rabi I", "Rabi II", "Jumada I", "Jumada II",
        "Rajab", "Sha'ban", "Ramadan", "Shawwal", "Dhul Qa'dah", "Dhul Hijjah",
    )

    /** One of the five prayers on one day; [index] is 0 Fajr .. 4 Isha. */
    private class Slot(val date: LocalDate, val index: Int, val at: Long, val name: String, val time: String, val short: String)

    // ---------- Mute ----------

    /** The day whose azans are muted, if it is today or later. */
    fun mutedDate(context: Context): LocalDate? {
        val stored = prefs(context).getString(KEY_MUTED_DATE, null) ?: return null
        val date = runCatching { LocalDate.parse(stored) }.getOrNull() ?: return null
        return date.takeUnless { it.isBefore(LocalDate.now()) }
    }

    private fun setMuted(context: Context, date: LocalDate?) {
        prefs(context).edit().apply {
            if (date == null) remove(KEY_MUTED_DATE) else putString(KEY_MUTED_DATE, date.toString())
        }.apply()
        // Reminders skip the muted day's azans, and redraw this notification when done.
        Reminders.schedule(context, force = true)
    }

    // ---------- Drawing ----------

    fun render(context: Context) {
        val app = context.applicationContext
        val location = Settings.location
        if (!Settings.liveNotification || location == null) {
            cancel(app)
            return
        }
        val language = Settings.language
        val res = localized(app, language)
        val now = System.currentTimeMillis()
        val today = LocalDate.now()

        val days = (-1L..1L).map { today.plusDays(it) }
        val slots = days.flatMap { date ->
            val times = prayerTimes(location, date, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude)
            listOf(times.fajr, times.dhuhr, times.asr, times.maghrib, times.isha).mapIndexed { i, at ->
                val local = at.local()
                Slot(date, i, at, Reminders.title(dailyKeys[i], language, local), timeText(local, language), shortTime(local))
            }
        }
        val nextIdx = slots.indexOfFirst { it.at > now }
        if (nextIdx <= 0) return
        val next = slots[nextIdx]
        val prev = slots[nextIdx - 1]

        scheduleAlarms(app, next.at, now)
        if (now < prefs(app).getLong(KEY_DISMISSED_UNTIL, 0L)) return

        val progress = ((now - prev.at).toFloat() / (next.at - prev.at)).coerceIn(0f, 1f)
        val night = (app.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES
        val accent = if (night) ACCENT_DARK else ACCENT_LIGHT

        // Between Isha and Fajr the row starts with the Isha just passed, then
        // the coming Fajr..Maghrib; once Fajr passes it is that day's Fajr..Isha.
        val rowDate = next.date
        val nightRow = next.index == 0 && prev.index == 4
        val columns = if (nightRow) {
            listOf(prev) + slots.filter { it.date == rowDate }.take(4)
        } else {
            slots.filter { it.date == rowDate }
        }
        val kinds = columns.map { it.index }.toIntArray()
        val nextCol = columns.indexOf(next)

        val rowIsToday = rowDate == today
        val muted = mutedDate(app) == rowDate
        val title = "${next.name} · ${next.time}"
        val percent = localDigits("${(progress * 100).roundToInt()}%", language)
        val subtitle = if (muted) {
            res.getString(if (rowIsToday) R.string.liveMutedToday else R.string.liveMutedTomorrow) + " · " + percent
        } else {
            res.getString(R.string.liveSince, prev.name, prev.time) + " · " + percent
        }
        val chronoBase = SystemClock.elapsedRealtime() + (next.at - now)

        val small = RemoteViews(app.packageName, R.layout.live_prayer_small).apply {
            setTextViewText(R.id.lp_title, title)
            setChronometer(R.id.lp_countdown, chronoBase, null, true)
            setChronometerCountDown(R.id.lp_countdown, true)
            setTextColor(R.id.lp_countdown, accent)
            setProgressBar(R.id.lp_progress, 1000, (progress * 1000).roundToInt(), false)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                setColorStateList(R.id.lp_progress, "setProgressTintList", ColorStateList.valueOf(accent))
            }
        }

        val dm = app.resources.displayMetrics
        val graphW = (minOf(dm.widthPixels, dm.heightPixels) - 96 * dm.density).toInt().coerceAtLeast(200)
        val graphH = (48 * dm.density).toInt()
        val rowTimes = prayerTimes(location, rowDate, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude)
        val sunriseFraction = (rowTimes.sunrise - rowTimes.fajr).toFloat() / (rowTimes.dhuhr - rowTimes.fajr)
        val graph = LivePrayerGraph.draw(
            graphW, graphH, dm.density, kinds, nextCol, progress, sunriseFraction,
            accent, app.getColor(R.color.live_prayer_neutral),
        )
        val pastText = app.getColor(R.color.live_prayer_past_text)

        val big = RemoteViews(app.packageName, R.layout.live_prayer_big).apply {
            setTextViewText(R.id.lp_location, listOfNotNull(location.city, location.country).filter(String::isNotBlank).joinToString(", "))
            setTextViewText(R.id.lp_hijri, hijriText(rowDate, language))
            setTextColor(R.id.lp_hijri, app.getColor(R.color.live_prayer_gold))
            setTextViewText(R.id.lp_title, title)
            setTextViewText(R.id.lp_subtitle, subtitle)
            setChronometer(R.id.lp_countdown, chronoBase, null, true)
            setChronometerCountDown(R.id.lp_countdown, true)
            setTextColor(R.id.lp_countdown, accent)
            setTextViewText(R.id.lp_remaining, res.getString(R.string.liveRemaining))
            setImageViewBitmap(R.id.lp_graph, graph)
            columns.forEachIndexed { i, slot ->
                setTextViewText(nameIds[i], slot.name)
                setTextViewText(timeIds[i], slot.short)
                when {
                    i == nextCol -> {
                        setInt(colIds[i], "setBackgroundResource", R.drawable.live_prayer_col_highlight)
                        setTextColor(nameIds[i], accent)
                        setTextColor(timeIds[i], accent)
                    }
                    i < nextCol -> {
                        setTextColor(nameIds[i], pastText)
                        setTextColor(timeIds[i], pastText)
                    }
                }
            }
        }

        val manager = app.getSystemService(NotificationManager::class.java)
        createChannel(manager, res)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(app, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(app).setPriority(Notification.PRIORITY_LOW)
        }
        val action = if (muted) {
            Notification.Action.Builder(
                Icon.createWithResource(app, R.drawable.ic_stat_rafeeq),
                res.getString(R.string.liveUnmute),
                receiverIntent(app, LivePrayerReceiver.ACTION_UNMUTE, RC_UNMUTE),
            )
        } else {
            Notification.Action.Builder(
                Icon.createWithResource(app, R.drawable.ic_stat_rafeeq),
                res.getString(if (rowIsToday) R.string.liveMuteToday else R.string.liveMuteTomorrow),
                receiverIntent(app, LivePrayerReceiver.ACTION_MUTE, RC_MUTE, rowDate),
            )
        }
        builder
            .setSmallIcon(R.drawable.ic_stat_rafeeq)
            .setColor(accent)
            .setContentTitle(title)
            .setContentText(subtitle)
            .setCustomContentView(small)
            .setCustomBigContentView(big)
            .setStyle(Notification.DecoratedCustomViewStyle())
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_STATUS)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(openApp(app))
            .setDeleteIntent(receiverIntent(app, LivePrayerReceiver.ACTION_DISMISSED, RC_DELETE))
            .addAction(action.build())
        runCatching { manager.notify(NOTIFICATION_ID, builder.build()) }
    }

    fun cancel(context: Context) {
        context.getSystemService(NotificationManager::class.java).cancel(NOTIFICATION_ID)
        val alarms = context.getSystemService(AlarmManager::class.java)
        alarms.cancel(receiverIntent(context, LivePrayerReceiver.ACTION_REFRESH, RC_TRANSITION))
        alarms.cancel(receiverIntent(context, LivePrayerReceiver.ACTION_REFRESH, RC_TICK))
    }

    /** Swiped away (Android 14+ allows it): stay hidden until the next prayer begins. */
    internal fun onDismissed(context: Context) {
        val location = Settings.location ?: return
        val now = System.currentTimeMillis()
        val next = (0L..1L).flatMap {
            val t = prayerTimes(location, LocalDate.now().plusDays(it), Settings.calcMethod, Settings.asrMethod, Settings.highLatitude)
            listOf(t.fajr, t.dhuhr, t.asr, t.maghrib, t.isha)
        }.filter { it > now }.minOrNull() ?: return
        prefs(context).edit().putLong(KEY_DISMISSED_UNTIL, next).apply()
    }

    internal fun mute(context: Context, date: LocalDate) = setMuted(context, date)
    internal fun unmute(context: Context) = setMuted(context, null)

    // ---------- Helpers ----------

    private fun scheduleAlarms(context: Context, nextAt: Long, now: Long) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val transition = receiverIntent(context, LivePrayerReceiver.ACTION_REFRESH, RC_TRANSITION)
        if (Reminders.canScheduleExact(context)) {
            alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, nextAt, transition)
        } else {
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, nextAt, transition)
        }
        // Moves the progress; does not wake the device, runs when it is next awake.
        alarms.set(AlarmManager.RTC, now + TICK_MS, receiverIntent(context, LivePrayerReceiver.ACTION_REFRESH, RC_TICK))
    }

    private fun createChannel(manager: NotificationManager, res: Resources) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, res.getString(R.string.liveChannelName), NotificationManager.IMPORTANCE_LOW).apply {
                description = res.getString(R.string.liveChannelDescription)
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            },
        )
    }

    /** The app's language, not the phone's, as AppRoot does for the UI. */
    private fun localized(context: Context, language: AppLanguage): Resources {
        val config = Configuration(context.resources.configuration).apply { setLocale(Locale.forLanguageTag(language.code)) }
        return context.createConfigurationContext(config).resources
    }

    private val full12 = DateTimeFormatter.ofPattern("h:mm a", Locale.ENGLISH)
    private val full24 = DateTimeFormatter.ofPattern("HH:mm", Locale.ENGLISH)
    private val short12 = DateTimeFormatter.ofPattern("h:mm", Locale.ENGLISH)

    /** "6:26 PM" or "18:26"; kept left to right inside Urdu text. */
    private fun timeText(time: LocalDateTime, language: AppLanguage): String {
        val value = (if (Settings.timeFormat == TimeFormat.TwelveHour) full12 else full24).format(time)
        // Left-to-right isolate (U+2066 … U+2069), written as code points so the source has no hidden bidi characters.
        return if (language.rtl) "${0x2066.toChar()}$value${0x2069.toChar()}" else value
    }

    /** Under the graph: the time only; the columns are narrow and the prayer says AM or PM. */
    private fun shortTime(time: LocalDateTime): String =
        (if (Settings.timeFormat == TimeFormat.TwelveHour) short12 else full24).format(time)

    private fun hijriText(date: LocalDate, language: AppLanguage): String {
        val h = Settings.hijriCorrection.hijri(date)
        return if (language == AppLanguage.Urdu) {
            localDigits("${h.day} ", language) + HijriNames.urdu[h.month - 1] + localDigits(" ${h.year}", language)
        } else {
            "${h.day} ${englishMonths[h.month - 1]} ${h.year}"
        }
    }

    private fun openApp(context: Context) = PendingIntent.getActivity(
        context, RC_OPEN,
        Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun receiverIntent(context: Context, action: String, requestCode: Int, date: LocalDate? = null): PendingIntent {
        val intent = Intent(context, LivePrayerReceiver::class.java).setAction(action)
        if (date != null) intent.putExtra(LivePrayerReceiver.EXTRA_DATE, date.toString())
        return PendingIntent.getBroadcast(context, requestCode, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}

/** The live notification's alarms and buttons. */
class LivePrayerReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_REFRESH = "com.satechdev.rafeeqapp.LIVE_PRAYER_REFRESH"
        const val ACTION_MUTE = "com.satechdev.rafeeqapp.LIVE_PRAYER_MUTE"
        const val ACTION_UNMUTE = "com.satechdev.rafeeqapp.LIVE_PRAYER_UNMUTE"
        const val ACTION_DISMISSED = "com.satechdev.rafeeqapp.LIVE_PRAYER_DISMISSED"
        const val EXTRA_DATE = "date"
    }

    override fun onReceive(context: Context, intent: Intent) {
        Settings.load(context)
        when (intent.action) {
            ACTION_MUTE -> {
                val date = intent.getStringExtra(EXTRA_DATE)?.let { runCatching { LocalDate.parse(it) }.getOrNull() } ?: LocalDate.now()
                LivePrayer.mute(context, date)
            }
            ACTION_UNMUTE -> LivePrayer.unmute(context)
            ACTION_DISMISSED -> LivePrayer.onDismissed(context)
            else -> LivePrayer.render(context)
        }
    }
}
