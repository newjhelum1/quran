package com.satechdev.rafeeqapp.screens

import androidx.compose.runtime.rememberCoroutineScope

import com.satechdev.rafeeqapp.data.prayer.DayTime
import com.satechdev.rafeeqapp.data.prayer.formatDayTime
import com.satechdev.rafeeqapp.data.prayer.isRamadan
import com.satechdev.rafeeqapp.data.prayer.times

import com.satechdev.rafeeqapp.ui.Reveal
import com.satechdev.rafeeqapp.ui.Sheets
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.animation.core.Animatable
import androidx.compose.foundation.relocation.bringIntoViewRequester
import androidx.compose.foundation.relocation.BringIntoViewRequester
import com.satechdev.rafeeqapp.data.quran.DailyAyah
import android.Manifest
import android.content.Intent
import android.net.Uri
import android.provider.Settings as AndroidSettings
import android.content.pm.PackageManager
import android.os.Build
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.core.content.ContextCompat
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.Route
import com.satechdev.rafeeqapp.data.AppLanguage
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.hijri.HijriDate
import com.satechdev.rafeeqapp.data.prayer.NotifKey
import com.satechdev.rafeeqapp.data.prayer.NotificationTiming
import com.satechdev.rafeeqapp.data.prayer.Prayer
import com.satechdev.rafeeqapp.data.prayer.PrayerDay
import com.satechdev.rafeeqapp.data.prayer.Reminders
import com.satechdev.rafeeqapp.data.prayer.formatTime
import com.satechdev.rafeeqapp.data.prayer.local
import com.satechdev.rafeeqapp.hero
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.AppSwitch
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.delay
import java.time.DayOfWeek
import java.time.LocalDate
import java.time.LocalDateTime

private val tabular = TextStyle(fontFeatureSettings = "tnum")

/**
 * The day's times with their reminders, as the iOS app's PrayerTimesScreen: the five prayers
 * with sunrise, noon and sunset (each a span) between them, Tahajjud, and Suhoor and Iftar in
 * Ramadan, all in one list. A tap opens a time's reminder.
 */
@Composable
fun PrayerTimesScreen() {
    val nav = LocalNavigator.current
    val p = palette
    val location = Settings.location
    Column(Modifier.fillMaxSize().background(p.background)) {
        AppBar(tr(R.string.prayerTimesAndMore), onBack = nav::pop) {
            LocationPill(location?.city?.takeIf { it.isNotBlank() } ?: location?.country ?: tr(R.string.locationNotSet)) { showLocationSheet(nav) }
            Spacer(Modifier.width(12.dp))
        }
        CenteredList(bottom = ScreenBottomPadding) {
            if (location == null) {
                item(key = "no-location") { NoLocation { showLocationSheet(nav) } }
            } else {
                item(key = "content") { PrayerTimesContent() }
            }
        }
    }
}

