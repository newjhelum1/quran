package com.satechdev.rafeeqapp.data.quran

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.satechdev.rafeeqapp.data.AppLanguage
import com.satechdev.rafeeqapp.data.prayer.Reminders
import java.time.LocalDate

/**
 * The ayah of the day, on Home and in the 9 AM notification: the same one all day, and the
 * same on Android and iOS. Its meaning comes from the translations that ship in the app (Asad
 * in English, Jalandhry in Urdu), so it shows offline. The notification can be turned off in
 * Settings › Notifications.
 */
object DailyAyah {
    /** The ayahs in each surah, 1 to 114. */
    private val COUNTS = intArrayOf(
        7, 286, 200, 176, 120, 165, 206, 75, 129, 109, 123, 111, 43, 52, 99, 128, 111, 110, 98, 135,
        112, 78, 118, 64, 77, 227, 93, 88, 69, 60, 34, 30, 73, 54, 45, 83, 182, 88, 75, 85,
        54, 53, 89, 59, 37, 35, 38, 29, 18, 45, 60, 49, 62, 55, 78, 96, 29, 22, 24, 13,
        14, 11, 11, 18, 12, 12, 30, 52, 52, 44, 28, 28, 20, 56, 40, 31, 50, 40, 46, 42,
        29, 19, 36, 25, 22, 17, 19, 26, 30, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11,
        11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6,
    )

    /** The hour the notification comes, every morning. */
    const val HOUR = 9

    /** An ayah: its place in the whole Quran (0 to 6235), its surah and its number in the surah. */
    data class Pick(val index: Int, val surah: Int, val ayah: Int)

    /**
     * The ayahs the days go through: well-known ones whose meaning stands on its own (comfort,
     * duas, guidance), surah:ayah. Kept the same as the iOS app's.
     */
    private val AYAHS = (
        "2:152 2:153 2:155 2:156 2:186 2:201 2:255 2:256 2:261 2:263 2:274 2:277 2:286 3:8 3:26 3:31 " +
        "3:92 3:103 3:133 3:134 3:139 3:159 3:160 3:185 3:191 3:200 4:28 4:36 4:58 4:86 4:110 4:135 " +
        "4:147 5:8 6:59 6:103 6:162 6:163 7:23 7:31 7:55 7:56 7:180 7:199 7:205 8:46 9:51 9:129 10:57 " +
        "10:62 11:6 11:114 11:115 12:86 12:87 12:92 13:28 14:7 14:41 15:49 15:98 16:18 16:90 16:97 " +
        "16:125 16:127 16:128 17:23 17:24 17:36 17:37 17:53 17:80 17:82 18:10 18:46 20:114 21:83 21:87 " +
        "21:107 22:46 23:1 23:115 23:118 24:35 25:63 25:74 26:83 28:24 28:77 29:2 29:45 29:69 30:21 " +
        "31:17 31:18 33:41 33:70 35:15 39:10 39:53 40:60 41:30 41:34 42:40 47:7 49:10 49:11 49:12 49:13 " +
        "50:16 51:56 55:13 55:60 57:4 57:23 59:18 64:11 64:16 65:3 66:8 67:2 76:8 76:9 87:14 89:27 89:28 " +
        "93:3 93:5 94:5 94:6 94:7 94:8"
    ).split(' ').map { ref -> ref.split(':').let { it[0].toInt() to it[1].toInt() } }

    /**
     * The ayah for [date]: each day steps 37 along the list, which shares no factor with its
     * length, so every one comes round before any comes again, and next to each other they look random.
     */
    fun of(date: LocalDate): Pick {
        val (surah, ayah) = AYAHS[Math.floorMod(date.toEpochDay() * 37 + 11, AYAHS.size.toLong()).toInt()]
        return Pick(COUNTS.take(surah - 1).sum() + ayah - 1, surah, ayah)
    }

    /** The edition the meaning is shown in: Jalandhry in Urdu, Asad in English. */
    fun edition(language: AppLanguage) = if (language == AppLanguage.Urdu) "ur.jalandhry" else "en.asad"

    /** The meaning of [pick] in [language], or null if it could not be read. */
    suspend fun text(context: Context, pick: Pick, language: AppLanguage): String? =
        Editions.bundled(context, edition(language))?.getOrNull(pick.index)?.trim()

    /** The same, read at once, for the notifications scheduled off the main thread. */
    fun textNow(context: Context, pick: Pick, language: AppLanguage): String? = runCatching {
        context.assets.open("search/${edition(language)}.txt").bufferedReader().useLines { lines ->
            lines.filter { it.isNotEmpty() }.elementAtOrNull(pick.index)?.trim()
        }
    }.getOrNull()

    // ---------- The notification's switch ----------

    private const val PREFS = "daily_ayah"
    private const val NOTIFY = "notify"

    /** Whether the 9 AM notification comes (on until turned off). */
    var notify by mutableStateOf(true); private set

    fun init(context: Context) {
        notify = prefs(context).getBoolean(NOTIFY, true)
    }

    /** As [notify], for the scheduler, which can run before the app has started. */
    fun notifyOn(context: Context) = prefs(context).getBoolean(NOTIFY, true)

    fun setNotify(context: Context, on: Boolean) {
        notify = on
        prefs(context).edit().putBoolean(NOTIFY, on).apply()
        Thread { Reminders.schedule(context.applicationContext, force = true) }.start()
    }

    private fun prefs(context: Context) = context.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    // ---------- Opening it from the notification ----------

    /** The extra a notification's tap carries to open the app at Home's ayah. */
    const val OPEN_EXTRA = "open"
    const val OPEN_VALUE = "dailyAyah"

    /** Goes up each time a notification's tap asks for Home's ayah; Home scrolls to it. */
    var requests by mutableIntStateOf(0); private set

    fun request() { requests++ }
}
