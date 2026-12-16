package com.satechdev.rafeeqapp.screens

import com.satechdev.rafeeqapp.data.shareCounted

import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.border
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.heightIn
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import com.satechdev.rafeeqapp.data.prayer.DayTime
import com.satechdev.rafeeqapp.data.prayer.formatDayTime
import com.satechdev.rafeeqapp.data.prayer.isRamadan
import com.satechdev.rafeeqapp.data.prayer.local
import com.satechdev.rafeeqapp.data.prayer.times
import com.satechdev.rafeeqapp.ui.Sheets
import androidx.compose.animation.SizeTransform
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.shadow
import androidx.compose.animation.core.keyframes
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.rememberInfiniteTransition
import com.satechdev.rafeeqapp.data.quran.DailyAyah
import androidx.compose.animation.scaleIn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.animation.core.Animatable
import com.satechdev.rafeeqapp.data.Analytics
import com.satechdev.rafeeqapp.data.HomeLayout
import androidx.compose.foundation.Canvas
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.LayoutDirection
import com.satechdev.rafeeqapp.data.audio.QuranAudio
import androidx.compose.foundation.layout.navigationBarsPadding
import com.satechdev.rafeeqapp.StatusBar
import androidx.compose.ui.graphics.lerp
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.ui.geometry.Offset
import com.satechdev.rafeeqapp.data.Countdown
import kotlin.math.roundToInt
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.layout.layout
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.animation.shrinkVertically
import androidx.compose.animation.expandVertically
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.graphics.Brush
import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.layout.requiredSize
import android.content.Intent
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.shape.CircleShape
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
import androidx.compose.ui.graphics.Color
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.statusBars
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.BuildConfig
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.Route
import com.satechdev.rafeeqapp.data.AppLanguage
import com.satechdev.rafeeqapp.data.Features
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.prayer.Prayer
import com.satechdev.rafeeqapp.data.prayer.PrayerDay
import com.satechdev.rafeeqapp.data.prayer.formatCountdown
import com.satechdev.rafeeqapp.data.prayer.formatTime
import com.satechdev.rafeeqapp.data.prayer.local
import com.satechdev.rafeeqapp.data.prayer.prayerName
import com.satechdev.rafeeqapp.hero
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.AppIcon
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.SceneArt
import com.satechdev.rafeeqapp.ui.SceneArtwork
import com.satechdev.rafeeqapp.ui.PrayerScene
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.hijriLong
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.delay
import java.time.Duration
import java.time.LocalDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale

private val tabular = TextStyle(fontFeatureSettings = "tnum")

/**
 * The Rafeeq tab, as lib/ui/app_home/home/home_screen.dart. With [previewBigCountdown] it is
 * drawn as a still picture of itself (the countdown tip's choices): big countdown or slim bar
 * as given, leaving the status bar and the tip alone.
 */
