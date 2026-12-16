package com.satechdev.rafeeqapp.data.prayer

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import com.satechdev.rafeeqapp.MainActivity
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.AppLanguage
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.quran.DailyAyah
import org.json.JSONObject
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import kotlin.math.asin
import kotlin.math.cos
import kotlin.math.roundToLong
import kotlin.math.sin
import kotlin.math.sqrt

/**
 * Prayer reminders, as lib/ui/prayer_times/prayer_notification_manager.dart
 * and notification_service.dart: ten days ahead, exact alarms when allowed,
 * the same notification IDs (day × 10 + key) and the same silent and default
 * channels, so the settings people made for those in the Flutter app carry
 * over (the azan channels are new, see createChannels).
 *
 * Beyond Flutter: a daily refresh keeps the ten days topped up even when the
 * app is not opened, and reminders are rebuilt after a reboot, an update and
 * a change of time or time zone.
 */
object Reminders {
    private const val DAYS = 10
    private const val SIGNATURE = "native.last_prayer_times_signature"
    private const val LAST_LOCATION = "native.last_schedule_location"
    private const val FLUTTER_ALARMS_CLEARED = "native.flutter_alarms_cleared"
    private const val REFRESH_ID = 9_999
    private const val EXTRA_TITLE = "title"
    private const val EXTRA_BODY = "body"
    private const val EXTRA_CHANNEL = "channel"
    private const val EXTRA_ID = "id"
    private const val EXTRA_OPEN = "open"

    /** The ayah of the day's place among each day's ten IDs (the Flutter app's nine reminders take 0 to 8). */
    private const val AYAH_SLOT = 9

    /** Noon, sunset and Tahajjud, newer than the Flutter app's nine: their own IDs from here, day × 10 + 0 to 2. */
    private const val NEWER_IDS = 2_000

    private fun reminderId(day: Int, key: NotifKey) =
        if (key.ordinal < AYAH_SLOT) day * 10 + key.ordinal else NEWER_IDS + day * 10 + key.ordinal - AYAH_SLOT
    private const val AYAH_CHANNEL = "daily_ayah"

    /**
     * Reschedules when anything that changes the times has changed since last
     * time (or always, with [force]), then redraws the live notification.
     */
    fun schedule(context: Context, force: Boolean = false) {
        val app = context.applicationContext
        try {
            scheduleReminders(app, force)
        } finally {
            LivePrayer.render(app)
        }
    }

    private fun scheduleReminders(app: Context, force: Boolean) {
        clearFlutterAlarms(app)
        val location = Settings.location
        val prefs = prefs(app)
        val signature = signature(app, location)
        if (!force && prefs.getString(SIGNATURE, null) == signature) return

        cancelAll(app)
        val settings = Settings.notifications
        val permitted = NotificationManagerCompat.from(app).areNotificationsEnabled()
        val ayahs = permitted && DailyAyah.notifyOn(app)
        val prayers = permitted && location != null && NotifKey.entries.any(settings::isEnabled)
        if (!ayahs && !prayers) {
            prefs.edit().putString(SIGNATURE, signature).apply()
            return
        }
        createChannels(app)
        val today = LocalDate.now()
        if (ayahs) scheduleAyahs(app, today)
        if (prayers) schedulePrayers(app, location!!, today)
        // Top the ten days up tomorrow shortly after midnight, even if the app stays closed.
        val refresh = today.plusDays(1).atTime(0, 5).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
        setAlarm(app, refresh, refreshIntent(app))
        prefs.edit().putString(SIGNATURE, signature).apply()
    }

    /** The ayah of the day at 9 AM for the next ten days, its meaning in the app's language. */
    private fun scheduleAyahs(app: Context, today: LocalDate) {
        val now = System.currentTimeMillis()
        val language = Settings.language
        for (day in 0 until DAYS) {
            val date = today.plusDays(day.toLong())
            val at = date.atTime(DailyAyah.HOUR, 0).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli()
            if (at < now) continue
            val pick = DailyAyah.of(date)
            val text = DailyAyah.textNow(app, pick, language) ?: continue
            val urdu = language == AppLanguage.Urdu
            val reference = if (urdu) "قرآن ${urduDigits(pick.surah)}:${urduDigits(pick.ayah)}" else "Quran ${pick.surah}:${pick.ayah}"
            val title = (if (urdu) "آج کی آیت" else "Ayah of the Day") + " · " + reference
            alarm(app, day * 10 + AYAH_SLOT, at, title, text, AYAH_CHANNEL, open = DailyAyah.OPEN_VALUE)
        }
    }

    private fun urduDigits(n: Int) = n.toString().map { '۰' + (it - '0') }.joinToString("")