@Composable
private fun NoLocation(onClick: () -> Unit) {
    val p = palette
    Column(
        Modifier.fillMaxWidth().clip(RoundedCornerShape(16.dp)).background(p.card).padding(20.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        AppIcon(Glyph.LocationOff, p.accent, 38.dp)
        Spacer(Modifier.height(12.dp))
        Txt(tr(R.string.locationRequiredTitle), style(18.sp, p.title, FontWeight.Bold, align = TextAlign.Center))
        Spacer(Modifier.height(8.dp))
        Txt(tr(R.string.locationRequiredDescription), style(14.sp, p.subtitle, lineHeight = 1.4f, align = TextAlign.Center))
        Spacer(Modifier.height(18.dp))
        Row(
            Modifier.fillMaxWidth().height(40.dp).pressable(onClick).clip(RoundedCornerShape(50)).background(p.accent),
            horizontalArrangement = Arrangement.Center,
            verticalAlignment = Alignment.CenterVertically,
        ) {
            AppIcon(Glyph.Location, p.checkForeground, 18.dp)
            Spacer(Modifier.width(8.dp))
            Txt(tr(R.string.grantLocationPermission), style(14.sp, p.checkForeground, FontWeight.Medium))
        }
    }
}

@Composable
private fun PrayerTimesContent() {
    val nav = LocalNavigator.current
    val location = Settings.location ?: return
    val language = Settings.language
    val date = remember { LocalDate.now() }
    // Ticks on the minute so the highlighted time moves on while the screen is open.
    var nowMillis by remember { mutableStateOf(System.currentTimeMillis()) }
    LaunchedEffect(Unit) {
        while (true) {
            delay(60_000 - System.currentTimeMillis() % 60_000)
            nowMillis = System.currentTimeMillis()
        }
    }
    val day = remember(location, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude) {
        PrayerDay.of(location, date, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude)
    }
    val t = day.today
    val now = nowMillis.local()
    val friday = date.dayOfWeek == DayOfWeek.FRIDAY
    // The prayer in its time, until the next (Isha's until tomorrow's Fajr); a span while it lasts.
    val ranges = listOf(
        DayTime.Fajr to (t.fajr to t.dhuhr), DayTime.Dhuhr to (t.dhuhr to t.asr),
        DayTime.Asr to (t.asr to t.maghrib), DayTime.Maghrib to (t.maghrib to t.isha),
        DayTime.Isha to (t.isha to day.tomorrow.fajr),
    )
    val prayer = ranges.firstOrNull { (_, r) -> nowMillis >= r.first && nowMillis < r.second }?.first
    val entries = day.times(isRamadan(date))
    Column {
        entries.forEach { entry ->
            val end = entry.end
            val active = if (end != null) !now.isBefore(entry.start) && now.isBefore(end) else entry.time.isPrayer && entry.time == prayer
            PrayerTimeCard(
                tr(entry.time.label(friday)),
                formatDayTime(entry, Settings.timeFormat, language),
                entry.time.notifKey,
                active,
                if (active && entry.time.isPrayer) Modifier.hero("prayer-focus") else Modifier,
            ) { nav.push(Route.NotificationEditor(entry.time.notifKey)) }
            Spacer(Modifier.height(8.dp))
        }
        // Eid prayer, half an hour after sunrise, from the last days of Ramadan to 1 Shawwal.
        val hijri = Settings.hijriCorrection.hijri(date)
        if ((hijri.month == 9 && hijri.day >= 29) || (hijri.month == 10 && hijri.day == 1)) {
            PrayerTimeCard(
                tr(R.string.eidPrayer),
                formatTime(t.sunrise.local().plusMinutes(30), Settings.timeFormat, language),
                NotifKey.Eid,
                false,
                Modifier,
            ) { nav.push(Route.NotificationEditor(NotifKey.Eid)) }
        }
    }
}


@Composable
private fun PrayerTimeCard(name: String, time: String, key: NotifKey, active: Boolean, modifier: Modifier, onClick: () -> Unit) {
    val p = palette
    val enabled = Settings.notifications.isEnabled(key)
    val card by animateColorAsState(if (active) p.selectedCard else p.card, tween(AppMotion.FAST), label = "card")
    Row(
        modifier.fillMaxWidth().pressable(onClick).clip(RoundedCornerShape(12.dp)).background(card).padding(start = 12.dp, top = 10.dp, bottom = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Column(Modifier.weight(1f)) {
            Txt(name, style(16.sp, if (active) p.selectedTitle else p.title, FontWeight.Bold), maxLines = 1)
            Spacer(Modifier.height(4.dp))
            Txt(time, style(14.sp, if (active) p.selectedSubtitle else p.subtitle, family = AppFonts.sans).merge(tabular), maxLines = 1, autoSize = true)
        }
        Box(Modifier.size(48.dp), contentAlignment = Alignment.Center) {
            AppIcon(if (enabled) Glyph.BellFill else Glyph.Bell, if (active) p.selectedTitle else p.title, 20.dp)
        }
    }
}

@Composable
private fun rememberNotificationToggle(): (NotifKey, Boolean) -> Unit {
    val context = LocalContext.current
    var pending by remember { mutableStateOf<NotifKey?>(null) }
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        pending?.let { if (granted) Settings.setNotificationEnabled(it, true) }
        pending = null
        // As Flutter's requestPermissions: exact alarms are asked for along with notifications (Android 12+).
        if (granted && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !Reminders.canScheduleExact(context)) {
            runCatching {
                context.startActivity(
                    Intent(AndroidSettings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM, Uri.fromParts("package", context.packageName, null)),
                )
            }
        }
    }
    return { key, on ->
        val needsPermission = on && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        if (needsPermission) {
            pending = key
            launcher.launch(Manifest.permission.POST_NOTIFICATIONS)
        } else {
            Settings.setNotificationEnabled(key, on)
        }
    }
}

/** Turns the live prayer notification on or off, asking for notification permission (Android 13+) first. */
@Composable
private fun rememberLiveNotificationToggle(): (Boolean) -> Unit {
    val context = LocalContext.current
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) Settings.setLiveNotification(true)
    }
    return { on ->
        val needsPermission = on && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        if (needsPermission) launcher.launch(Manifest.permission.POST_NOTIFICATIONS) else Settings.setLiveNotification(on)
    }
}

