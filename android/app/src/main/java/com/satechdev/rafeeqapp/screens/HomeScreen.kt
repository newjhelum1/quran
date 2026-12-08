package com.satechdev.rafeeqapp.screens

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

/** The Rafeeq tab, as lib/ui/app_home/home/home_screen.dart. */
@Composable
fun HomeScreen() {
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
    val countdown = rememberCountdown(now)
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

    Box(Modifier.fillMaxSize()) {
    Column(Modifier.fillMaxSize().background(p.background)) {
        AppBar(
            tr(R.string.appTitle),
            divider = countdown == null,
            countdown = false,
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
                Box {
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
        CenteredList(bottom = TabBottomPadding, modifier = if (countdown != null) Modifier.nestedScroll(fold) else Modifier) {
            item(key = "dates") { TodayDates(hijriLong(hijri), now, language) }
            item(key = "focus") {
                Spacer(Modifier.height(16.dp))
                val (previous, next) = day?.previousAndNext(now) ?: ((Prayer.None to null) to (Prayer.None to null))
                PrayerFocusCard(
                    previousPrayer = tr(prayerName(previous.first, date)),
                    previousTime = time(previous.second),
                    nextPrayer = tr(prayerName(next.first, date)),
                    nextTime = time(next.second),
                    countdown = formatCountdown(next.second?.let { Duration.between(now, it) }),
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
            item(key = "today") {
                Spacer(Modifier.height(24.dp))
                SectionTitle(tr(R.string.homeToday))
                Spacer(Modifier.height(12.dp))
                val previous = day?.previousAndNext(now)?.first?.first
                val today = day?.today
                Timeline(
                    listOf(
                        Triple(R.string.prayerFajr, today?.fajr, Prayer.Fajr),
                        Triple(R.string.prayerDhuhr, today?.dhuhr, Prayer.Dhuhr),
                        Triple(R.string.prayerAsr, today?.asr, Prayer.Asr),
                        Triple(R.string.prayerMaghrib, today?.maghrib, Prayer.Maghrib),
                        Triple(R.string.prayerIsha, today?.isha, Prayer.Isha),
                    ).map { (label, at, prayer) -> TimelineItem(tr(label), time(at?.local()), prayer == previous) },
                    prayerTimes,
                )
                Spacer(Modifier.height(8.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    TimeCard(Glyph.Twilight, tr(R.string.homeSuhurEnd), time(today?.fajr?.local()?.minusMinutes(1)), prayerTimes)
                    TimeCard(Glyph.Sunny, tr(R.string.iftar), time(today?.maghrib?.local()), prayerTimes)
                    TimeCard(Glyph.Nightlight, tr(R.string.homeTahajjud), time(day?.tahajjudStart), prayerTimes)
                }
            }
            item(key = "forbidden") {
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
            item(key = "share") {
                Spacer(Modifier.height(24.dp))
                SectionTitle(tr(R.string.homeShareRafeeq))
                Spacer(Modifier.height(12.dp))
                SharingCard()
            }
        }
    }
    // Search everything: above the bottom bar (and the mini player when it shows).
    SearchFab(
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

/**
 * The photo for the time of day with the prayer just passed, the next one, a bar between
 * them and the countdown. The next prayer rolls in when it changes, and the
 * card flies to the prayer times screen.
 */
@Composable
private fun PrayerFocusCard(
    previousPrayer: String,
    previousTime: String,
    nextPrayer: String,
    nextTime: String,
    countdown: String,
    progress: Float,
    scene: PrayerScene,
    onClick: () -> Unit,
) {
    val p = palette
    // Text follows the photo: white on dark sky or land, dark on bright.
    @Composable
    fun inkFor(light: Boolean) = animateColorAsState(if (light) Color.White else Color(0xFF14292D), tween(1600, easing = AppMotion.easeOut), label = "ink").value
    @Composable
    fun veilFor(light: Boolean) = animateColorAsState(if (light) Color.Black else Color.White, tween(1600), label = "veil").value
    val ink = inkFor(scene.lightTop)
    val veil = veilFor(scene.lightTop)
    val countdownInk = inkFor(scene.lightBottom)
    val countdownVeil = veilFor(scene.lightBottom)
    val track = ink.copy(alpha = .28f)
    val bar by animateFloatAsState(progress.coerceIn(0f, 1f), tween(AppMotion.PAGE, easing = AppMotion.easeOut), label = "progress")
    Box(
        Modifier
            .fillMaxWidth()
            .height(176.dp)
            .hero("prayer-focus")
            .pressable(onClick)
            .clip(RoundedCornerShape(12.dp))
            .background(if (p.dark) Color(0xFF193438) else Color(0xFFC8EDF7)),
    ) {
        PrayerSceneArt(scene, Modifier.fillMaxSize())
        // A soft veil under the labels and the countdown keeps them readable on any painting.
        Box(Modifier.fillMaxSize().background(Brush.verticalGradient(0f to veil.copy(alpha = .3f), .42f to Color.Transparent)))
        Box(
            Modifier.fillMaxSize().drawBehind {
                drawRect(Brush.radialGradient(listOf(countdownVeil.copy(alpha = .3f), Color.Transparent), Offset(0f, size.height), size.height * 1.5f))
            },
        )
        Column(Modifier.fillMaxSize().padding(12.dp)) {
            Row(verticalAlignment = Alignment.Top) {
                FocusLabel(previousTime, previousPrayer, alignEnd = false, ink)
                Spacer(Modifier.width(12.dp))
                Box(
                    Modifier
                        .weight(1f)
                        .padding(top = 7.dp)
                        .height(6.dp)
                        .clip(RoundedCornerShape(99.dp))
                        .background(track),
                ) {
                    Box(Modifier.fillMaxHeight().fillMaxWidth(bar).clip(RoundedCornerShape(99.dp)).background(ink))
                }
                Spacer(Modifier.width(12.dp))
                RollingLabel(nextPrayer) { FocusLabel(nextTime, it, alignEnd = true, ink) }
            }
            Spacer(Modifier.weight(1f))
            Txt(countdown, style(28.sp, countdownInk, FontWeight.SemiBold).merge(tabular).copy(letterSpacing = 1.sp), maxLines = 1)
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

@Composable
private fun FocusLabel(time: String, prayer: String, alignEnd: Boolean, ink: Color) {
    Column(horizontalAlignment = if (alignEnd) Alignment.End else Alignment.Start) {
        Txt(time, style(16.sp, ink, FontWeight.SemiBold).merge(tabular), maxLines = 1)
        Spacer(Modifier.height(2.dp))
        Txt(prayer, style(15.sp, ink, FontWeight.Medium), maxLines = 1)
    }
}

private class ExploreItem(val label: String, val icon: Glyph, val onClick: () -> Unit)

@Composable
private fun ExploreGrid() {
    val nav = LocalNavigator.current
    val items = listOfNotNull(
        ExploreItem(tr(R.string.quran), Glyph.QuranSolid) { nav.tab = 1 },
        ExploreItem(tr(R.string.dailyPrayerLabel), Glyph.MenuBookRounded) { nav.push(Route.Namaz()) },
        ExploreItem(tr(R.string.qibla), Glyph.KaabaSolid) { nav.tab = 2 },
        ExploreItem(tr(R.string.homeCalendar), Glyph.IslamicCalendar) { nav.push(Route.HijriCalendar) },
        ExploreItem(tr(R.string.homeAllahsNames), Glyph.AllahSolid) { nav.push(Route.AsmaList(nabi = false)) },
        // Hidden until the list is verified; switched on from Remote Config (data/Features.kt).
        if (Features.asmaUnNabi) ExploreItem(tr(R.string.homeProphetsNames), Glyph.MuhammadSolid) { nav.push(Route.AsmaList(nabi = true)) } else null,
        ExploreItem(tr(R.string.homeAyahPicture), Glyph.PhotoOnRectangle) { nav.push(Route.AyahPicture()) },
        ExploreItem(tr(R.string.sixteenLineQuran), Glyph.QuranBookSolid) { nav.push(Route.SixteenLine) },
    )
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

/** Today's five prayers on a line; the one in its time is the big dot, which grows when it changes. */
@Composable
private fun Timeline(prayers: List<TimelineItem>, onClick: () -> Unit) {
    val p = palette
    Column(
        Modifier
            .fillMaxWidth()
            .pressable(onClick)
            .clip(RoundedCornerShape(12.dp))
            .background(p.card)
            .padding(start = 12.dp, top = 18.dp, end = 12.dp, bottom = 12.dp),
    ) {
        Box(Modifier.fillMaxWidth().height(20.dp), contentAlignment = Alignment.Center) {
            Box(Modifier.fillMaxWidth().padding(horizontal = 28.dp).height(2.dp).background(p.selectedCard))
            // Each dot centred on the line; the current prayer's 24 dp dot may stand past the 20 dp row, still round.
            Row(Modifier.fillMaxSize(), verticalAlignment = Alignment.CenterVertically) {
                prayers.forEach { prayer ->
                    Box(Modifier.weight(1f).fillMaxHeight(), contentAlignment = Alignment.Center) {
                        val dot by animateFloatAsState(if (prayer.active) 24f else 12f, tween(AppMotion.PAGE, easing = AppMotion.easeOut), label = "dot")
                        val color = if (prayer.active) p.accent else p.selectedCard
                        Box(Modifier.requiredSize(dot.dp).background(color, CircleShape))
                    }
                }
            }
        }
        Spacer(Modifier.height(12.dp))
        Row(Modifier.fillMaxWidth()) {
            prayers.forEach { prayer ->
                Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
                    Txt(prayer.label, style(12.sp, p.subtitle, FontWeight.Medium), maxLines = 1)
                    Spacer(Modifier.height(4.dp))
                    Txt(prayer.time, style(12.sp, p.title, FontWeight.SemiBold, align = TextAlign.Center).merge(tabular), maxLines = 1)
                }
            }
        }
    }
}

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
