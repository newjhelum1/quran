package com.satechdev.rafeeqapp.screens

import android.os.Build
import androidx.annotation.StringRes
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.waitForUpOrCancellation
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameMillis
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.blur
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.delay
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin

/** The welcome page's three designs. People see the marquee; the Developer screen can show the other two at any time. */
enum class WelcomeDesign(val title: String) {
    /** The icon and title, then a card at a time of what the app does, moving on by itself. */
    Carousel("Carousel"),
    /** The icon in the middle of a slow ring of what the app does, one picked out at a time. */
    Orbit("Orbit"),
    /** The icon and title over rows of everything the app does, drifting past. */
    Marquee("Marquee");

    val stored get() = name.lowercase()

    companion object {
        const val KEY = "onboardingWelcomeDesign"
        var chosen by mutableStateOf<WelcomeDesign?>(null)
            private set

        val current: WelcomeDesign get() = chosen ?: entries.firstOrNull { it.stored == Settings.string(KEY) } ?: Marquee

        fun choose(design: WelcomeDesign) {
            chosen = design
            Settings.setString(KEY, design.stored)
        }
    }
}

/** Something the app does: its icon, name and a line on it, each line about as long as the others. */
private class Feature(val glyph: Glyph, @StringRes val title: Int, @StringRes val detail: Int)

private val features = listOf(
    Feature(Glyph.Schedule, R.string.prayerTimes, R.string.featurePrayerTimes),
    Feature(Glyph.MenuBookRounded, R.string.quran, R.string.featureQuran),
    Feature(Glyph.Explore, R.string.qibla, R.string.featureQibla),
    Feature(Glyph.CalendarMonth, R.string.hijriCalendarTitle, R.string.featureCalendar),
    Feature(Glyph.AutoAwesome, R.string.asmaulhusna, R.string.featureAsma),
    Feature(Glyph.Photo, R.string.homeAyahPicture, R.string.featurePicture),
    Feature(Glyph.SelfImprovement, R.string.dailyPrayerLabel, R.string.featureNamaz),
    Feature(Glyph.BarChart, R.string.insights, R.string.featureInsights),
)

/** Comes up into place, out of a soft blur, once [shown], after [delayMs]; simply fades in under reduced motion. */
@Composable
private fun Modifier.rise(shown: Boolean, delayMs: Int): Modifier {
    val still = reducedMotion()
    val t by animateFloatAsState(if (shown) 1f else 0f, tween(if (still) 300 else 800, if (shown) delayMs else 0, FastOutSlowInEasing), label = "rise")
    val density = LocalDensity.current
    val blurred = if (!still && Build.VERSION.SDK_INT >= 31 && t < 1f) blur(((1 - t) * 8).dp) else this
    return blurred.graphicsLayer {
        alpha = t
        translationY = if (still) 0f else with(density) { ((1 - t) * 22).dp.toPx() }
    }
}

/**
 * The first thing anyone sees, once: the icon springs up with a glow, the store name and a
 * line on the app rise in after it, and then what the app does, in the chosen design.
 */
@Composable
internal fun OnboardingWelcome(current: Boolean) {
    var shown by remember { mutableStateOf(false) }
    LaunchedEffect(current) {
        if (current && !shown) {
            delay(150)
            shown = true
        }
    }
    val design = WelcomeDesign.current
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
        Column(
            Modifier.widthIn(max = 640.dp).fillMaxWidth().verticalScroll(rememberScrollState()).padding(bottom = 16.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            when (design) {
                WelcomeDesign.Carousel -> {
                    Spacer(Modifier.height(48.dp))
                    WelcomeIcon(shown)
                    Spacer(Modifier.height(36.dp))
                    WelcomeTitle(shown, 250)
                    Spacer(Modifier.height(28.dp))
                    Box(Modifier.rise(shown, 550)) { FeatureCarousel(current && shown) }
                }
                WelcomeDesign.Orbit -> {
                    Spacer(Modifier.height(8.dp))
                    FeatureOrbit(shown, current)
                    Spacer(Modifier.height(8.dp))
                    WelcomeTitle(shown, 450)
                }
                WelcomeDesign.Marquee -> {
                    Spacer(Modifier.height(48.dp))
                    WelcomeIcon(shown)
                    Spacer(Modifier.height(36.dp))
                    WelcomeTitle(shown, 250)
                    Spacer(Modifier.height(32.dp))
                    FeatureMarquee(shown, current)
                }
            }
        }
    }
}

