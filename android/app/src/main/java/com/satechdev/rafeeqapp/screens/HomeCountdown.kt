package com.satechdev.rafeeqapp.screens

import com.satechdev.rafeeqapp.data.HomeLayout

import androidx.compose.ui.draw.drawBehind

import com.satechdev.rafeeqapp.data.Analytics
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.LocalNavigator
import androidx.compose.runtime.key
import androidx.compose.animation.scaleIn
import androidx.compose.animation.scaleOut
import androidx.compose.animation.core.spring
import java.time.LocalDateTime
import androidx.compose.runtime.produceState
import androidx.compose.runtime.mutableStateOf
import kotlinx.coroutines.delay
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.expandVertically
import androidx.compose.animation.shrinkVertically
import com.satechdev.rafeeqapp.data.Features
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.prayer.PrayerDay
import com.satechdev.rafeeqapp.data.prayer.local
import com.satechdev.rafeeqapp.ui.palette
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.SizeTransform
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.PathOperation
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.BuildConfig
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.Countdown
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.StarPattern
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import kotlin.math.PI
import kotlin.math.sin

/** The banner's full height, the countdown and the day's dates under it; Home folds it away as the list scrolls. */
val CountdownHeight: Dp = 156.dp

/** The countdown's part of the banner; the dates take the rest. */
private val COUNTDOWN_PART = 116.dp

/** Home's title starts after the lantern's lane while the sky shows, clear of its string. */
val LanternLane: Dp = 48.dp

/**
 * The countdown's sky: a night in dark mode, a dawn in light mode. The app bar takes
 * [top] above the banner, and the slim bar on other screens wears the same colours.
 */
class CountdownColors(
    val top: Color,
    val middle: Color,
    val bottom: Color,
    val star: Color,
    val moon: Color,
    val ink: Color,
    val inkSoft: Color,
    /** How strongly the numbers glow. */
    val glow: Float,
    /** The faint star pattern's colour and strength; the Quran app's only. */
    val pattern: Color = Color.Transparent,
    val patternAlpha: Float = 0f,
) {
    companion object {
        private val night = CountdownColors(
            Color(0xFF0C1A36), Color(0xFF1D2C55), Color(0xFF3A3560),
            Color.White, Color(0xFFF6DC9B), Color(0xFFFBEBC4), Color(0xFFE9CF93), .55f,
        )
        private val dawn = CountdownColors(
            Color(0xFFFFF7E6), Color(0xFFF8E7C3), Color(0xFFF0D7A8),
            Color(0xFFB98F3A), Color(0xFFD9A93F), Color(0xFF0B4A47), Color(0xFF8C6A26), .25f,
        )
        // The Quran app's: its royal blue at night, a pale blue morning by day, both under its star pattern.
        private val quranNight = CountdownColors(
            Color(0xFF0B1A4F), Color(0xFF17307E), Color(0xFF2A52BE),
            Color.White, Color(0xFFF2D98F), Color(0xFFFBEBC4), Color(0xFFE9CF93), .55f,
            Color(0xFFE8BE6A), .1f,
        )
        private val quranDawn = CountdownColors(
            Color(0xFFF7F9FF), Color(0xFFE6EDFC), Color(0xFFD3DFF8),
            Color(0xFFB98F3A), Color(0xFFD9A93F), Color(0xFF142B72), Color(0xFF8C6A26), .25f,
            Color(0xFF142B72), .07f,
        )

        fun of(dark: Boolean) = when {
            BuildConfig.QURAN -> if (dark) quranNight else quranDawn
            dark -> night
            else -> dawn
        }
    }
}
private val lanternGold = Color(0xFFC9A75A)
private val lanternLine = Color(0xFFB88E3E)
private val lanternGlow = Color(0xFFF6C76B)

/**
 * Home's sky, one piece from the top of the screen down past the banner: a plain gradient with
 * two lanterns swaying and flickering on their strings from the screen's top edge. [above] is the
 * status bar and app bar over the banner; [folded] how far (px) the list has folded the banner
 * away, which lifts the lanterns with it, as the banner's content, as the sky shrinks.
 */
