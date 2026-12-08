package com.satechdev.rafeeqapp.screens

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
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.LocalNavigator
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
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.SceneArt
import com.satechdev.rafeeqapp.ui.SceneArtwork
import com.satechdev.rafeeqapp.ui.PrayerScene
import com.satechdev.rafeeqapp.ui.PrayerSceneArt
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

    // Ramadan and the Eids: the dates once a day, the time left every second.
    val upcoming = rememberCountdown(now)
    // The big banner, unless the person chose the slim bar under the title instead.
    val countdown = if (big) upcoming else null
    // Once: the big countdown can shrink to the slim bar (Settings › Customize Home).
    if (!preview) CountdownTip(showing = countdown != null && nav.stack.last() == Route.Shell && nav.tab == 0)
    val sky = CountdownColors.of(p.dark)

    // The banner folds away as the list scrolls up, and opens again at the top.
    // It folds down to the slim bar's height, and turns into that bar on the way.
    val bannerPx = with(LocalDensity.current) { (CountdownHeight - CountdownStripHeight).toPx() }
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

    Box(Modifier.fillMaxSize()) {
    Column(Modifier.fillMaxSize().background(p.background)) {
        AppBar(
            tr(R.string.appTitle),
            divider = countdown == null,
            countdown = !big,
            background = lerp(p.background, sky.top, night),
            content = lerp(p.title, sky.ink, night),
        ) {
            LocationPill(
                location?.city ?: location?.country ?: tr(R.string.locationNotSet),
                ink = lerp(p.title, sky.ink, night),
                fill = lerp(p.card.copy(alpha = .7f), if (p.dark) Color.White.copy(alpha = .12f) else sky.ink.copy(alpha = .08f), night),
            ) { nav.push(Route.Location) }
            Spacer(Modifier.width(12.dp))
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
                        Modifier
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
        CenteredList(bottom = TabBottomPadding + if (QuranAudio.state.isVisible) MiniPlayerHeight else 0.dp, modifier = if (countdown != null) Modifier.nestedScroll(fold) else Modifier) {
            item(key = "dates") { TodayDates(hijriLong(hijri), now, language) }
            if (HomeLayout.prayerCard) item(key = "focus") {
                Spacer(Modifier.height(16.dp))
                val (previous, next) = day?.previousAndNext(now) ?: ((Prayer.None to null) to (Prayer.None to null))
                val today = day?.today
                val five = listOf(
                    Triple(R.string.prayerFajr, today?.fajr?.local(), Prayer.Fajr),
                    Triple(R.string.prayerDhuhr, today?.dhuhr?.local(), Prayer.Dhuhr),
                    Triple(R.string.prayerAsr, today?.asr?.local(), Prayer.Asr),
                    Triple(R.string.prayerMaghrib, today?.maghrib?.local(), Prayer.Maghrib),
                    Triple(R.string.prayerIsha, today?.isha?.local(), Prayer.Isha),
                )
                PrayerDayCard(
                    nextPrayer = tr(prayerName(next.first, date)),
                    countdown = formatCountdown(next.second?.let { Duration.between(now, it) }),
                    prayers = five.map { (label, at, prayer) -> TimelineItem(tr(label), time(at), prayer == previous.first) },
                    position = dayPosition(now, five.map { it.second }),
                    progress = day?.progress(now) ?: 0f,
                    scene = scene,
                    onClick = prayerTimes,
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
                val today = day?.today
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    TimeCard(Glyph.Twilight, tr(R.string.homeSuhurEnd), time(today?.fajr?.local()?.minusMinutes(1)), prayerTimes)
                    TimeCard(Glyph.Sunny, tr(R.string.iftar), time(today?.maghrib?.local()), prayerTimes)
                    TimeCard(Glyph.Nightlight, tr(R.string.homeTahajjud), time(day?.tahajjudStart), prayerTimes)
                }
            }
            if (HomeLayout.forbidden) item(key = "forbidden") {
                Spacer(Modifier.height(24.dp))
                SectionTitle(tr(R.string.homeForbiddenSalatTimes))
                Spacer(Modifier.height(12.dp))
                val today = day?.today
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    ForbiddenCard(tr(R.string.prayerSunrise), time(today?.sunrise?.local()), time(today?.sunrise?.local()?.plusMinutes(15)), SceneArt.Sunrise, prayerTimes)
                    ForbiddenCard(tr(R.string.homeNoon), time(today?.dhuhr?.local()?.minusMinutes(10)), time(today?.dhuhr?.local()), SceneArt.Noon, prayerTimes)
                    ForbiddenCard(tr(R.string.homeSunset), time(today?.maghrib?.local()?.minusMinutes(15)), time(today?.maghrib?.local()), SceneArt.Sunset, prayerTimes)
                }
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
    if (!preview) SearchFab(
        Modifier
            .align(if (language.rtl) Alignment.BottomStart else Alignment.BottomEnd)
            .navigationBarsPadding()
            .padding(end = 16.dp, start = 16.dp, bottom = if (QuranAudio.state.isVisible) 156.dp else 84.dp),
    )
    }
}

/** The location chip in the home and prayer times app bars. */
@Composable
internal fun LocationPill(label: String, ink: Color? = null, fill: Color? = null, onClick: () -> Unit) {
    val p = palette
    val fg = ink ?: p.title
    Row(
        Modifier
            .pressable(onClick)
            .clip(RoundedCornerShape(32.dp))
            .background(fill ?: p.card.copy(alpha = .7f))
            .padding(start = 10.dp, top = 6.dp, end = 10.dp, bottom = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        AppIcon(Glyph.Location, fg, 16.dp)
        Spacer(Modifier.width(4.dp))
        Txt(label, style(13.sp, fg, FontWeight.Medium, family = AppFonts.sans), Modifier.widthIn(max = 145.dp), maxLines = 1)
    }
}

@Composable
private fun TodayDates(hijri: String, now: LocalDateTime, language: AppLanguage) {
    val p = palette
    val locale = Locale.forLanguageTag(language.code)
    val gregorian = "${localNumber(now.dayOfMonth)} ${now.format(DateTimeFormatter.ofPattern("LLLL", locale))}, ${localNumber(now.year)}"
    val weekday = now.format(DateTimeFormatter.ofPattern("EEEE", locale))
    Column {
        Txt(hijri, style(16.sp, p.title, FontWeight.SemiBold))
        Spacer(Modifier.height(2.dp))
        Txt(gregorian, style(14.sp, p.subtitle))
        Spacer(Modifier.height(2.dp))
        Txt(weekday, style(14.sp, p.subtitle))
    }
}

/** Where [now] sits on the line of the five prayers: 0 at Fajr, 4 at Isha, in between by time. */
private fun dayPosition(now: LocalDateTime, times: List<LocalDateTime?>): Float {
    val at = times.filterNotNull()
    if (at.size != 5) return 0f
    if (now < at[0]) return 0f
    for (i in 0 until 4) {
        if (now < at[i + 1]) {
            val span = Duration.between(at[i], at[i + 1]).toMillis().toFloat()
            return i + if (span > 0) Duration.between(at[i], now).toMillis() / span else 0f
        }
    }
    return 4f
}

/**
 * The day's prayers on a sky drawn for the time of day, no photo: the time left until the
 * next prayer at the top, then the sun's path across the day with the five prayers on it,
 * the sun (or the moon, below the horizon) where now is, and the five names and times with
 * the one in its time underlined and dots lighting up on the way to the next.
 */
@Composable
private fun PrayerDayCard(
    nextPrayer: String,
    countdown: String,
    prayers: List<TimelineItem>,
    position: Float,
    progress: Float,
    scene: PrayerScene,
    onClick: () -> Unit,
) {
    val p = palette
    val sky = DaySky.of(scene)
    val fade = tween<Color>(1600, easing = AppMotion.easeOut)
    val top by animateColorAsState(sky.top, fade, label = "skyTop")
    val bottom by animateColorAsState(sky.bottom, fade, label = "skyBottom")
    val ink by animateColorAsState(sky.ink, fade, label = "ink")
    val stars by animateFloatAsState(if (sky.stars) 1f else 0f, tween(1600), label = "stars")
    Box(
        Modifier
            .fillMaxWidth()
            .height(196.dp)
            .hero("prayer-focus")
            .pressable(onClick)
            .clip(RoundedCornerShape(16.dp))
            .background(Brush.verticalGradient(listOf(top, bottom))),
    ) {
        if (stars > 0f) Stars(Modifier.fillMaxSize().graphicsLayer { alpha = stars })
        Column(Modifier.fillMaxSize().padding(top = 12.dp, bottom = 6.dp)) {
            Column(Modifier.padding(horizontal = 14.dp)) {
                RollingLabel(nextPrayer) {
                    Txt(tr(R.string.timeUntilPrayer, it), style(13.sp, ink.copy(alpha = .85f), FontWeight.Medium), maxLines = 1)
                }
                Txt(countdown, style(28.sp, ink, FontWeight.SemiBold).merge(tabular).copy(letterSpacing = 1.sp), maxLines = 1)
            }
            SunPath(prayers.size, position, ink, top, Modifier.weight(1f).fillMaxWidth())
            Column(Modifier.padding(horizontal = 6.dp), verticalArrangement = Arrangement.spacedBy(5.dp)) {
                Row(Modifier.fillMaxWidth()) {
                    prayers.forEach { prayer ->
                        val active = prayer.active
                        Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                            Txt(prayer.label, style(12.sp, ink.copy(alpha = if (active) 1f else .75f), if (active) FontWeight.Bold else FontWeight.Medium), maxLines = 1)
                            Spacer(Modifier.height(2.dp))
                            Txt(
                                prayer.time,
                                style(13.sp, ink.copy(alpha = if (active) 1f else .9f), if (active) FontWeight.Bold else FontWeight.SemiBold, align = TextAlign.Center).merge(tabular),
                                maxLines = 1,
                            )
                        }
                    }
                }
                val current = prayers.indexOfFirst { it.active }
                if (current >= 0) PrayerTrack(prayers.size, current, progress, ink, p.accent)
            }
        }
    }
}

/** The sky for each part of the day, and the text colour that reads on it. */
private class DaySky(val top: Color, val bottom: Color, val night: Boolean, val stars: Boolean) {
    val ink: Color get() = if (night) Color.White else Color(0xFF0B0D0E)

    companion object {
        fun of(scene: PrayerScene) = when (scene) {
            PrayerScene.Isha -> DaySky(Color(0xFF0A1430), Color(0xFF1F2D57), night = true, stars = true)
            PrayerScene.Fajr -> DaySky(Color(0xFF16224A), Color(0xFFC9827A), night = true, stars = true)
            PrayerScene.Sunrise -> DaySky(Color(0xFFB3D8F2), Color(0xFFFBDDB9), night = false, stars = false)
            PrayerScene.Dhuhr -> DaySky(Color(0xFFA6D6F5), Color(0xFFE8F6FD), night = false, stars = false)
            PrayerScene.Asr -> DaySky(Color(0xFFBDDDF1), Color(0xFFF8E4BE), night = false, stars = false)
            PrayerScene.Sunset -> DaySky(Color(0xFF3A3F7E), Color(0xFFEE8A5E), night = true, stars = false)
            PrayerScene.Maghrib -> DaySky(Color(0xFF1E1C4C), Color(0xFF9A4F78), night = true, stars = true)
        }
    }
}

/** A scatter of small stars in the upper sky, the same every time. */
@Composable
private fun Stars(modifier: Modifier) {
    Canvas(modifier) {
        var seed = 0x9E3779B97F4A7C15uL
        fun next(): Float {
            seed = seed * 6364136223846793005uL + 1442695040888963407uL
            return (seed shr 33).toFloat() / (1L shl 31).toFloat()
        }
        repeat(34) {
            val x = next() * size.width
            val y = next() * size.height * .62f
            val r = (.5f + next() * 1.1f).dp.toPx()
            drawCircle(Color.White.copy(alpha = .25f + next() * .55f), r, Offset(x, y))
        }
    }
}

/** Each prayer's height over the horizon, Fajr to Isha, as a share of the arc's height. */
private val sunHeights = floatArrayOf(-.12f, 1f, .58f, 0f, -.3f)

/**
 * The sun's path over the day: low at Fajr, highest at Dhuhr, down to the horizon at
 * Maghrib and under it by Isha. The five prayers are dots on it, above their columns; the
 * path is solid up to now and dashed after, with the sun (or the moon, under the horizon)
 * glowing where now is. Drawn left to right and mirrored by hand in Urdu.
 */
@Composable
private fun SunPath(count: Int, position: Float, ink: Color, sky: Color, modifier: Modifier) {
    val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
    val reached by animateFloatAsState(position.coerceIn(0f, (count - 1).toFloat()), tween(AppMotion.PAGE, easing = AppMotion.easeOut), label = "sun")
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
        val glow = 60.dp.toPx()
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
            style = Stroke(1.5.dp.toPx(), cap = StrokeCap.Round, pathEffect = PathEffect.dashPathEffect(floatArrayOf(3.dp.toPx(), 5.dp.toPx()))),
        )
        drawPath(curve(0f, reached), ink.copy(alpha = .9f), style = Stroke(2.5.dp.toPx(), cap = StrokeCap.Round))
        for (i in 0 until count) {
            drawCircle(if (i <= reached + .001f) ink else ink.copy(alpha = .4f), 3.5.dp.toPx(), point(i))
        }
        if (up) {
            // The sun, warm and bright.
            drawCircle(Color(0xFFFFB648).copy(alpha = .35f), 15.dp.toPx(), sun)
            drawCircle(Brush.radialGradient(listOf(Color(0xFFFFF4C9), Color(0xFFFFB648)), sun, 10.dp.toPx()), 10.dp.toPx(), sun)
        } else {
            // A crescent: the sky's colour laid over most of a pale disc.
            val r = 8.dp.toPx()
            drawCircle(Color.White.copy(alpha = .25f), r + 5.dp.toPx(), sun)
            clipPath(Path().apply { addOval(Rect(sun, r)) }) {
                drawCircle(Color(0xFFF3F0E4), r, sun)
                drawCircle(sky, r, sun + Offset(5.dp.toPx() * if (rtl) -1 else 1, -3.dp.toPx()))
            }
        }
    }
}