/** The app icon as the welcome's centrepiece: it springs up, with a soft glow of the accent breathing slowly behind it. */
@Composable
private fun WelcomeIcon(shown: Boolean, size: Dp = 108.dp) {
    val p = palette
    val still = reducedMotion()
    val pop by animateFloatAsState(if (shown) 1f else 0f, if (still) tween(300) else spring(dampingRatio = .7f, stiffness = 120f), label = "icon")
    val glowIn by animateFloatAsState(if (shown) 1f else 0f, tween(1200, 200), label = "glowIn")
    val breathe = rememberInfiniteTransition(label = "glow")
    val wide by breathe.animateFloat(0f, 1f, infiniteRepeatable(tween(2800, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "breathe")
    val w = if (still) .5f else wide
    val corner = size * .232f
    Box(Modifier.size(size), contentAlignment = Alignment.Center) {
        // Faded out well inside the room above the icon, so the page's edge never cuts it.
        Canvas(Modifier.size(size * 1.9f).graphicsLayer { val k = .9f + .2f * w; scaleX = k; scaleY = k; alpha = glowIn * (.65f + .35f * w) }) {
            drawCircle(Brush.radialGradient(listOf(p.accent.copy(alpha = .4f), p.accent.copy(alpha = 0f)), center, this.size.minDimension / 2))
        }
        Image(
            painterResource(appLogo(p.dark)), null,
            Modifier.size(size)
                .graphicsLayer { val k = if (still) 1f else .6f + .4f * pop; scaleX = k; scaleY = k; alpha = pop.coerceIn(0f, 1f) }
                .shadow(14.dp, RoundedCornerShape(corner))
                .clip(RoundedCornerShape(corner))
                .border(.5.dp, p.title.copy(alpha = .08f), RoundedCornerShape(corner)),
            contentScale = ContentScale.Crop,
        )
    }
}

/** "Welcome", then the app's store name with the part before the colon in the accent, and a line on what it is, each rising in a moment after the last. */
@Composable
private fun WelcomeTitle(shown: Boolean, delayMs: Int) {
    val p = palette
    val full = tr(R.string.onboardingStoreName)
    val colon = full.indexOf(':')
    Column(Modifier.fillMaxWidth().padding(horizontal = 24.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        Txt(tr(R.string.onboardingWelcomeShort), style(17.sp, p.subtitle, FontWeight.SemiBold), Modifier.rise(shown, delayMs))
        Spacer(Modifier.height(8.dp))
        BasicText(
            buildAnnotatedString {
                if (colon > 0) {
                    withStyle(SpanStyle(color = p.accent)) { append(full.substring(0, colon)) }
                    append(full.substring(colon))
                } else {
                    append(full)
                }
            },
            Modifier.fillMaxWidth().rise(shown, delayMs + 80),
            style(32.sp, p.title, FontWeight.Bold, lineHeight = 1.2f, align = TextAlign.Center),
        )
        Spacer(Modifier.height(8.dp))
        Txt(
            tr(R.string.onboardingWelcomeDescription),
            style(16.sp, p.subtitle, lineHeight = 1.45f, align = TextAlign.Center),
            Modifier.fillMaxWidth().rise(shown, delayMs + 160),
        )
    }
}

private val marqueeRows = listOf(
    listOf(
        Glyph.Schedule to R.string.prayerTimes, Glyph.MenuBookRounded to R.string.quran, Glyph.Explore to R.string.qibla,
        Glyph.AutoStories to R.string.sixteenLineQuran, Glyph.TranslateRounded to R.string.translationLabel, Glyph.Bedtime to R.string.sleepTimer,
    ),
    listOf(
        Glyph.CalendarMonth to R.string.hijriCalendarTitle, Glyph.AutoAwesome to R.string.asmaulhusna, Glyph.SelfImprovement to R.string.dailyPrayerLabel,
        Glyph.Sunny to R.string.dailyAyah, Glyph.Bookmark to R.string.bookmarks, Glyph.Nightlight to R.string.ramadanCalendarTitle,
    ),
    listOf(
        Glyph.Photo to R.string.homeAyahPicture, Glyph.BarChart to R.string.insights, Glyph.Hourglass to R.string.homeLayoutCountdown,
        Glyph.Gift to R.string.eidCard, Glyph.Tune to R.string.calculationMethod, Glyph.Search to R.string.search,
    ),
)

/** Everything the app does, as rows of names drifting past at their own pace, the middle one the other way, fading out at the edges. The rows slide in one after another. */
@Composable
private fun FeatureMarquee(shown: Boolean, active: Boolean) {
    val still = reducedMotion()
    Column(
        Modifier.fillMaxWidth()
            .graphicsLayer { compositingStrategy = CompositingStrategy.Offscreen }
            .drawWithContent {
                drawContent()
                drawRect(Brush.horizontalGradient(0f to Color.Transparent, .12f to Color.Black, .88f to Color.Black, 1f to Color.Transparent), blendMode = BlendMode.DstIn)
            },
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        marqueeRows.forEachIndexed { r, items ->
            val t by animateFloatAsState(if (shown) 1f else 0f, tween(if (still) 300 else 900, if (shown) 600 + r * 120 else 0, FastOutSlowInEasing), label = "row$r")
            val from = if (r % 2 == 0) 80f else -80f
            val density = LocalDensity.current
            Box(Modifier.graphicsLayer { alpha = t; translationX = if (still) 0f else with(density) { ((1 - t) * from).dp.toPx() } }) {
                MarqueeRow(items, listOf(26f, 20f, 30f)[r], reverse = r == 1, active = active && !still)
            }
        }
    }
}

/** One row: its names twice over, side by side, slid along without end. */
@Composable
private fun MarqueeRow(items: List<Pair<Glyph, Int>>, speed: Float, reverse: Boolean, active: Boolean) {
    val density = LocalDensity.current
    var setWidth by remember { mutableIntStateOf(0) }
    var travelled by remember { mutableFloatStateOf(0f) }
    LaunchedEffect(active, setWidth) {
        if (!active || setWidth == 0) return@LaunchedEffect
        var last = withFrameMillis { it }
        val pxPerSecond = with(density) { speed.dp.toPx() }
        while (true) {
            val now = withFrameMillis { it }
            travelled = (travelled + (now - last) / 1000f * pxPerSecond) % setWidth
            last = now
        }
    }
    androidx.compose.runtime.CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Box(Modifier.fillMaxWidth().height(46.dp).clip(RoundedCornerShape(0.dp))) {
            Row(
                Modifier.wrapContentWidth(Alignment.Start, unbounded = true)
                    .offset { IntOffset((if (reverse) travelled - setWidth else -travelled).roundToInt(), 0) },
            ) {
                Row(Modifier.onSizeChanged { setWidth = it.width }) { MarqueeSet(items) }
                MarqueeSet(items)
            }
        }
    }
}

@Composable
private fun MarqueeSet(items: List<Pair<Glyph, Int>>) {
    val p = palette
    Row(Modifier.padding(end = 10.dp), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        items.forEach { (glyph, title) ->
            Row(
                Modifier.height(44.dp).clip(RoundedCornerShape(50)).background(p.card).padding(horizontal = 16.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                AppIcon(glyph, p.accent, 18.dp)
                Spacer(Modifier.width(8.dp))
                Txt(tr(title), style(14.sp, p.title, FontWeight.Medium), maxLines = 1)
            }
        }
    }
}

/**
 * What the app does, a card at a time, as wide as the app's other cards. It alone moves on by
 * itself, every few seconds while the welcome is on screen (not under reduced motion); it can
 * be swiped through, and a swipe holds it a while before it moves on again.
 */
@Composable
private fun FeatureCarousel(active: Boolean) {
    val p = palette
    val still = reducedMotion()
    val pager = rememberPagerState { features.size }
    var touching by remember { mutableStateOf(false) }
    LaunchedEffect(pager.currentPage, active, touching, pager.isScrollInProgress) {
        if (!active || touching || pager.isScrollInProgress || still) return@LaunchedEffect
        delay(3200)
        pager.animateScrollToPage((pager.currentPage + 1) % features.size, animationSpec = tween(600, easing = FastOutSlowInEasing))
    }
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        HorizontalPager(
            pager,
            Modifier.fillMaxWidth().pointerInput(Unit) {
                awaitEachGesture {
                    awaitFirstDown(requireUnconsumed = false)
                    touching = true
                    waitForUpOrCancellation()
                    touching = false
                }
            },
            contentPadding = PaddingValues(horizontal = 12.dp),
            pageSpacing = 12.dp,
        ) { page ->
            val f = features[page]
            Column(
                Modifier.fillMaxWidth().height(196.dp).clip(RoundedCornerShape(24.dp)).background(p.card).padding(18.dp),
            ) {
                Box(
                    Modifier.size(50.dp).clip(RoundedCornerShape(13.dp))
                        .background(Brush.verticalGradient(listOf(p.accent.copy(alpha = .85f), p.accent))),
                    contentAlignment = Alignment.Center,
                ) { AppIcon(f.glyph, Color.White, 26.dp) }
                Spacer(Modifier.weight(1f))
                Txt(tr(f.title), style(20.sp, p.title, FontWeight.Bold), maxLines = 1)
                Spacer(Modifier.height(6.dp))
                BasicText(tr(f.detail), style = style(14.sp, p.subtitle, lineHeight = 1.3f), maxLines = 2, minLines = 2)
            }
        }
        Spacer(Modifier.height(12.dp))
        Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            features.indices.forEach { i ->
                val dot by animateColorAsState(if (i == pager.currentPage) p.accent else p.title.copy(alpha = .18f), tween(250), label = "dot")
                Box(Modifier.size(6.dp).clip(CircleShape).background(dot))
            }
        }
    }
}

/**
 * The icon in the middle of a slow ring of what the app does. The icons fly out to the ring one
 * after another, it turns once every minute and a half, and every few seconds one is picked out,
 * its name and a line on it showing under the ring; a tap picks one at once.
 */
@Composable
private fun FeatureOrbit(shown: Boolean, active: Boolean) {
    val p = palette
    val still = reducedMotion()
    var picked by remember { mutableIntStateOf(0) }
    var taps by remember { mutableIntStateOf(0) }
    LaunchedEffect(active, shown, taps) {
        if (!active || !shown || still) return@LaunchedEffect
        while (true) {
            delay(2600)
            picked = (picked + 1) % features.size
        }
    }
    val spin = rememberInfiniteTransition(label = "orbit")
    val turning by spin.animateFloat(0f, 360f, infiniteRepeatable(tween(90_000, easing = LinearEasing)), label = "turn")
    val turn = if (still || !active) 0f else turning
    val radius = 124.dp
    val grow by animateFloatAsState(if (shown) 1f else 0f, tween(900, easing = FastOutSlowInEasing), label = "grow")
    Column(horizontalAlignment = Alignment.CenterHorizontally) {
        Box(Modifier.size(radius * 2 + 60.dp).graphicsLayer { val k = if (still) 1f else .85f + .15f * grow; scaleX = k; scaleY = k; alpha = grow }, contentAlignment = Alignment.Center) {
            Canvas(Modifier.size(radius * 2)) {
                drawCircle(p.accent.copy(alpha = .22f), this.size.minDimension / 2 - 1, style = Stroke(1.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(2.dp.toPx(), 6.dp.toPx()))))
                drawCircle(p.accent.copy(alpha = .10f), this.size.minDimension / 2 * .71f, style = Stroke(1.dp.toPx()))
            }
            features.forEachIndexed { i, f ->
                val out by animateFloatAsState(if (shown) 1f else 0f, if (still) tween(300) else spring(dampingRatio = .72f, stiffness = 60f), label = "bubble$i")
                val angle = (i.toFloat() / features.size * 2 * PI - PI / 2) + turn * PI / 180
                val on = i == picked
                val size by animateFloatAsState(if (on) 1.14f else 1f, tween(400), label = "pick$i")
                val fill by animateColorAsState(if (on) p.accent else p.card, tween(400), label = "fill$i")
                Box(
                    Modifier.offset(radius * cos(angle).toFloat() * out, radius * sin(angle).toFloat() * out)
                        .size(50.dp)
                        .graphicsLayer { scaleX = size; scaleY = size; alpha = out.coerceIn(0f, 1f) }
                        .shadow(if (on) 8.dp else 3.dp, CircleShape)
                        .clip(CircleShape).background(fill)
                        .pointerInput(i) {
                            awaitEachGesture {
                                awaitFirstDown()
                                if (waitForUpOrCancellation() != null) { picked = i; taps++ }
                            }
                        },
                    contentAlignment = Alignment.Center,
                ) { AppIcon(f.glyph, if (on) Color.White else p.accent, 24.dp) }
            }
            WelcomeIcon(shown, 92.dp)
        }
        Spacer(Modifier.height(18.dp))
        AnimatedContent(
            picked,
            Modifier.padding(horizontal = 32.dp).rise(shown, 900),
            transitionSpec = { (fadeIn(tween(300)) + slideInVertically(tween(300)) { it / 6 }) togetherWith fadeOut(tween(200)) },
            label = "picked",
        ) { i ->
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Txt(tr(features[i].title), style(17.sp, p.accent, FontWeight.SemiBold))
                Spacer(Modifier.height(4.dp))
                BasicText(tr(features[i].detail), style = style(14.sp, p.subtitle, lineHeight = 1.3f, align = TextAlign.Center), maxLines = 2, minLines = 2)
            }
        }
    }
}