    private fun schedulePrayers(app: Context, location: UserLocation, today: LocalDate) {
        val settings = Settings.notifications
        // The day muted from the live notification ("Mute Today") gets no azans.
        val muted = LivePrayer.mutedDate(app)
        val now = System.currentTimeMillis()
        for (day in 0 until DAYS) {
            val date = today.plusDays(day.toLong())
            val times = prayerTimes(location, date, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude)
            val next = prayerTimes(location, date.plusDays(1), Settings.calcMethod, Settings.asrMethod, Settings.highLatitude)
            val hijri = Settings.hijriCorrection.hijri(date)
            val ramadan = hijri.month == 9
            fun add(key: NotifKey, at: Long) {
                val time = at - settings.timing.minutesEarlier * 60_000L
                if (time < now || !settings.isEnabled(key)) return
                if (key.isDailyPrayer && time.local().toLocalDate() == muted) return
                val local = time.local()
                alarm(app, reminderId(day, key), time, title(key, Settings.language, local), body(key, Settings.language, location.city, local), channelFor(settings.sound(key), settings.volume(key)))
            }
            if (ramadan) {
                add(NotifKey.Suhoor, times.fajr)
                add(NotifKey.Iftar, times.maghrib)
            }
            add(NotifKey.Fajr, times.fajr)
            add(NotifKey.Sunrise, times.sunrise)
            // Noon as its 10 minutes before Dhuhr begin, sunset as its 15 before Maghrib.
            add(NotifKey.Noon, times.dhuhr - 10 * 60_000L)
            add(NotifKey.Dhuhr, times.dhuhr)
            add(NotifKey.Asr, times.asr)
            add(NotifKey.Sunset, times.maghrib - 15 * 60_000L)
            add(NotifKey.Maghrib, times.maghrib)
            add(NotifKey.Isha, times.isha)
            // Two thirds of the way from Maghrib to the next Fajr, as PrayerDay.tahajjudStart.
            add(NotifKey.Tahajjud, times.maghrib + ((next.fajr - times.maghrib) * 2 / 3.0).roundToLong())
            if ((ramadan && hijri.day >= 29) || (hijri.month == 10 && hijri.day == 1)) {
                add(NotifKey.Eid, times.sunrise + 30 * 60_000L)
            }
        }
    }

    /** Reschedules when the location moved 5 km or more, as Flutter's _handleLocationChange. */
    fun onLocationChanged(context: Context) {
        val location = Settings.location ?: return
        val prefs = prefs(context)
        val last = prefs.getString(LAST_LOCATION, null)?.let { runCatching { JSONObject(it) }.getOrNull() }
        val moved = last == null || distanceKm(last.optDouble("lat"), last.optDouble("lng"), location.latitude, location.longitude) >= 5.0
        prefs.edit().putString(LAST_LOCATION, JSONObject().put("lat", location.latitude).put("lng", location.longitude).toString()).apply()
        if (moved) schedule(context, force = true)
    }

    /** Debug builds only (DebugReminderReceiver): one azan reminder [seconds] from now, to try the channels and sound. */
    fun scheduleTest(context: Context, seconds: Int) {
        createChannels(context)
        val at = System.currentTimeMillis() + seconds * 1000L
        alarm(context, DAYS * 10 - 2, at, "Test · ${title(NotifKey.Maghrib, Settings.language, at.local())}", body(NotifKey.Maghrib, Settings.language, Settings.location?.city, at.local()), channelFor(NotificationSound.Azan, VolumeType.Alarm))
    }

