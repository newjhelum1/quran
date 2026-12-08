package com.satechdev.rafeeqapp.screens

import androidx.annotation.DrawableRes
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathOperation
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.CalligraphyMark
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import kotlin.math.PI
import kotlin.math.sin
import kotlin.random.Random
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * Ramadan 2027: the splash, onboarding, the first note and the in-app logo wear the Ramadan
 * night sky (a dawn sky in light mode), lantern, crescent and ribbon. Set to false after Eid
 * ul-Fitr, together with the launcher icon in AndroidManifest.xml.
 */
object Ramadan {
    const val ON = true
}

/** The skies behind the splash, onboarding and the first note, dark or light with the app's theme. */
class SkyColors(
    val top: Color,
    val middle: Color,
    val bottom: Color,
    /** Stars, the crescent and its glow. */
    val star: Color,
    val moon: Color,
    /** The calligraphy and words over the sky. */
    val ink: Color,
    val inkSoft: Color,
) {
    companion object {
        fun of(dark: Boolean): SkyColors = when {
            Ramadan.ON && dark -> SkyColors(Color(0xFF1D2C55), Color(0xFF122247), Color(0xFF033736), Color(0xFFF2D98F), Color(0xFFF2D98F), Color(0xFFF5E5C8), Color(0x99F5E5C8))
            Ramadan.ON -> SkyColors(Color(0xFFFFFBF1), Color(0xFFF8ECCF), Color(0xFFDCEBE3), Color(0xFFC9A75A), Color(0xFFD9A93F), Color(0xFF033736), Color(0x99033736))
            dark -> SkyColors(Color(0xFF0B4A47), Color(0xFF033736), Color(0xFF022B2A), Color(0xFFF2D98F), Color(0xFFF2D98F), Color(0xFFF5E5C8), Color(0x99F5E5C8))
            else -> SkyColors(Color(0xFFFFFBF1), Color(0xFFF6EBD3), Color(0xFFE9DDBF), Color(0xFFC9A75A), Color(0xFFD9A93F), Color(0xFF033736), Color(0x99033736))
        }
    }
}

/** The app icon as a picture: Ramadan's while Ramadan.ON, light or dark with the app's theme. */
@DrawableRes
fun appLogo(dark: Boolean): Int = when {
    Ramadan.ON && dark -> R.drawable.logo_ramadan
    Ramadan.ON -> R.drawable.logo_ramadan_light
    dark -> R.drawable.logo
    else -> R.drawable.logo_light
}

private class SkyStar(val x: Float, val y: Float, val size: Float, val phase: Float)

private val skyStars = Random(1448).let { r -> List(46) { SkyStar(r.nextFloat(), r.nextFloat() * .62f, if (r.nextFloat() < .25f) 1.6f else 1f, r.nextFloat()) } }

private fun DrawScope.crescent(c: Offset, r: Float, sky: SkyColors) {
    drawCircle(Brush.radialGradient(listOf(sky.moon.copy(alpha = .3f), Color.Transparent), c, r * 2.6f), r * 2.6f, c)
    val shape = Path().apply {
        op(
            Path().apply { addOval(Rect(c, r)) },
            Path().apply { addOval(Rect(c + Offset(r * .42f, -r * .3f), r * .88f)) },
            PathOperation.Difference,
        )
    }
    drawPath(shape, sky.moon)
}

/**
 * A full-screen sky: a gradient, twinkling stars and, in Ramadan with [decorations], a
 * glowing crescent and a lantern swaying on its string from the top. [top] is the status bar.
 */
@Composable
fun EventSky(modifier: Modifier = Modifier, top: Dp = 0.dp, decorations: Boolean = true) {
    val p = palette
    val sky = SkyColors.of(p.dark)
    val rtl = Settings.language.rtl
    val still = reducedMotion()
    val motion = rememberInfiniteTransition(label = "sky")
    val time by motion.animateFloat(0f, 1f, infiniteRepeatable(tween(9_000, easing = LinearEasing)), label = "time")
    Box(modifier.fillMaxSize()) {
        Canvas(Modifier.fillMaxSize()) {
            drawRect(Brush.verticalGradient(0f to sky.top, .45f to sky.middle, 1f to sky.bottom))
            val t = if (still) .25f else time
            // Fewer, fainter stars in the everyday sky.
            val stars = if (Ramadan.ON) skyStars else skyStars.take(24)
            stars.forEach { s ->
                val tw = .5f + .5f * sin((t * 3 + s.phase) * 2 * PI).toFloat()
                val alpha = (if (Ramadan.ON) .15f + .55f * tw else .1f + .35f * tw) * (if (p.dark) 1f else .8f)
                drawCircle(sky.star.copy(alpha = alpha), s.size.dp.toPx() * (.8f + .5f * tw), Offset(s.x * size.width, s.y * size.height))
            }
            if (Ramadan.ON && decorations) {
                crescent(Offset(if (rtl) 64.dp.toPx() else size.width - 64.dp.toPx(), top.toPx() + 84.dp.toPx()), 26.dp.toPx(), sky)
                // The lantern's string, from the top of the screen down to where it swings.
                val x = 52.dp.toPx().let { if (rtl) size.width - it else it }
                drawLine(Color(0xFFC9A75A), Offset(x, 0f), Offset(x, top.toPx()), 1.6.dp.toPx())
            }
        }
        if (Ramadan.ON && decorations) {
            SwayingLantern(
                Modifier.align(if (rtl) Alignment.TopEnd else Alignment.TopStart)
                    .padding(horizontal = 28.dp)
                    .offset(y = top)
                    .size(48.dp, 132.dp),
            )
        }
    }
}