@Composable
fun HomeScreen(previewBigCountdown: Boolean? = null) {
    val preview = previewBigCountdown != null
    val big = previewBigCountdown ?: HomeLayout.bigCountdown
    val nav = LocalNavigator.current
    val p = palette
    val language = Settings.language

    // The clock ticks every second, just after the second turns: waking a hair early
    // would show one second twice and then skip the next.
    var now by remember { mutableStateOf(LocalDateTime.now()) }
    LaunchedEffect(Unit) {
        while (true) {
            delay(1015 - System.currentTimeMillis() % 1000)
            now = LocalDateTime.now()
        }
    }
    val date = now.toLocalDate()
    val location = Settings.location
    val day = remember(location, date, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude) {
        location?.let { PrayerDay.of(it, date, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude) }
    }
    val hijri = remember(date, Settings.hijriCorrection) { Settings.hijriCorrection.hijri(date) }
    fun time(value: LocalDateTime?) = formatTime(value, Settings.timeFormat, language)

    val scene = PrayerScene.at(now, day)
    val prayerTimes = { nav.push(Route.PrayerTimes) }
    val scope = rememberCoroutineScope()

    // Ramadan and the Eids: the dates once a day, the time left every second.
    // Hidden altogether from Customize Home.
    val upcoming = rememberCountdown(now).takeIf { HomeLayout.countdown }
    // The big banner, unless the person chose the slim bar under the title instead.
    val countdown = if (big) upcoming else null
    // Once: the big countdown can shrink to the slim bar (Settings › Customize Home).
    if (!preview) CountdownTip(showing = countdown != null && nav.stack.last() == Route.Shell && nav.tab == 0)
    val sky = CountdownColors.of(p.dark)

    // The banner folds away as the list scrolls up, and opens again at the top.
    // It folds down to the slim bar's height, and turns into that bar on the way.
    val density = LocalDensity.current
    val bannerPx = with(density) { (CountdownHeight - CountdownStripHeight).toPx() }
    val stripFadePx = with(LocalDensity.current) { 24.dp.toPx() }
    var folded by remember { mutableFloatStateOf(0f) }
    val fold = remember(bannerPx) {
        object : NestedScrollConnection {
            override fun onPreScroll(available: Offset, source: NestedScrollSource): Offset {
                if (available.y >= 0) return Offset.Zero
                val next = (folded - available.y).coerceAtMost(bannerPx)
                val used = next - folded
                folded = next
                return Offset(0f, -used)
            }

            override fun onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource): Offset {
                if (available.y <= 0) return Offset.Zero
                val next = (folded - available.y).coerceAtLeast(0f)
                val used = folded - next
                folded = next
                return Offset(0f, used)
            }
        }
    }

    // While the sky shows, the app bar and status bar take its colour (night or
    // dawn), easing back to the theme as the banner folds away.
    val night by animateFloatAsState(if (countdown != null) 1f - folded / bannerPx else 0f, tween(AppMotion.FAST), label = "night")
    val nightBar = night > .5f
    if (!preview) {
        SideEffect {
            StatusBar.sky = nightBar
            StatusBar.night = nightBar && p.dark
        }
        DisposableEffect(Unit) {
            onDispose {
                StatusBar.sky = false
                StatusBar.night = false
            }
        }
    }

    val statusTop = with(density) { WindowInsets.statusBars.getTop(this).toDp() }
    val skyShown by animateFloatAsState(if (countdown != null) 1f else 0f, tween(AppMotion.FAST), label = "skyShown")
    Box(Modifier.fillMaxSize()) {
    Column(Modifier.fillMaxSize().background(p.background)) {
      // The sky, one piece from the top of the screen down past the countdown, behind the bar and the banner.
      Box {
        if (skyShown > 0f) {
            CountdownSky(statusTop + 56.dp, folded, Modifier.matchParentSize().graphicsLayer { alpha = skyShown * (night * 1.6f).coerceAtMost(1f) })
        }
      Column {
        AppBar(
            tr(R.string.appTitle),
            divider = countdown == null,
            countdown = !big && HomeLayout.countdown,
            countdownTap = !preview,
            background = if (countdown != null) Color.Transparent else p.background,
            content = lerp(p.title, sky.ink, night),
            // Clear of the lantern's string, back to the edge as the sky folds away.
            lead = androidx.compose.ui.unit.lerp(12.dp, LanternLane, skyShown * (night * 1.6f).coerceAtMost(1f)),
        ) {
            // The place shows in the prayer card; until there is one (or the card is hidden), here.
            if (location == null || !HomeLayout.prayerCard) LocationPill(
                location?.city ?: location?.country ?: tr(R.string.locationNotSet),
                ink = lerp(p.title, sky.ink, night),
            ) { showLocationSheet(nav) }
            if (!preview && HomeLayout.searchPlace == "appBar") SearchBarIcon(lerp(p.title, sky.ink, night))
            // Insights: time in the app, listening and reading.
            if (!preview) {
                val insights = tr(R.string.insights)
                Box(
                    Modifier.size(44.dp).pressable({ nav.push(Route.Insights) }, scale = .9f)
                        .semantics { contentDescription = insights },
                    contentAlignment = Alignment.Center,
                ) { AppIcon(Glyph.Insights, lerp(p.title, sky.ink, night), 23.dp) }
            }
            // Clear of the trailing lantern's string while the sky shows.
            Spacer(Modifier.width(androidx.compose.ui.unit.lerp(12.dp, LanternLane, skyShown * (night * 1.6f).coerceAtMost(1f))))
        }
        AnimatedVisibility(countdown != null, enter = expandVertically(tween(AppMotion.PAGE, easing = AppMotion.easeOut)) + fadeIn(), exit = shrinkVertically() + fadeOut()) {
            val shown = remember { mutableStateOf(countdown) }
            if (countdown != null) shown.value = countdown
            shown.value?.let { state ->
                // A tap opens the countdown's sheet: big or slim, and Customize Home.
                Box(Modifier.pressable(if (preview) null else ({ Analytics.event("countdown_sheet_opened"); showCountdownSheet(nav) }))) {
                    CountdownBanner(
                        state,
                        now.second,
                        hijriLong(hijri),
                        gregorianLong(now, language),
                        onDates = if (preview) null else ({ showHijriCorrectionSheet(scope) }),
                        modifier = Modifier
                            .clipToBounds()
                            .layout { measurable, constraints ->
                                val placeable = measurable.measure(constraints)
                                val cut = folded.roundToInt().coerceIn(0, placeable.height)
                                layout(placeable.width, placeable.height - cut) { placeable.place(0, -cut / 2) }
                            }
                            .graphicsLayer { alpha = 1f - (folded / bannerPx) * .8f },
                    )
                    CountdownStripBar(
                        state,
                        Modifier.align(Alignment.BottomCenter).graphicsLayer {
                            alpha = ((folded - (bannerPx - stripFadePx)) / stripFadePx).coerceIn(0f, 1f)
                        },
                    )
                }
            }
        }
      }
      }
        // The ayah of the day's notification (or search) asks for it: the list glides down to it and the card glows for a moment.
        val list = rememberLazyListState()
        val glow = remember { Animatable(0f) }
        var handled by rememberSaveable { mutableIntStateOf(0) }
        LaunchedEffect(DailyAyah.requests) {
            if (preview || DailyAyah.requests == handled || !HomeLayout.dailyAyah) return@LaunchedEffect
            handled = DailyAyah.requests
            delay(350)
            val index = (if (HomeLayout.searchPlace == "field") 1 else 0) + (if (countdown == null) 1 else 0) + (if (HomeLayout.prayerCard && day != null) 1 else 0) + 1 + (if (HomeLayout.today) 1 else 0)
            list.animateScrollToItem(index, -with(density) { 12.dp.roundToPx() })
            glow.animateTo(1f, tween(250, easing = AppMotion.easeOut))
            glow.animateTo(0f, tween(700, delayMillis = 700))
        }
        CenteredList(bottom = TabBottomPadding + if (QuranAudio.state.isVisible) MiniPlayerHeight else 0.dp, modifier = if (countdown != null) Modifier.nestedScroll(fold) else Modifier, state = list) {
            // Search as a bar, when chosen in Settings, heads the list.
            if (!preview && HomeLayout.searchPlace == "field") item(key = "search") { HomeSearchField(Modifier.padding(bottom = 12.dp)) }
            // The day's dates head the list, unless the big countdown carries them.
            if (countdown == null) item(key = "dates") { TodayDates(hijriLong(hijri), now, language) { if (!preview) showHijriCorrectionSheet(scope) } }
            if (HomeLayout.prayerCard && day != null) item(key = "focus") {
                Spacer(Modifier.height(16.dp))
                // Fajr, sunrise and the other four, each in its place all day: the one in its time
                // is lit until the next comes, Isha's until the next Fajr.
                val six = listOf(DayTime.Fajr, DayTime.Sunrise, DayTime.Dhuhr, DayTime.Asr, DayTime.Maghrib, DayTime.Isha)
                val all = day.times(ramadan = false)
                val at = six.map { kind -> all.first { it.time == kind }.start }
                val current = at.indexOfLast { !it.isAfter(now) }.takeIf { it >= 0 } ?: (six.size - 1)
                val next = at.indexOfFirst { it.isAfter(now) }.takeIf { it >= 0 }
                val nextAt = next?.let { at[it] } ?: day.tomorrow.fajr.local()
                val nextKind = next?.let { six[it] } ?: DayTime.Fajr
                val friday = date.dayOfWeek == java.time.DayOfWeek.FRIDAY
                PrayerDayCard(
                    nextPrayer = tr(nextKind.label(friday)),
                    countdown = formatCountdown(Duration.between(now, nextAt)),
                    prayers = six.indices.map { TimelineItem(tr(six[it].label(friday)), time(at[it]), it == current) },
                    position = dayPosition(now, at),
                    scene = scene,
                    intro = !preview,
                    place = location?.city?.takeIf { it.isNotBlank() } ?: location?.country ?: tr(R.string.locationNotSet),
                    onPlace = { if (!preview) showLocationSheet(nav) },
                    onClick = prayerTimes,
                    // Edge to edge: out past the list's side margins.
                    modifier = Modifier.layout { measurable, constraints ->
                        val extra = 24.dp.roundToPx()
                        val width = constraints.maxWidth + extra
                        val placeable = measurable.measure(constraints.copy(minWidth = width, maxWidth = width))
                        layout(constraints.maxWidth, placeable.height) { placeable.place(-extra / 2, 0) }
                    },
                )
            }
            item(key = "explore") {
                Spacer(Modifier.height(24.dp))
                SectionTitle(tr(R.string.homeExplore))
                Spacer(Modifier.height(12.dp))
                ExploreGrid()
            }
            if (HomeLayout.today) item(key = "today") {
                Spacer(Modifier.height(24.dp))
                SectionTitle(tr(R.string.homeToday))
                Spacer(Modifier.height(12.dp))
                val friday = date.dayOfWeek == java.time.DayOfWeek.FRIDAY
                val rows = day?.times(isRamadan(date))?.filter { HomeLayout.showsOnToday(it.time) }.orEmpty()
                TodayTimes(
                    rows.map { Triple(it.time.icon, tr(it.time.label(friday)), formatDayTime(it, Settings.timeFormat, language)) },
                    prayerTimes,
                ) { showTodayMenu(nav) }
            }
            if (HomeLayout.dailyAyah) item(key = "ayah") {
                Spacer(Modifier.height(24.dp))
                SectionTitle(tr(R.string.dailyAyah))
                Spacer(Modifier.height(12.dp))
                DailyAyahCard(date, glow.value)
            }
            if (HomeLayout.share) item(key = "share") {
                Spacer(Modifier.height(24.dp))
                SectionTitle(tr(R.string.homeShareRafeeq))
                Spacer(Modifier.height(12.dp))
                SharingCard()
            }
        }
    }
    // Search everything: above the bottom bar (and the mini player when it shows).
    if (!preview && HomeLayout.searchPlace == "floating") SearchFab(
        Modifier
            .align(if (language.rtl) Alignment.BottomStart else Alignment.BottomEnd)
            .navigationBarsPadding()
            .padding(end = 16.dp, start = 16.dp, bottom = if (QuranAudio.state.isVisible) 156.dp else 84.dp),
    )
    }
}