    fun canScheduleExact(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.S || context.getSystemService(AlarmManager::class.java).canScheduleExactAlarms()

    // ---------- Content (prayer_notification_content.dart) ----------

    fun title(key: NotifKey, language: AppLanguage, time: LocalDateTime): String {
        val urdu = language == AppLanguage.Urdu
        return when (key) {
            NotifKey.Suhoor -> if (urdu) "سحری" else "Suhoor"
            NotifKey.Fajr -> if (urdu) "فجر" else "Fajr"
            NotifKey.Sunrise -> if (urdu) "طلوع آفتاب" else "Sunrise"
            NotifKey.Dhuhr -> if (time.dayOfWeek == DayOfWeek.FRIDAY) (if (urdu) "جمعہ" else "Jumma") else (if (urdu) "ظہر" else "Dhuhr")
            NotifKey.Asr -> if (urdu) "عصر" else "Asr"
            NotifKey.Iftar -> if (urdu) "افطار" else "Iftar"
            NotifKey.Maghrib -> if (urdu) "مغرب" else "Maghrib"
            NotifKey.Isha -> if (urdu) "عشاء" else "Isha"
            NotifKey.Eid -> if (urdu) "عید کی نماز" else "Eid Prayer"
            NotifKey.Noon -> if (urdu) "نصف النہار" else "Noon"
            NotifKey.Sunset -> if (urdu) "غروب آفتاب" else "Sunset"
            NotifKey.Tahajjud -> if (urdu) "تہجد" else "Tahajjud"
        }
    }

    /** "It's time for Asr in Islamabad.", or what the sun is doing there; without "in …" when the city is unknown. */
    fun body(key: NotifKey, language: AppLanguage, city: String?, time: LocalDateTime): String {
        val place = city?.trim()?.takeIf(String::isNotEmpty)
        val name = title(key, language, time)
        if (language == AppLanguage.Urdu) {
            val at = place?.let { "$it میں " } ?: ""
            return when (key) {
                NotifKey.Sunrise -> "${at}سورج طلوع ہو رہا ہے۔"
                NotifKey.Noon -> "${at}سورج نصف النہار پر ہے۔"
                NotifKey.Sunset -> "${at}سورج غروب ہو رہا ہے۔"
                NotifKey.Suhoor -> "${at}سحری کا وقت ختم ہو گیا ہے۔"
                else -> "$at$name کا وقت ہو گیا ہے۔"
            }
        }
        val at = place?.let { " in $it" } ?: ""
        return when (key) {
            NotifKey.Sunrise -> "The sun is rising$at."
            NotifKey.Noon -> "The sun is at its height$at."
            NotifKey.Sunset -> "The sun is setting$at."
            NotifKey.Suhoor -> "Suhoor time has ended$at."
            NotifKey.Eid -> "It's time for the Eid prayer$at."
            else -> "It's time for $name$at."
        }
    }

    // ---------- Channels (notification_service.dart) ----------

    private fun channelFor(sound: NotificationSound, volume: VolumeType) = when (sound) {
        NotificationSound.Silent -> "prayer_silent"
        NotificationSound.Default -> "prayer_default"
        NotificationSound.Azan -> if (volume == VolumeType.Alarm) "prayer_azan_alarm" else "prayer_azan_notification"
    }

    internal fun createChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        // The azan by name, not by resource number: the Flutter app's azan channels stored its
        // own APK's number, which can point at another file in this one. A channel's sound
        // cannot change once made, so the azan has new channels and the old ones go.
        manager.deleteNotificationChannel("prayer_custom_azan1_alarm")
        manager.deleteNotificationChannel("prayer_custom_azan1_notif")
        val azan = Uri.parse("android.resource://${context.packageName}/raw/azan1")
        fun channel(id: String, name: String, sound: Uri?, usage: Int?, silent: Boolean) =
            NotificationChannel(id, name, NotificationManager.IMPORTANCE_HIGH).apply {
                description = "Notifications for prayer times"
                if (silent) {
                    setSound(null, null)
                    enableVibration(false)
                } else {
                    enableVibration(true)
                    if (sound != null && usage != null) {
                        setSound(sound, AudioAttributes.Builder().setUsage(usage).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build())
                    }
                }
            }
        // Existing channels (from the Flutter app too) keep their settings; this only adds missing ones.
        manager.createNotificationChannels(
            listOf(
                channel("prayer_silent", "Prayer Times - Silent", null, null, silent = true),
                channel("prayer_default", "Prayer Times - Default", null, null, silent = false),
                channel("prayer_azan_alarm", "Prayer Times - Custom (Alarm Volume)", azan, AudioAttributes.USAGE_ALARM, silent = false),
                channel("prayer_azan_notification", "Prayer Times - Custom (Notification Volume)", azan, AudioAttributes.USAGE_NOTIFICATION, silent = false),
                NotificationChannel(AYAH_CHANNEL, "Ayah of the Day", NotificationManager.IMPORTANCE_DEFAULT).apply {
                    description = "The ayah of the day, every morning"
                },
            ),
        )
    }

    // ---------- Alarms ----------

    private fun alarm(context: Context, id: Int, at: Long, title: String, body: String, channel: String, open: String? = null) {
        val intent = Intent(context, ReminderReceiver::class.java)
            .setAction("com.satechdev.rafeeqapp.REMINDER")
            .putExtra(EXTRA_ID, id)
            .putExtra(EXTRA_TITLE, title)
            .putExtra(EXTRA_BODY, body)
            .putExtra(EXTRA_CHANNEL, channel)
            .putExtra(EXTRA_OPEN, open)
        setAlarm(context, at, PendingIntent.getBroadcast(context, id, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE))
    }

