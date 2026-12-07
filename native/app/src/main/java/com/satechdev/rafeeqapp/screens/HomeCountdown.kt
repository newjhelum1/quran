package com.satechdev.rafeeqapp.screens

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
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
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
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.Countdown
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import kotlin.math.PI
import kotlin.math.sin
import kotlin.random.Random

/** The banner's full height; Home folds it away as the list scrolls. */
val CountdownHeight: Dp = 124.dp

/** The top of the sky; the app bar takes this colour above the banner. */
val NightSkyTop = Color(0xFF0C1A36)
private val skyTop = NightSkyTop
private val skyMid = Color(0xFF1D2C55)
private val skyBottom = Color(0xFF3A3560)
private val moonGold = Color(0xFFF6DC9B)
val NightInk = Color(0xFFFBEBC4)
private val ink = NightInk
private val inkSoft = Color(0xFFE9CF93)
private val lanternGold = Color(0xFFC9A75A)
private val lanternLine = Color(0xFFB88E3E)
private val lanternGlow = Color(0xFFF6C76B)

/**
 * A night sky that grows out of the app bar: stars twinkle, the crescent
 * glows, a lantern sways and flickers, and the time left rolls up in gold.
 * Once the occasion begins it greets instead.
 */
@Composable
fun CountdownBanner(state: Countdown.State, second: Int, modifier: Modifier = Modifier) {
    val still = reducedMotion()
    val rtl = LocalLayoutDirection.current == LayoutDirection.Rtl
    val motion = rememberInfiniteTransition(label = "sky")
    val time by motion.animateFloat(0f, 1f, infiniteRepeatable(tween(12_000, easing = LinearEasing)), label = "time")
    val swing by motion.animateFloat(-6f, 6f, infiniteRepeatable(tween(2_000, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "swing")
    val flicker by motion.animateFloat(.72f, 1f, infiniteRepeatable(tween(1_100, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "flicker")
    val stars = remember {
        val r = Random(1448)
        List(40) { Star(r.nextFloat(), r.nextFloat() * .78f, if (r.nextFloat() < .2f) 1.5f else 1f, r.nextFloat()) }
    }

    Box(
        modifier
            .fillMaxWidth()
            .height(CountdownHeight)
            .clip(RoundedCornerShape(bottomStart = 26.dp, bottomEnd = 26.dp))
            .background(Brush.verticalGradient(0f to skyTop, .6f to skyMid, 1f to skyBottom)),
    ) {
        // Stars and the crescent, redrawn each frame without recomposing.
        Canvas(Modifier.fillMaxSize()) {
            val t = if (still) .25f else time
            stars.forEach { s ->
                val tw = .5f + .5f * sin((t * 4 + s.phase) * 2 * PI).toFloat()
                // A faint twinkle: from nothing up to 20%.
                drawCircle(Color.White.copy(alpha = .2f * tw), s.size.dp.toPx() * (.7f + .5f * tw), Offset(s.x * size.width, s.y * size.height))
            }
            val r = 14.dp.toPx()
            val c = Offset(if (rtl) 32.dp.toPx() else size.width - 32.dp.toPx(), 30.dp.toPx())
            drawCircle(Brush.radialGradient(listOf(moonGold.copy(alpha = .35f), Color.Transparent), c, r * 2.4f), r * 2.4f, c)
            // A waxing crescent: the moon's disc minus an offset disc, so the glow behind stays whole.
            val crescent = Path().apply {
                op(
                    Path().apply { addOval(Rect(c, r)) },
                    Path().apply { addOval(Rect(c + Offset(-r * .48f, -r * .22f), r * .92f)) },
                    PathOperation.Difference,
                )
            }
            drawPath(crescent, moonGold)
        }
        Lantern(
            Modifier
                .align(if (rtl) Alignment.TopEnd else Alignment.TopStart)
                .padding(horizontal = 12.dp)
                .size(30.dp, 76.dp)
                .graphicsLayer {
                    rotationZ = if (still) 0f else swing
                    transformOrigin = TransformOrigin(.5f, 0f)
                },
            glow = if (still) 1f else flicker,
        )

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
                    TimePart(secs / 86_400, R.string.countdownDays, still, pad = false)
                    Colon(colon)
                    TimePart(secs % 86_400 / 3_600, R.string.countdownHours, still)
                    Colon(colon)
                    TimePart(secs % 3_600 / 60, R.string.countdownMinutes, still)
                    Colon(colon)
                    TimePart(secs % 60, R.string.countdownSeconds, still)
                }
            }
        }
    }
}

private class Star(val x: Float, val y: Float, val size: Float, val phase: Float)

private val glowText = TextStyle(shadow = Shadow(moonGold.copy(alpha = .55f), Offset.Zero, 24f), fontFeatureSettings = "tnum")

/** One number that rolls up into place when it changes. */
@Composable
private fun TimePart(value: Long, label: Int, still: Boolean, pad: Boolean = true) {
    val text = localNumber(value.toInt()).let { if (pad && value < 10) localNumber(0) + it else it }
    Column(Modifier.width(54.dp), horizontalAlignment = Alignment.CenterHorizontally) {
        AnimatedContent(
            text,
            transitionSpec = {
                // No clipping, so the numbers' glow is never cut into a box while rolling.
                (
                    if (still) fadeIn(tween(0)) togetherWith fadeOut(tween(0))
                    else (slideInVertically(tween(450, easing = AppMotion.easeOut)) { it } + fadeIn(tween(450))) togetherWith
                        (slideOutVertically(tween(450, easing = AppMotion.easeOut)) { -it } + fadeOut(tween(300)))
                    ).using(SizeTransform(clip = false))
            },
            label = "roll",
        ) { Txt(it, style(30.sp, ink, FontWeight.SemiBold).merge(glowText), maxLines = 1) }
        Txt(tr(label).uppercase(), style(10.sp, ink.copy(alpha = .7f)).copy(letterSpacing = 1.2.sp), maxLines = 1)
    }
}

@Composable
private fun Colon(alpha: Float) {
    Txt(":", style(26.sp, ink.copy(alpha = alpha)), Modifier.padding(top = 2.dp))
}

/** A hanging lantern (fanoos) drawn on a 44 x 110 grid; the Ramadan splash hangs one too. */
@Composable
internal fun Lantern(modifier: Modifier, glow: Float) {
    Canvas(modifier) {
        val k = size.width / 44f
        scale(k, k, pivot = Offset.Zero) {
            drawLine(lanternGold, Offset(22f, 0f), Offset(22f, 34f), 1.5f)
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