/** The location in the home and prayer times app bars: a clear pill with a light outline. */
@Composable
internal fun LocationPill(label: String, ink: Color? = null, onClick: () -> Unit) {
    val p = palette
    val fg = ink ?: p.title
    Row(
        Modifier
            .heightIn(min = 44.dp)
            .pressable(onClick, scale = .95f)
            // Its old size, with no fill: a light outline in the text's colour shows the pill on any sky.
            .wrapContentHeight()
            .clip(RoundedCornerShape(32.dp))
            .border(1.dp, fg.copy(alpha = .28f), RoundedCornerShape(32.dp))
            .padding(start = 10.dp, top = 6.dp, end = 10.dp, bottom = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        AppIcon(Glyph.Location, fg, 16.dp)
        Spacer(Modifier.width(4.dp))
        Txt(label, style(13.sp, fg, FontWeight.Medium, family = AppFonts.sans), Modifier.widthIn(max = 145.dp), maxLines = 1)
    }
}

/** "Friday, 11 December 2026", in the app's language. */
@Composable
fun gregorianLong(now: LocalDateTime, language: AppLanguage): String {
    val locale = Locale.forLanguageTag(language.code)
    return "${now.format(DateTimeFormatter.ofPattern("EEEE", locale))}, ${localNumber(now.dayOfMonth)} ${now.format(DateTimeFormatter.ofPattern("LLLL", locale))} ${localNumber(now.year)}"
}

@Composable
private fun TodayDates(hijri: String, now: LocalDateTime, language: AppLanguage, onHijri: () -> Unit) {
    val p = palette
    val locale = Locale.forLanguageTag(language.code)
    val gregorian = "${localNumber(now.dayOfMonth)} ${now.format(DateTimeFormatter.ofPattern("LLLL", locale))}, ${localNumber(now.year)}"
    val weekday = now.format(DateTimeFormatter.ofPattern("EEEE", locale))
    Column {
        // A tap on the Hijri date: its correction.
        Txt(hijri, style(16.sp, p.title, FontWeight.SemiBold), Modifier.pressable(onHijri, scale = .96f))
        Spacer(Modifier.height(2.dp))
        Txt(gregorian, style(14.sp, p.subtitle))
        Spacer(Modifier.height(2.dp))
        Txt(weekday, style(14.sp, p.subtitle))
    }
}

/** Where [now] sits on the line of the day's times: 0 at the first, by time in between; outside them, at the last (Isha's until Fajr). */
private fun dayPosition(now: LocalDateTime, times: List<LocalDateTime>): Float {
    if (times.isEmpty()) return 0f
    if (now < times.first() || now >= times.last()) return (times.size - 1).toFloat()
    for (i in 0 until times.size - 1) {
        if (now < times[i + 1]) {
            val span = Duration.between(times[i], times[i + 1]).toMillis().toFloat()
            return i + if (span > 0) Duration.between(times[i], now).toMillis() / span else 0f
        }
    }
    return (times.size - 1).toFloat()
}

/**
 * The day's prayers on a sky drawn for the time of day, no photo: the time left until the
 * next prayer at the top, its seconds rolling, then the sun's path across the day with Fajr,
 * sunrise and the four other prayers on it, the sun (or the moon, below the horizon) where
 * now is, and the six names and times, the one in its time clear and the rest softer.
 * Edge to edge, square-cornered.
 */
@Composable
private fun PrayerDayCard(
    nextPrayer: String,
    countdown: String,
    prayers: List<TimelineItem>,
    position: Float,
    scene: PrayerScene,
    intro: Boolean,
    place: String,
    onPlace: () -> Unit,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    val sky = DaySky.of(palette.dark)
    // The first time Home shows after the app opens (not on coming back to the tab), the sun
    // sets off from Fajr and travels the day to now.
    val reveal = remember { Animatable(if (intro && !HomeIntro.played) 0f else 1f) }
    val still = reducedMotion()
    LaunchedEffect(Unit) {
        if (reveal.value >= 1f) return@LaunchedEffect
        HomeIntro.played = true
        if (still) reveal.snapTo(1f) else { delay(150); reveal.animateTo(1f, tween(1700, easing = AppMotion.drawer)) }
    }
    val fade = tween<Color>(1600, easing = AppMotion.easeOut)
    val top by animateColorAsState(sky.top, fade, label = "skyTop")
    val bottom by animateColorAsState(sky.bottom, fade, label = "skyBottom")
    val ink by animateColorAsState(sky.ink, fade, label = "ink")
    Box(
        modifier
            .fillMaxWidth()
            .height(184.dp)
            .hero("prayer-focus")
            .pressable(onClick, scale = .99f)
            .background(Brush.verticalGradient(listOf(top, bottom))),
    ) {
        Column(Modifier.fillMaxSize().padding(top = 12.dp, bottom = 10.dp)) {
            Row(Modifier.padding(horizontal = 16.dp), verticalAlignment = Alignment.Top) {
                Column(Modifier.weight(1f)) {
                    RollingLabel(nextPrayer) {
                        Txt(tr(R.string.timeUntilPrayer, it), style(13.sp, ink.copy(alpha = .85f), FontWeight.Medium), maxLines = 1)
                    }
                    // The seconds roll, as in the Ramadan countdown.
                    RollingText(countdown, style(28.sp, ink, FontWeight.SemiBold).merge(tabular).copy(letterSpacing = 1.sp), still)
                }
                // Where the times are for; a tap changes it.
                val change = tr(R.string.location)
                Row(
                    Modifier.padding(start = 12.dp).widthIn(max = 150.dp).clip(RoundedCornerShape(50))
                        .pressable(onPlace, scale = .94f)
                        .semantics { contentDescription = "$change: $place" }
                        .padding(horizontal = 8.dp, vertical = 4.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    AppIcon(Glyph.Location, ink.copy(alpha = .8f), 14.dp)
                    Spacer(Modifier.width(4.dp))
                    Txt(place, style(12.sp, ink.copy(alpha = .8f), FontWeight.Medium), maxLines = 1)
                }
            }
            SunPath(prayers.size, position, reveal.value, ink, top, Modifier.weight(1f).fillMaxWidth())
            Row(Modifier.fillMaxWidth().padding(horizontal = 6.dp)) {
                prayers.forEach { prayer ->
                    val active = prayer.active
                    val alpha by animateFloatAsState(if (active) 1f else .6f, tween(AppMotion.PAGE), label = "lit")
                    Column(Modifier.weight(1f).graphicsLayer { this.alpha = alpha }, horizontalAlignment = Alignment.CenterHorizontally) {
                        Txt(prayer.label, style(11.sp, ink, if (active) FontWeight.Bold else FontWeight.Medium, align = TextAlign.Center), maxLines = 1, autoSize = true)
                        Spacer(Modifier.height(2.dp))
                        Txt(
                            prayer.time,
                            style(12.sp, ink, if (active) FontWeight.Bold else FontWeight.SemiBold, align = TextAlign.Center).merge(tabular),
                            maxLines = 1,
                            autoSize = true,
                        )
                    }
                }
            }
        }
    }
}

/**
 * The card's sky, by the app's theme rather than the time of day: the clear day sky in light,
 * the night sky in dark, so it always sits with the screen around it. The sun and moon still
 * move with the time.
 */
private class DaySky(val top: Color, val bottom: Color, val night: Boolean) {
    val ink: Color get() = if (night) Color.White else Color(0xFF0B0D0E)

    companion object {
        fun of(dark: Boolean) = when {
            // The Quran app's royal blue.
            BuildConfig.QURAN && dark -> DaySky(Color(0xFF0A1745), Color(0xFF1E3A8A), night = true)
            BuildConfig.QURAN -> DaySky(Color(0xFFA9C2F3), Color(0xFFEAF0FD), night = false)
            dark -> DaySky(Color(0xFF0A1430), Color(0xFF1F2D57), night = true)
            else -> DaySky(Color(0xFFA6D6F5), Color(0xFFE8F6FD), night = false)
        }
    }
}

/** Each time's height over the horizon, Fajr, sunrise, then Dhuhr to Isha, as a share of the arc's height. */
private val sunHeights = floatArrayOf(-.14f, 0f, 1f, .58f, 0f, -.3f)

/**
 * The sun's path over the day: low at Fajr, highest at Dhuhr, down to the horizon at
 * Maghrib and under it by Isha. The five prayers are dots on it, above their columns; the
 * path is solid up to now and dashed after, with the sun (or the moon, under the horizon)
 * glowing where now is. Drawn left to right and mirrored by hand in Urdu.
 */
@Composable
private fun SunPath(count: Int, position: Float, reveal: Float, ink: Color, sky: Color, modifier: Modifier) {
    val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
    val moved by animateFloatAsState(position.coerceIn(0f, (count - 1).toFloat()), tween(AppMotion.PAGE, easing = AppMotion.easeOut), label = "sun")
    val reached = moved * reveal
    Canvas(modifier) {
        val inset = 6.dp.toPx()
        val column = (size.width - inset * 2) / count
        val horizon = size.height * .68f
        val lift = size.height * .56f
        fun point(i: Int): Offset {
            val k = i.coerceIn(0, count - 1)
            val ltr = inset + column / 2 + column * k
            return Offset(if (rtl) size.width - ltr else ltr, horizon - sunHeights[k] * lift)
        }
        // A smooth curve through the five points (Catmull-Rom).
        fun along(at: Float): Offset {
            val s = at.coerceIn(0f, (count - 1).toFloat())
            val i = minOf(s.toInt(), count - 2)
            val t = s - i
            val p0 = point(i - 1); val p1 = point(i); val p2 = point(i + 1); val p3 = point(i + 2)
            fun c(a: Float, b: Float, c: Float, d: Float) =
                .5f * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
            return Offset(c(p0.x, p1.x, p2.x, p3.x), c(p0.y, p1.y, p2.y, p3.y))
        }
        fun curve(from: Float, to: Float) = Path().apply {
            if (to <= from) return@apply
            val start = along(from)
            moveTo(start.x, start.y)
            var s = from
            while (s < to) {
                s = minOf(s + .04f, to)
                val at = along(s)
                lineTo(at.x, at.y)
            }
        }
        val sun = along(reached)
        val up = sun.y < horizon
        // The glow the sun or moon throws on the sky.
        val glow = 50.dp.toPx()
        drawCircle(
            Brush.radialGradient(listOf((if (up) Color(0xFFFFD27A) else Color.White).copy(alpha = if (up) .55f else .22f), Color.Transparent), sun, glow),
            glow,
            sun,
        )
        // The land under the horizon, a shade darker.
        drawRect(
            Brush.verticalGradient(listOf(ink.copy(alpha = .10f), ink.copy(alpha = .02f)), startY = horizon, endY = size.height),
            topLeft = Offset(0f, horizon),
            size = Size(size.width, size.height - horizon),
        )
        drawLine(ink.copy(alpha = .22f), Offset(0f, horizon), Offset(size.width, horizon), 1.dp.toPx())
        drawPath(
            curve(reached, (count - 1).toFloat()),
            ink.copy(alpha = .35f),
            style = Stroke(1.2.dp.toPx(), cap = StrokeCap.Round, pathEffect = PathEffect.dashPathEffect(floatArrayOf(3.dp.toPx(), 5.dp.toPx()))),
        )
        drawPath(curve(0f, reached), ink.copy(alpha = .9f), style = Stroke(1.8.dp.toPx(), cap = StrokeCap.Round))
        for (i in 0 until count) {
            // A dot fades as the sun or moon comes near it, and back as it moves on.
            val near = (kotlin.math.abs(reached - i) / .35f).coerceAtMost(1f)
            val base = if (i <= reached + .001f) 1f else .4f
            drawCircle(ink.copy(alpha = base * (.2f + .8f * near)), 2.6.dp.toPx(), point(i))
        }
        if (up) {
            // The sun, warm and bright.
            drawCircle(Color(0xFFFFB648).copy(alpha = .35f), 12.dp.toPx(), sun)
            drawCircle(Brush.radialGradient(listOf(Color(0xFFFFF4C9), Color(0xFFFFB648)), sun, 8.dp.toPx()), 8.dp.toPx(), sun)
        } else {
            // A crescent: pale and glowing on the night sky, slate on the day sky so it shows.
            val night = ink == Color.White
            val r = 6.5.dp.toPx()
            if (night) drawCircle(Color.White.copy(alpha = .25f), r + 4.dp.toPx(), sun)
            val crescent = Path().apply {
                op(
                    Path().apply { addOval(Rect(sun, r)) },
                    Path().apply { addOval(Rect(sun + Offset(4.dp.toPx() * if (rtl) -1 else 1, -2.5.dp.toPx()), r)) },
                    androidx.compose.ui.graphics.PathOperation.Difference,
                )
            }
            drawPath(crescent, if (night) Color(0xFFF3F0E4) else Color(0xFF4F5F80))
        }
    }
}

/** Rolls [value] up into place when it changes. */
@Composable
private fun RollingLabel(value: String, content: @Composable (String) -> Unit) {
    val still = reducedMotion()
    AnimatedContent(
        value,
        transitionSpec = {
            if (still) fadeIn(tween(0)) togetherWith fadeOut(tween(0))
            else (slideInVertically(tween(AppMotion.PAGE, easing = AppMotion.easeOut)) { it / 2 } + fadeIn()) togetherWith
                (slideOutVertically(tween(AppMotion.FAST)) { -it / 2 } + fadeOut(tween(AppMotion.FAST)))
        },
        label = "roll",
    ) { content(it) }
}

/** One of Explore's items: its id (the same as the iOS app's), title and icon. */
class ExploreEntry(val id: String, val label: Int, val icon: Glyph)

/** Explore's items, in order. Customize Home lists the same ones. */
fun exploreCatalog(): List<ExploreEntry> = listOfNotNull(
    ExploreEntry("quran", R.string.quran, Glyph.QuranSolid),
    ExploreEntry("prayerTimes", R.string.prayerTimes, Glyph.Mosque),
    ExploreEntry("dailyPrayerLabel", R.string.dailyPrayerLabel, Glyph.MenuBookRounded),
    ExploreEntry("qibla", R.string.qibla, Glyph.KaabaSolid),
    ExploreEntry("homeCalendar", R.string.homeCalendar, Glyph.IslamicCalendar),
    ExploreEntry("homeAllahsNames", R.string.homeAllahsNames, Glyph.AllahSolid),
    // Hidden until the list is verified; switched on from Remote Config (data/Features.kt).
    if (Features.asmaUnNabi) ExploreEntry("homeProphetsNames", R.string.homeProphetsNames, Glyph.MuhammadSolid) else null,
    ExploreEntry("homeAyahPicture", R.string.homeAyahPicture, Glyph.PhotoOnRectangle),
    ExploreEntry("sixteenLineQuran", R.string.sixteenLineQuran, Glyph.QuranBookSolid),
)

private class ExploreItem(val label: String, val icon: Glyph, val onClick: () -> Unit)

@Composable
private fun ExploreGrid() {
    val nav = LocalNavigator.current
    fun open(id: String) = when (id) {
        "quran" -> nav.tab = 1
        "prayerTimes" -> nav.push(Route.PrayerTimes)
        "dailyPrayerLabel" -> nav.push(Route.Namaz())
        "qibla" -> nav.tab = 2
        "homeCalendar" -> nav.push(Route.HijriCalendar)
        "homeAllahsNames" -> nav.push(Route.AsmaList(nabi = false))
        "homeProphetsNames" -> nav.push(Route.AsmaList(nabi = true))
        "homeAyahPicture" -> nav.push(Route.AyahPicture())
        else -> nav.push(Route.SixteenLine)
    }
    val items = exploreCatalog().filter { HomeLayout.shows(it.id) }.map { entry -> ExploreItem(tr(entry.label), entry.icon) { open(entry.id) } }
    BoxWithConstraints {
        val ratio = if (maxWidth < 360.dp) 1.2f else 1.18f
        Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
            items.chunked(3).forEach { row ->
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    row.forEach { ExploreCard(it, Modifier.weight(1f).aspectRatio(ratio)) }
                    repeat(3 - row.size) { Spacer(Modifier.weight(1f)) }
                }
            }
        }
    }
}