/** Turns the ayah of the day's notification on or off, asking for notification permission (Android 13+) first. */
@Composable
private fun rememberAyahNotificationToggle(): (Boolean) -> Unit {
    val context = LocalContext.current
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) DailyAyah.setNotify(context, true)
    }
    return { on ->
        val needsPermission = on && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        if (needsPermission) launcher.launch(Manifest.permission.POST_NOTIFICATIONS) else DailyAyah.setNotify(context, on)
    }
}

private fun soundTitle(language: AppLanguage) = if (language == AppLanguage.Urdu) "آواز" else "Sound"
internal fun timingTitle(language: AppLanguage) = if (language == AppLanguage.Urdu) "اطلاع کا وقت" else "Notification Time"
internal fun timingLabel(timing: NotificationTiming, language: AppLanguage): String {
    val urdu = language == AppLanguage.Urdu
    if (timing.minutesEarlier == 0) return if (urdu) "وقت پر" else "On time"
    return "${timing.minutesEarlier} ${if (urdu) "منٹ پہلے" else "minutes earlier"}"
}

@Composable
fun NotificationSettingsScreen() {
    val nav = LocalNavigator.current
    val toggle = rememberNotificationToggle()
    val liveToggle = rememberLiveNotificationToggle()
    val ayahToggle = rememberAyahNotificationToggle()
    val language = Settings.language
    val settings = Settings.notifications
    val all = NotifKey.entries.all(settings::isEnabled)
    val scope = rememberCoroutineScope()
    Column(Modifier.fillMaxSize().background(palette.background)) {
        AppBar(tr(R.string.notification), onBack = nav::pop)
        CenteredList(bottom = ScreenBottomPadding) {
            item(key = "all") {
                // Every reminder at once; turning them all off asks first.
                SettingsCard(Glyph.NotificationsActive, tr(R.string.notifAll), tr(R.string.notifAllSubtitle), switch = all) {
                    if (all) {
                        showAllOffSheet { NotifKey.entries.forEach { if (Settings.notifications.isEnabled(it)) toggle(it, false) } }
                    } else {
                        NotifKey.entries.forEach { if (!settings.isEnabled(it)) toggle(it, true) }
                    }
                }
                Spacer(Modifier.height(8.dp))
                SettingsCard(Glyph.Schedule, timingTitle(language), timingLabel(settings.timing, language)) { showNotificationTimingSheet(scope) }
                Spacer(Modifier.height(8.dp))
                SettingsCard(
                    Glyph.AccessTime,
                    tr(R.string.livePrayerNotification),
                    tr(R.string.livePrayerNotificationDescription),
                    switch = Settings.liveNotification,
                ) { liveToggle(!Settings.liveNotification) }
                Spacer(Modifier.height(8.dp))
                SettingsCard(
                    Glyph.QuranSolid,
                    tr(R.string.dailyAyah),
                    tr(R.string.dailyAyahNotificationSubtitle),
                    switch = DailyAyah.notify,
                ) { ayahToggle(!DailyAyah.notify) }
                Spacer(Modifier.height(16.dp))
                Txt(tr(R.string.notifTimesTitle), style(15.sp, palette.title, FontWeight.SemiBold))
                Spacer(Modifier.height(8.dp))
            }
            NotifKey.dayOrder.forEach { key ->
                item(key = key.stored) {
                    NotificationRow(tr(key.label), settings.isEnabled(key), { toggle(key, !settings.isEnabled(key)) }) {
                        nav.push(Route.NotificationEditor(key))
                    }
                    Spacer(Modifier.height(8.dp))
                }
            }
        }
    }
}