/**
 * Under the prayers: the accent underline at the one in its time, and dots on to the next
 * that light up one by one as its time comes closer; when it comes the underline moves on.
 * From Isha the dots run off the end and come back in at the start, to tomorrow's Fajr.
 */
@Composable
private fun PrayerTrack(count: Int, current: Int, progress: Float, ink: Color, accent: Color) {
    val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
    val at by animateFloatAsState(current.toFloat(), tween(AppMotion.PAGE, easing = AppMotion.easeOut), label = "underline")
    Canvas(Modifier.fillMaxWidth().height(4.dp)) {
        val width = size.width
        val column = width / count
        fun center(i: Float) = column / 2 + column * i
        val underline = 24.dp.toPx()
        val gap = 7.dp.toPx()
        val dot = 3.5.dp.toPx()
        val clear = underline / 2 + gap
        fun run(from: Float, to: Float): List<Float> {
            if (to <= from) return emptyList()
            val n = ((to - from) / gap).toInt() + 1
            val step = if (n > 1) (to - from) / (n - 1) else 0f
            return List(n) { from + step * it }
        }
        // The dots, left to right as if in English; mirrored for Urdu.
        val spots = if (current < count - 1) {
            run(center(current.toFloat()) + clear, center(current + 1f) - clear)
        } else {
            run(center(current.toFloat()) + clear, width - dot) + run(dot, center(0f) - clear)
        }
        val lit = if (spots.isEmpty()) 0 else minOf(spots.size, (progress * spots.size).toInt() + 1)
        fun x(ltr: Float) = if (rtl) width - ltr else ltr
        val y = size.height / 2
        spots.forEachIndexed { i, spot ->
            drawCircle(if (i < lit) ink else ink.copy(alpha = .28f), dot / 2, Offset(x(spot), y))
        }
        val cx = x(center(at))
        drawLine(accent, Offset(cx - underline / 2, y), Offset(cx + underline / 2, y), 3.dp.toPx(), cap = StrokeCap.Round)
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

@Composable
private fun androidx.compose.foundation.layout.RowScope.TimeCard(icon: Glyph, label: String, time: String, onClick: () -> Unit) {
    val p = palette
    Column(
        Modifier
            .weight(1f)
            .pressable(onClick)
            .clip(RoundedCornerShape(12.dp))
            .background(p.card)
            .padding(10.dp),
    ) {
        AppIcon(icon, p.accent, 25.dp)
        Spacer(Modifier.height(16.dp))
        Txt(label, style(13.sp, p.subtitle), maxLines = 1)
        Spacer(Modifier.height(3.dp))
        Txt(time, style(15.sp, p.title, FontWeight.SemiBold).merge(tabular), maxLines = 1)
    }
}

@Composable
private fun ForbiddenCard(label: String, start: String, end: String, scene: SceneArt, onClick: () -> Unit) {
    val p = palette
    Row(
        Modifier.fillMaxWidth().pressable(onClick).clip(RoundedCornerShape(10.dp)).background(p.background),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.clip(RoundedCornerShape(topStart = 10.dp, bottomStart = 10.dp)).background(p.background)) {
            SceneArtwork(scene, width = 80.dp, height = 64.dp)
        }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f)) {
            Txt(label, style(14.sp, p.subtitle, FontWeight.Medium))
            Spacer(Modifier.height(4.dp))
            Row(verticalAlignment = Alignment.CenterVertically) {
                Txt(start, style(14.sp, p.title, FontWeight.SemiBold), maxLines = 1)
                Spacer(Modifier.width(8.dp))
                Box(Modifier.weight(1f).height(1.dp).background(p.selectedCard))
                Spacer(Modifier.width(8.dp))
                Txt(end, style(14.sp, p.title, FontWeight.SemiBold), maxLines = 1)
            }
        }
    }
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
        Spacer(Modifier.height(12.dp))
        Box(
            Modifier
                .fillMaxWidth()
                .height(40.dp)
                .pressable({
                    val text = "$hadith\n\n$source\n\n$shareLabel: https://play.google.com/store/apps/details?id=com.satechdev.rafeeqapp"
                    val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
                    context.startActivity(Intent.createChooser(send, null))
                })
                .clip(RoundedCornerShape(12.dp))
                .background(p.accent),
            contentAlignment = Alignment.Center,
        ) { Txt(tr(R.string.homeShareNow), style(15.sp, p.checkForeground, FontWeight.SemiBold)) }
    }
}