@Composable
fun CountdownSky(above: Dp, folded: Float, modifier: Modifier = Modifier) {
    val sky = CountdownColors.of(palette.dark)
    val still = reducedMotion()
    val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
    val motion = rememberInfiniteTransition(label = "sky")
    val swing by motion.animateFloat(-2.5f, 2.5f, infiniteRepeatable(tween(2_400, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "swing")
    val swing2 by motion.animateFloat(2.2f, -2.2f, infiniteRepeatable(tween(2_100, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "swing2")
    val flicker by motion.animateFloat(.72f, 1f, infiniteRepeatable(tween(1_100, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "flicker")
    val flicker2 by motion.animateFloat(1f, .74f, infiniteRepeatable(tween(1_300, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "flicker2")
    // The banner's content moves up half as far as it folds; the lanterns go with it.
    val lift = folded / 2

    Box(
        modifier
            .clip(RoundedCornerShape(bottomStart = 28.dp, bottomEnd = 28.dp))
            .background(Brush.verticalGradient(0f to sky.top, .6f to sky.middle, 1f to sky.bottom)),
    ) {
        // A plain sky with two lanterns on strings from the very top of the screen: the leading
        // one lower, the trailing one shorter, beside the countdown. Long strings, small angles.
        val drop = above + 14.dp
        Lantern(
            Modifier
                .align(if (rtl) Alignment.TopEnd else Alignment.TopStart)
                .padding(horizontal = 9.dp)
                .size(30.dp, 76.dp + drop)
                .graphicsLayer {
                    translationY = -lift
                    rotationZ = if (still) 0f else swing
                    transformOrigin = TransformOrigin(.5f, 0f)
                },
            glow = if (still) 1f else flicker,
            drop = drop,
        )
        val short = above - 14.dp
        Lantern(
            Modifier
                .align(if (rtl) Alignment.TopStart else Alignment.TopEnd)
                .padding(horizontal = 11.dp)
                .size(26.dp, 66.dp + short)
                .graphicsLayer {
                    translationY = -lift
                    rotationZ = if (still) 0f else swing2
                    transformOrigin = TransformOrigin(.5f, 0f)
                },
            glow = if (still) 1f else flicker2,
            drop = short,
        )
    }
}

/**
 * The time left until Ramadan or Eid rolling up in gold, or the greeting once it has begun, and
 * under it the day's dates, Hijri and Gregorian. Clear: Home draws it over [CountdownSky].
 */
@Composable
fun CountdownBanner(state: Countdown.State, second: Int, hijri: String, date: String, onDates: (() -> Unit)? = null, modifier: Modifier = Modifier) {
    val sky = CountdownColors.of(palette.dark)
    val ink = sky.ink
    val inkSoft = sky.inkSoft
    val glowText = glowText(sky)
    val still = reducedMotion()

    Column(modifier.fillMaxWidth().height(CountdownHeight)) {
      Box(Modifier.fillMaxWidth().height(COUNTDOWN_PART)) {
        Column(
            Modifier.align(Alignment.Center).fillMaxWidth().padding(horizontal = 44.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            val title = when (state.occasion.kind) {
                Countdown.Kind.Ramadan -> if (state.greeting) R.string.greetRamadan else R.string.countdownRamadan
                Countdown.Kind.EidUlFitr -> if (state.greeting) R.string.greetEid else R.string.countdownEidUlFitr
                Countdown.Kind.EidUlAdha -> if (state.greeting) R.string.greetEid else R.string.countdownEidUlAdha
            }
            val left = state.left
            if (left == null) {
                Txt(tr(title), style(30.sp, ink, FontWeight.SemiBold, align = TextAlign.Center).merge(glowText), Modifier.fillMaxWidth())
            } else {
                Txt(tr(title).uppercase(), style(11.sp, inkSoft, FontWeight.Medium, align = TextAlign.Center).copy(letterSpacing = 1.6.sp), Modifier.alpha(.9f))
                Spacer(Modifier.height(4.dp))
                val secs = left.seconds
                val colon by animateFloatAsState(if (second % 2 == 0 || still) .6f else .15f, tween(300), label = "colon")
                Row(verticalAlignment = Alignment.Top, horizontalArrangement = Arrangement.Center) {
                    TimePart(secs / 86_400, R.string.countdownDays, still, sky, pad = false)
                    Colon(colon, ink)
                    TimePart(secs % 86_400 / 3_600, R.string.countdownHours, still, sky)
                    Colon(colon, ink)
                    TimePart(secs % 3_600 / 60, R.string.countdownMinutes, still, sky)
                    Colon(colon, ink)
                    TimePart(secs % 60, R.string.countdownSeconds, still, sky)
                }
            }
        }
      }
      // The dates, on a hairline, the Hijri first.
      Box(Modifier.fillMaxWidth().padding(horizontal = 18.dp).height(.5.dp).background(ink.copy(alpha = .14f)))
      // A tap on the dates: the Hijri correction.
      Row(Modifier.fillMaxWidth().weight(1f).pressable(onDates).padding(horizontal = 18.dp), verticalAlignment = Alignment.CenterVertically) {
          Txt(hijri, style(15.sp, ink, FontWeight.SemiBold), maxLines = 1)
          Spacer(Modifier.weight(1f).widthIn(min = 8.dp))
          Txt(date, style(13.sp, ink.copy(alpha = .72f)), maxLines = 1)
      }
    }
}


/** The numbers in tabular figures, plain: no glow. */
@Suppress("UNUSED_PARAMETER")
private fun glowText(sky: CountdownColors) = TextStyle(fontFeatureSettings = "tnum")

/** One number that rolls up into place when it changes. */
@Composable
private fun TimePart(value: Long, label: Int, still: Boolean, sky: CountdownColors, pad: Boolean = true) {
    val ink = sky.ink
    val glowText = glowText(sky)
    val text = localNumber(value.toInt()).let { if (pad && value < 10) localNumber(0) + it else it }
    Column(Modifier.width(54.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        RollingText(text, style(30.sp, ink, FontWeight.SemiBold).merge(glowText), still)
        Txt(tr(label).uppercase(), style(10.sp, ink.copy(alpha = .7f)).copy(letterSpacing = 1.2.sp), maxLines = 1)
    }
}

@Composable
private fun Colon(alpha: Float, ink: Color) {
    Txt(":", style(26.sp, ink.copy(alpha = alpha)), Modifier.padding(top = 2.dp))
}

/** A hanging lantern (fanoos) drawn on a 44 x 110 grid; the Ramadan splash hangs one too. */
@Composable
internal fun Lantern(modifier: Modifier, glow: Float, drop: Dp = 0.dp) {
    Canvas(modifier) {
        val k = size.width / 44f
        val down = drop.toPx() / k
        scale(k, k, pivot = Offset.Zero) {
          // The string from the very top down to the lantern's cap.
          drawLine(lanternGold, Offset(22f, 0f), Offset(22f, 34f + down), 1.5f)
          translate(0f, down) {
            drawPath(Path().apply { moveTo(14f, 34f); lineTo(30f, 34f); lineTo(27f, 40f); lineTo(17f, 40f); close() }, lanternGold)
            drawCircle(Brush.radialGradient(listOf(lanternGlow.copy(alpha = .35f * glow), Color.Transparent), Offset(22f, 60f), 30f), 30f, Offset(22f, 60f))
            val body = Path().apply { moveTo(12f, 40f); lineTo(32f, 40f); lineTo(36f, 70f); lineTo(22f, 82f); lineTo(8f, 70f); close() }
            drawPath(body, lanternGlow.copy(alpha = .9f * glow))
            drawPath(body, lanternLine, style = Stroke(1.6f))
            drawLine(lanternLine.copy(alpha = .7f), Offset(22f, 40f), Offset(22f, 82f), 1f)
            drawLine(lanternLine.copy(alpha = .7f), Offset(16f, 40f), Offset(14f, 70f), 1f)
            drawLine(lanternLine.copy(alpha = .7f), Offset(28f, 40f), Offset(30f, 70f), 1f)
            drawCircle(lanternGold, 2.5f, Offset(22f, 86f))
          }
        }
    }
}

/** Ramadan's or an Eid's countdown at [now], or null when none is near (as Home's banner). */
@Composable
fun rememberCountdown(now: LocalDateTime): Countdown.State? {
    val date = now.toLocalDate()
    val location = Settings.location
    // The dates once a day, the time left every second.
    val occasions = remember(date, Settings.hijriCorrection, Features.homeCountdown, location, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude) {
        Countdown.occasions(date, Settings.hijriCorrection, Features.homeCountdown) { d ->
            location?.let { PrayerDay.of(it, d, Settings.calcMethod, Settings.asrMethod, Settings.highLatitude).today.maghrib.local() } ?: d.atTime(18, 0)
        }
    }
    return Countdown.at(now, occasions)
}

/** The height of the slim countdown bar under other screens' app bars. */
val CountdownStripHeight: Dp = 34.dp

/**
 * Home's countdown, slim: a plain bar under Home's app bar with what is coming and the time
 * left; no other screen shows it. Hidden when nothing is near, or when the countdown is turned off. Only Home's
 * ([tappable]) opens the countdown's sheet, to make it big or slim.
 */
@Composable
fun CountdownStrip(tappable: Boolean = false) {
    val now by produceState(LocalDateTime.now()) {
        while (true) {
            delay(1_000 - System.currentTimeMillis() % 1_000)
            value = LocalDateTime.now()
        }
    }
    val state = rememberCountdown(now).takeIf { HomeLayout.countdown }
    AnimatedVisibility(state != null, enter = expandVertically() + fadeIn(), exit = shrinkVertically() + fadeOut()) {
        val shown = remember { mutableStateOf(state) }
        if (state != null) shown.value = state
        val nav = LocalNavigator.current
        // A tap opens the countdown's sheet: big or slim, and Customize Home.
        shown.value?.let {
            CountdownStripBar(it, if (tappable) Modifier.pressable({ Analytics.event("countdown_sheet_opened"); showCountdownSheet(nav) }) else Modifier)
        }
    }
}

/** The slim bar itself; Home's banner turns into it as it folds away. */
@Composable
fun CountdownStripBar(state: Countdown.State, modifier: Modifier = Modifier) {
    val p = palette
    val still = reducedMotion()
    // Plain as the app bar.
    Box(
        modifier
            .fillMaxWidth()
            .height(CountdownStripHeight)
            // The rolling digits stay inside the bar.
            .clipToBounds()
            .background(p.background)
            .drawBehind { drawLine(p.divider, Offset(0f, size.height), Offset(size.width, size.height), .5.dp.toPx()) },
        contentAlignment = Alignment.Center,
    ) {
        Row(Modifier.padding(horizontal = 16.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
            val left = state.left
            val title = when (state.occasion.kind) {
                Countdown.Kind.Ramadan -> if (state.greeting) R.string.greetRamadan else R.string.countdownRamadan
                Countdown.Kind.EidUlFitr -> if (state.greeting) R.string.greetEid else R.string.countdownEidUlFitr
                Countdown.Kind.EidUlAdha -> if (state.greeting) R.string.greetEid else R.string.countdownEidUlAdha
            }
            if (left == null) {
                Txt(tr(title), style(14.sp, p.title, FontWeight.SemiBold), maxLines = 1)
            } else {
                Txt(tr(title), style(12.sp, p.subtitle, FontWeight.Medium), maxLines = 1)
                Spacer(Modifier.width(8.dp))
                val secs = left.seconds
                fun two(v: Long) = localNumber(v.toInt()).let { if (v < 10) localNumber(0) + it else it }
                val clock = "${localNumber((secs / 86_400).toInt())} ${tr(R.string.countdownDays)}  ${two(secs % 86_400 / 3_600)}:${two(secs % 3_600 / 60)}:${two(secs % 60)}"
                RollingText(clock, style(14.sp, p.title, FontWeight.SemiBold).merge(TextStyle(fontFeatureSettings = "tnum")), still)
            }
        }
    }
}

/**
 * Text whose characters roll on their own: only the digits that change move, down as the
 * time runs out (the new one drops in from above), quick, settling with a small overshoot.
 */
@Composable
fun RollingText(text: String, style: TextStyle, still: Boolean) {
    // Digits run left to right in Urdu too.
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Row {
            text.forEachIndexed { i, ch ->
                // Keyed from the end, so the seconds stay the seconds when the days get shorter.
                key(text.length - i) {
                    AnimatedContent(
                        ch,
                        transitionSpec = {
                            // No clipping, so the numbers' glow is never cut into a box while rolling.
                            (
                                if (still) fadeIn(tween(0)) togetherWith fadeOut(tween(0))
                                else (
                                    slideInVertically(spring(dampingRatio = .62f, stiffness = 900f)) { -it * 3 / 4 } +
                                        fadeIn(tween(160)) + scaleIn(tween(220), initialScale = .7f)
                                    ) togetherWith (
                                    slideOutVertically(tween(200, easing = AppMotion.easeOut)) { it * 3 / 4 } +
                                        fadeOut(tween(140)) + scaleOut(tween(200), targetScale = .7f)
                                    )
                                ).using(SizeTransform(clip = false))
                        },
                        label = "digit",
                    ) { Txt(it.toString(), style, maxLines = 1) }
                }
            }
        }
    }
}