@Composable
private fun ExploreCard(item: ExploreItem, modifier: Modifier) {
    val p = palette
    Box(modifier.pressable(item.onClick, scale = .95f)) {
        Box(Modifier.fillMaxSize().clip(RoundedCornerShape(12.dp)).background(p.card).padding(10.dp)) {
            Txt(
                item.label,
                style(13.sp, p.title, FontWeight.Medium, lineHeight = 1.15f),
                Modifier.align(Alignment.TopStart),
                maxLines = 2,
            )
            AppIcon(item.icon, p.highlight, 36.dp, Modifier.align(Alignment.BottomEnd))
        }
    }
}

private class TimelineItem(val label: String, val time: String, val active: Boolean)

/**
 * The day's times at a glance, one row each in one card, a hairline between them: a tap opens
 * Prayer Times, a long press [onHold] (Customize Today). A span's time (07:15 – 07:30 AM)
 * shrinks a little before it would wrap.
 */
@Composable
private fun TodayTimes(rows: List<Triple<Glyph, String, String>>, onClick: () -> Unit, onHold: () -> Unit) {
    val p = palette
    val haptic = LocalHapticFeedback.current
    val source = remember { MutableInteractionSource() }
    val pressed by source.collectIsPressedAsState()
    val still = reducedMotion()
    val scale by animateFloatAsState(if (pressed && !still) .98f else 1f, tween(if (pressed) AppMotion.PRESS else AppMotion.RELEASE, easing = AppMotion.easeOut), label = "press")
    Column(
        Modifier
            .fillMaxWidth()
            .graphicsLayer { scaleX = scale; scaleY = scale }
            .combinedClickable(
                interactionSource = source,
                indication = null,
                onLongClick = {
                    haptic.performHapticFeedback(HapticFeedbackType.LongPress)
                    onHold()
                },
                onClick = onClick,
            )
            .clip(RoundedCornerShape(12.dp))
            .background(p.card),
    ) {
        rows.forEachIndexed { i, (icon, label, at) ->
            if (i > 0) Box(Modifier.fillMaxWidth().height(1.dp).background(p.divider))
            Row(Modifier.fillMaxWidth().heightIn(min = 46.dp).padding(horizontal = 14.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                AppIcon(icon, p.accent, 20.dp)
                Spacer(Modifier.width(12.dp))
                Txt(label, style(15.sp, p.title, FontWeight.Medium), Modifier.weight(1f), maxLines = 1, autoSize = true)
                Spacer(Modifier.width(8.dp))
                Txt(at, style(15.sp, p.title, FontWeight.SemiBold).merge(tabular), maxLines = 1, autoSize = true)
            }
        }
    }
}

/** Today's long press: customize what it lists, open Prayer Times, or cancel. */
private fun showTodayMenu(nav: com.satechdev.rafeeqapp.Navigator) = Sheets.show {
    val p = palette
    Txt(tr(R.string.homeToday), style(20.sp, p.title, FontWeight.Bold, align = TextAlign.Center), Modifier.fillMaxWidth())
    Spacer(Modifier.height(18.dp))
    Pill(tr(R.string.todayMenuEdit), filled = true, icon = Glyph.Tune) {
        Sheets.close()
        nav.push(Route.CustomizeToday)
    }
    Spacer(Modifier.height(8.dp))
    Pill(tr(R.string.todayMenuOpen), filled = false, icon = Glyph.Mosque) {
        Sheets.close()
        nav.push(Route.PrayerTimes)
    }
    Spacer(Modifier.height(8.dp))
    Pill(tr(R.string.cancel), filled = false) { Sheets.close() }
}

@Composable
private fun SharingCard() {
    val p = palette
    val context = LocalContext.current
    val hadith = tr(R.string.homeHadithText)
    val source = tr(R.string.homeHadithSource)
    val shareLabel = tr(R.string.shareThisApp)
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(p.card).padding(10.dp)) {
        Txt(tr(R.string.homeAdFreeMessage), style(17.sp, p.accent, FontWeight.SemiBold, lineHeight = 1.4f))
        Spacer(Modifier.height(12.dp))
        Txt(hadith, style(16.sp, p.title, lineHeight = 1.55f))
        Spacer(Modifier.height(12.dp))
        Txt(source, style(12.sp, p.subtitle))
        Spacer(Modifier.height(14.dp))
        ShareButton(tr(R.string.homeShareNow)) {
            val text = "$hadith\n\n$source\n\n$shareLabel: https://play.google.com/store/apps/details?id=com.satechdev.rafeeqapp"
            val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
            context.shareCounted(send, com.satechdev.rafeeqapp.data.ShareKind.App)
        }
    }
}