/** Asks before every reminder goes off at once. */
private fun showAllOffSheet(turnOff: () -> Unit) = Sheets.show {
    val p = palette
    SheetHeading(Glyph.NotificationsActive, tr(R.string.notifAllOffTitle))
    Txt(tr(R.string.notifAllOffBody), style(15.sp, p.subtitle, lineHeight = if (Settings.language.rtl) 1.9f else 1.4f, align = TextAlign.Center), Modifier.fillMaxWidth())
    Spacer(Modifier.height(20.dp))
    Pill(tr(R.string.notifAllOffConfirm), filled = true) {
        turnOff()
        Sheets.close()
    }
    Spacer(Modifier.height(8.dp))
    Pill(tr(R.string.cancel), filled = false) { Sheets.close() }
}

@Composable
private fun NotificationRow(title: String, enabled: Boolean, onToggle: () -> Unit, onClick: () -> Unit) {
    val p = palette
    Row(
        Modifier.fillMaxWidth().pressable(onClick).clip(RoundedCornerShape(12.dp)).background(p.card).padding(start = 14.dp, top = 12.dp, end = 8.dp, bottom = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        AppIcon(Glyph.Notifications, p.accent, 23.dp)
        Spacer(Modifier.width(12.dp))
        Txt(title, style(15.sp, p.title, FontWeight.SemiBold), Modifier.weight(1f))
        AppSwitch(enabled) { onToggle() }
    }
}

@Composable
fun NotificationEditorScreen(key: NotifKey) {
    val nav = LocalNavigator.current
    val toggle = rememberNotificationToggle()
    val language = Settings.language
    val settings = Settings.notifications
    val scope = rememberCoroutineScope()
    PushedScreen(tr(key.label)) {
        item(key = "enabled") {
            SettingsCard(Glyph.NotificationsActive, tr(R.string.notificationEnabled), tr(R.string.notificationPermissionDescription), switch = settings.isEnabled(key)) {
                toggle(key, !settings.isEnabled(key))
            }
        }
        item(key = "sound") {
            if (key.availableSounds.size > 1) {
                SettingsCard(Glyph.VolumeUp, soundTitle(language), tr(settings.sound(key).label)) { nav.push(Route.NotificationSound(key)) }
            } else {
                // Sunrise, noon and sunset: the default sound, no choice.
                SettingsCard(Glyph.VolumeUp, soundTitle(language), tr(settings.sound(key).label))
                Spacer(Modifier.height(8.dp))
                LockedNote(tr(R.string.notifSunTimeNote))
            }
        }
        item(key = "timing") {
            SettingsCard(Glyph.Schedule, timingTitle(language), timingLabel(settings.timing, language)) { showNotificationTimingSheet(scope) }
        }
    }
}

@Composable
fun NotificationSoundScreen(key: NotifKey) {
    val language = Settings.language
    PushedScreen("${tr(key.label)} · ${soundTitle(language)}") {
        key.availableSounds.forEach { sound ->
            item(key = sound.stored) {
                PickerTile(tr(sound.label), selected = Settings.notifications.sound(key) == sound) { Settings.setNotificationSound(key, sound) }
            }
        }
    }
}