    private fun setAlarm(context: Context, at: Long, operation: PendingIntent) {
        val manager = context.getSystemService(AlarmManager::class.java)
        if (canScheduleExact(context)) {
            manager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, operation)
        } else {
            // Without the exact alarm permission, as Flutter's inexactAllowWhileIdle.
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, operation)
        }
    }

    private fun refreshIntent(context: Context) = PendingIntent.getBroadcast(
        context, REFRESH_ID,
        Intent(context, ReminderReceiver::class.java).setAction("com.satechdev.rafeeqapp.REFRESH"),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    private fun cancelAll(context: Context) {
        val manager = context.getSystemService(AlarmManager::class.java)
        manager.cancel(refreshIntent(context))
        for (id in (0 until DAYS * 10) + (NEWER_IDS until NEWER_IDS + DAYS * 10)) {
            val intent = Intent(context, ReminderReceiver::class.java).setAction("com.satechdev.rafeeqapp.REMINDER")
            PendingIntent.getBroadcast(context, id, intent, PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)?.let {
                manager.cancel(it)
                it.cancel()
            }
        }
    }

    /**
     * The Flutter app's alarms point at its plugin's receiver, which the
     * native app does not have: cancel them once so they never fire into nothing.
     */
    private fun clearFlutterAlarms(context: Context) {
        val prefs = prefs(context)
        if (prefs.getBoolean(FLUTTER_ALARMS_CLEARED, false)) return
        val manager = context.getSystemService(AlarmManager::class.java)
        val receiver = ComponentName(context.packageName, "com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver")
        for (id in 0 until DAYS * 10) {
            val intent = Intent().setComponent(receiver)
            runCatching {
                PendingIntent.getBroadcast(context, id, intent, PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE)
            }.getOrNull()?.let {
                manager.cancel(it)
                it.cancel()
            }
        }
        prefs.edit().putBoolean(FLUTTER_ALARMS_CLEARED, true).apply()
    }

    internal fun show(context: Context, intent: Intent) {
        val id = intent.getIntExtra(EXTRA_ID, 0)
        val title = intent.getStringExtra(EXTRA_TITLE) ?: return
        val body = intent.getStringExtra(EXTRA_BODY).orEmpty()
        val channel = intent.getStringExtra(EXTRA_CHANNEL) ?: "prayer_default"
        createChannels(context)
        // The ayah of the day opens the app at Home's ayah.
        val target = Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        intent.getStringExtra(EXTRA_OPEN)?.let { target.putExtra(DailyAyah.OPEN_EXTRA, it) }
        val open = PendingIntent.getActivity(context, id, target, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val ayah = channel == AYAH_CHANNEL
        val notification = NotificationCompat.Builder(context, channel)
            .setSmallIcon(R.mipmap.ic_launcher_monochrome)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(if (ayah) NotificationCompat.PRIORITY_DEFAULT else NotificationCompat.PRIORITY_HIGH)
            .setCategory(if (ayah) NotificationCompat.CATEGORY_RECOMMENDATION else NotificationCompat.CATEGORY_REMINDER)
            .setContentIntent(open)
            .setAutoCancel(true)
            .build()
        if (NotificationManagerCompat.from(context).areNotificationsEnabled()) {
            runCatching { NotificationManagerCompat.from(context).notify(id, notification) }
            // Insights counts the azans that played.
            if (channel.startsWith("prayer_azan")) com.satechdev.rafeeqapp.data.Insights.countAzan(context)
        }
    }

    // ---------- Helpers ----------

    private fun prefs(context: Context) = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

    /** Location, method, timing, language, today's times and the date: anything that changes what is scheduled. */
    private fun signature(app: Context, location: UserLocation?): String {
        val today = LocalDate.now()
        val times = location?.let { prayerTimes(it, today, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude) }
        val n = Settings.notifications
        return listOf(
            location?.latitude, location?.longitude, Settings.calcMethod.stored, Settings.asrMethod.stored,
            Settings.highLatitude.stored, n.timing.stored, Settings.language.code, Settings.hijriCorrection.stored,
            n.enabled.toString(), n.sounds.toString(), n.volumes.toString(), LivePrayer.mutedDate(app),
            times?.fajr, times?.sunrise, times?.dhuhr, times?.asr, times?.maghrib, times?.isha, today,
            DailyAyah.notifyOn(app),
        ).joinToString("|")
    }

    private fun distanceKm(lat1: Double, lng1: Double, lat2: Double, lng2: Double): Double {
        val r = 6371.0
        val dLat = Math.toRadians(lat2 - lat1)
        val dLng = Math.toRadians(lng2 - lng1)
        val a = sin(dLat / 2) * sin(dLat / 2) + cos(Math.toRadians(lat1)) * cos(Math.toRadians(lat2)) * sin(dLng / 2) * sin(dLng / 2)
        return r * 2 * asin(sqrt(a))
    }
}

/** Shows a reminder, or refreshes the schedule, when an alarm fires. */
class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            "com.satechdev.rafeeqapp.REMINDER" -> Reminders.show(context, intent)
            "com.satechdev.rafeeqapp.REFRESH" -> {
                Settings.load(context)
                Reminders.schedule(context, force = true)
            }
        }
    }
}

/** Rebuilds the reminders after a reboot, an app update, or a change of time or time zone. */
class RescheduleReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Settings.load(context)
        Reminders.schedule(context, force = true)
    }
}