/** The Home banner's lantern, swaying from its top and flickering. */
@Composable
fun SwayingLantern(modifier: Modifier) {
    val still = reducedMotion()
    val motion = rememberInfiniteTransition(label = "lantern")
    val swing by motion.animateFloat(-5f, 5f, infiniteRepeatable(tween(2_200, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "swing")
    val flicker by motion.animateFloat(.75f, 1f, infiniteRepeatable(tween(1_100, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "flicker")
    Lantern(
        modifier.graphicsLayer {
            rotationZ = if (still) 0f else swing
            transformOrigin = TransformOrigin(.5f, 0f)
        },
        glow = if (still) 1f else flicker,
    )
}

/** The Ramadan icon's ribbon: a gold band with folded tails behind it. */
@Composable
fun RamadanRibbon(text: String, scale: Float = 1f) {
    Box(
        Modifier
            .padding(horizontal = (28 * scale).dp, vertical = (6 * scale).dp)
            .drawBehind {
                val h = size.height
                val w = size.width
                val drop = h * .24f
                val out = h * .5f
                val inset = h * .27f
                val notch = h * .27f
                fun tail(left: Boolean) = Path().apply {
                    val x0 = if (left) -out else w + out
                    val x1 = if (left) inset else w - inset
                    val n = if (left) notch else -notch
                    moveTo(x0, drop); lineTo(x1, drop); lineTo(x1, h + drop); lineTo(x0, h + drop); lineTo(x0 + n, drop + h / 2); close()
                }
                drawPath(tail(true), Color(0xFF9C7B35))
                drawPath(tail(false), Color(0xFF9C7B35))
                drawPath(Path().apply { moveTo(0f, h); lineTo(inset, h + drop); lineTo(inset, h); close() }, Color(0xFF6E5524))
                drawPath(Path().apply { moveTo(w, h); lineTo(w - inset, h + drop); lineTo(w - inset, h); close() }, Color(0xFF6E5524))
                drawRect(Color(0xFFD7B867))
            }
            .padding(horizontal = (18 * scale).dp, vertical = (8 * scale).dp),
    ) {
        Txt(text, style((16 * scale).sp, Color(0xFF03312F), FontWeight.Bold, family = AppFonts.sans).copy(letterSpacing = (1.4 * scale).sp), maxLines = 1)
    }
}

/**
 * The logo taken apart: the calligraphy, and in Ramadan the ribbon under it, fading in one
 * after the other, over a small sky with its own crescent, lantern and stars when [card] is
 * set (the first note), or straight over a screen that already has the sky (onboarding).
 */
@Composable
fun Emblem(width: Dp, card: Boolean = false) {
    val p = palette
    val sky = SkyColors.of(p.dark)
    val still = reducedMotion()
    val steps = List(4) { remember { Animatable(if (still) 1f else 0f) } }
    LaunchedEffect(Unit) {
        if (still) return@LaunchedEffect
        steps.forEachIndexed { i, step ->
            delay(if (i == 0) 370 else 220)
            launch { step.animateTo(1f, tween(600)) }
        }
    }
    val calligraphyHeight = width * .56f
    val content = @Composable {
        Column(
            Modifier.padding(top = if (card) width * .3f else 0.dp, bottom = if (card) width * .32f else 0.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(width * .07f),
        ) {
            CalligraphyMark(sky.ink, Modifier.width(calligraphyHeight * (401f / 311f)).size(calligraphyHeight * (401f / 311f), calligraphyHeight).shown(steps[0].value))
            if (Ramadan.ON) {
                Box(Modifier.shown(steps[1].value)) { RamadanRibbon(tr(R.string.ramadanBadge), width.value / 260f) }
            }
        }
    }
    if (!card) {
        content()
        return
    }
    Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
        // Into the sheet's own colour at the bottom, no hard edge.
        Canvas(
            Modifier.matchParentSize()
                .graphicsLayer { compositingStrategy = CompositingStrategy.Offscreen }
                .drawWithContent {
                    drawContent()
                    drawRect(Brush.verticalGradient(0f to Color.Black, .5f to Color.Black, 1f to Color.Transparent), blendMode = BlendMode.DstIn)
                },
        ) {
            drawRect(Brush.verticalGradient(0f to sky.top, .5f to sky.middle, 1f to sky.bottom))
            skyStars.take(26).forEach { s ->
                drawCircle(sky.star.copy(alpha = .55f), s.size.dp.toPx(), Offset(s.x * size.width, s.y * 1.4f * size.height))
            }
            if (Ramadan.ON) {
                val a = steps[2].value
                if (a > 0f) {
                    val faded = SkyColors(sky.top, sky.middle, sky.bottom, sky.star, sky.moon.copy(alpha = a), sky.ink, sky.inkSoft)
                    crescent(Offset(size.width - 48.dp.toPx(), 48.dp.toPx()), 20.dp.toPx(), faded)
                }
            }
        }
        if (Ramadan.ON) {
            SwayingLantern(Modifier.align(Alignment.TopStart).padding(start = 24.dp).size(30.dp, 82.dp).graphicsLayer { alpha = steps[3].value })
        }
        content()
    }
}

/** Fades and rises in as [t] goes from 0 to 1. */
private fun Modifier.shown(t: Float) = graphicsLayer {
    alpha = t
    translationY = 10.dp.toPx() * (1 - t)
    val s = .94f + .06f * t
    scaleX = s
    scaleY = s
}