/**
 * The share button, the most inviting on Home: taller, with the share icon, a soft glow under it
 * and a light shine sweeping across now and then; it springs back from a press.
 */
@Composable
private fun ShareButton(label: String, onClick: () -> Unit) {
    val p = palette
    val still = reducedMotion()
    val shine by rememberInfiniteTransition(label = "share").animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(keyframes {
            durationMillis = 4200
            0f at 0
            0f at 2600
            1f at 3500 using AppMotion.easeOut
            1f at 4200
        }),
        label = "shine",
    )
    val shape = RoundedCornerShape(14.dp)
    Row(
        Modifier
            .fillMaxWidth()
            .height(50.dp)
            .pressable(onClick, scale = .95f)
            .shadow(10.dp, shape, ambientColor = p.accent, spotColor = p.accent)
            .clip(shape)
            .background(Brush.horizontalGradient(listOf(p.accent, lerp(p.accent, Color.White, .18f), p.accent)))
            .drawWithContent {
                drawContent()
                if (!still) {
                    // A slanted band of light crossing from one end to the other.
                    val band = size.width * .35f
                    val x = -band + (size.width + band * 2) * shine
                    drawRect(
                        Brush.linearGradient(
                            listOf(Color.Transparent, Color.White.copy(alpha = .35f), Color.Transparent),
                            start = Offset(x - band / 2, 0f),
                            end = Offset(x + band / 2, size.height),
                        ),
                    )
                }
            },
        horizontalArrangement = Arrangement.Center,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        AppIcon(Glyph.Share, p.checkForeground, 20.dp)
        Spacer(Modifier.width(8.dp))
        Txt(label, style(16.sp, p.checkForeground, FontWeight.Bold))
    }
}
