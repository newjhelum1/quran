package com.satechdev.rafeeqapp.screens

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.lerp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.BuildConfig
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.StatusBar
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppFonts
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.getValue
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathOperation
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.unit.Dp
import kotlin.random.Random
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.PI
import kotlin.math.sin

/** The launch colour, the same green as the system splash and the icon. */
private val green = Color(0xFF033736)
private val cream = Color(0xFFF5E5C8)

/**
 * Ramadan 2027: the splash wears the Ramadan icon's night sky, lantern, crescent and
 * ribbon. Set to false after Eid ul-Fitr, together with the icon in AndroidManifest.xml.
 */
private const val RAMADAN = true

/** The calligraphy's width over its height (splash_calligraphy.webp). */
private const val LOGO_RATIO = 401f / 311f

/**
 * The launch screen: the calligraphy springs in on the green, with the name,
 * version and "Powered by Sazen". Then it becomes Home: the green folds up
 * into the app bar, taking the bar's colour (the night sky while the
 * countdown shows), and the calligraphy flies to the bar's title and hands
 * over to it. Before onboarding it simply fades.
 */
@Composable
fun Splash(toHome: Boolean, onDone: () -> Unit) {
    val still = reducedMotion()
    val enter = remember { Animatable(if (still) 1f else 0f) }
    // The sky fades in over the system splash's plain green, so there is no seam.
    val sky = remember { Animatable(if (still || !RAMADAN) 1f else 0f) }
    val leave = remember { Animatable(0f) }
    val barColor = if (StatusBar.night) NightSkyTop else palette.background
    LaunchedEffect(Unit) {
        StatusBar.splash = true
        launch { enter.animateTo(1f, spring(dampingRatio = .62f, stiffness = Spring.StiffnessLow)) }
        launch { sky.animateTo(1f, tween(450)) }
        delay(if (still) 500 else 1_250)
        leave.animateTo(1f, tween(if (still) 250 else 720, easing = AppMotion.drawer)) {
            if (value > .5f) StatusBar.splash = false
        }
        StatusBar.splash = false
        onDone()
    }

    val rtl = Settings.language.rtl
    val statusTop = with(LocalDensity.current) { WindowInsets.statusBars.getTop(this).toDp() }
    BoxWithConstraints(
        Modifier.fillMaxSize().clickable(remember { MutableInteractionSource() }, indication = null) {},
    ) {
        val e = leave.value
        val fold = toHome && !still
        // The panel: full screen, folding into the app bar.
        val screenHeight = maxHeight
        val barHeight = statusTop + 56.dp
        val height = if (fold) lerp(maxHeight, barHeight, e) else maxHeight
        val corner = if (fold) (34 * sin(PI * e)).toFloat().dp else 0.dp
        val panelAlpha = if (fold) (1f - (e - .82f) / .18f).coerceIn(0f, 1f) else 1f - e
        Box(
            Modifier
                .fillMaxWidth()
                .height(height)
                .graphicsLayer { alpha = panelAlpha }
                .clip(RoundedCornerShape(bottomStart = corner, bottomEnd = corner))
                .background(if (fold) lerp(green, barColor, (e * 1.4f).coerceAtMost(1f)) else green),
        ) {
            if (RAMADAN) {
                // Behind the calligraphy; it hands over to the bar's colour as the panel folds.
                val skyAlpha = sky.value * (if (fold) (1f - e * 1.4f).coerceIn(0f, 1f) else 1f)
                RamadanSky(screenHeight, statusTop, still, Modifier.graphicsLayer { alpha = skyAlpha })
            }
        }

        // The calligraphy: from the middle of the screen to the bar's title.
        val logoHeight = 116.dp
        val logoWidth = logoHeight * LOGO_RATIO
        val endHeight = 24.dp
        val endWidth = endHeight * LOGO_RATIO
        val startX = (maxWidth - logoWidth) / 2
        val startY = maxHeight * .4f - logoHeight / 2
        val endX = if (rtl) maxWidth - 12.dp - endWidth - (logoWidth - endWidth) / 2 else 12.dp - (logoWidth - endWidth) / 2
        val endY = statusTop + 28.dp - logoHeight / 2
        val logoScale = if (fold) 1f + (endHeight / logoHeight - 1f) * e else 1f + .08f * e
        val logoAlpha = if (fold) (1f - (e - .7f) / .25f).coerceIn(0f, 1f) else 1f - e
        val logoColorShift = if (fold && !StatusBar.night) e else 0f
        Image(
            painterResource(R.drawable.splash_calligraphy),
            null,
            Modifier
                .offset(x = if (fold) lerp(startX, endX, e) else startX, y = if (fold) lerp(startY, endY, e) else startY)
                .width(logoWidth)
                .height(logoHeight)
                .graphicsLayer {
                    val s = logoScale * (.86f + .14f * enter.value)
                    scaleX = s
                    scaleY = s
                    alpha = logoAlpha * enter.value.coerceIn(0f, 1f)
                },
            colorFilter = if (logoColorShift > 0f) androidx.compose.ui.graphics.ColorFilter.tint(lerp(cream, palette.title, logoColorShift)) else null,
        )

        // The words go first, so only the calligraphy travels.
        val wordsAlpha = (1f - e * 3f).coerceIn(0f, 1f)
        Column(
            Modifier
                .fillMaxWidth()
                .offset(y = maxHeight * .4f + logoHeight / 2 + 22.dp)
                .graphicsLayer { alpha = wordsAlpha },
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            if (RAMADAN) {
                Rise(enter.value, 0) { Ribbon(tr(R.string.ramadanBadge)) }
                Spacer(Modifier.height(20.dp))
            }
            Rise(enter.value, 0) {
                Txt(tr(R.string.splashTagline), style(17.sp, cream, FontWeight.Medium, align = TextAlign.Center), Modifier.fillMaxWidth().padding(horizontal = 24.dp))
            }
            Spacer(Modifier.height(8.dp))
            Rise(enter.value, 1) {
                Txt(
                    tr(R.string.splashVersion, BuildConfig.VERSION_NAME),
                    style(12.sp, cream.copy(alpha = .55f), family = AppFonts.sans, align = TextAlign.Center),
                    Modifier.fillMaxWidth(),
                )
            }
        }
        Box(
            Modifier.align(Alignment.BottomCenter).navigationBarsPadding().padding(bottom = 28.dp).graphicsLayer { alpha = wordsAlpha },
        ) {
            Rise(enter.value, 2) {
                Txt(tr(R.string.poweredBySazen), style(12.sp, cream.copy(alpha = .6f), FontWeight.Medium, family = AppFonts.sans).copy(letterSpacing = 1.sp))
            }
        }
    }
}

/** Fades and lifts in, a little after the one before it. */
@Composable
private fun Rise(enter: Float, order: Int, content: @Composable () -> Unit) {
    val t = ((enter - .15f * order) / .7f).coerceIn(0f, 1f)
    Box(Modifier.graphicsLayer { alpha = t; translationY = 14.dp.toPx() * (1 - t) }) { content() }
}

private val skyTop = Color(0xFF1D2C55)
private val skyMid = Color(0xFF122247)
private val moonGold = Color(0xFFF2D98F)
private val ribbonGold = Color(0xFFD7B867)
private val ribbonTail = Color(0xFF9C7B35)
private val ribbonFold = Color(0xFF6E5524)
private val ribbonInk = Color(0xFF03312F)

private class SplashStar(val x: Float, val y: Float, val size: Float, val phase: Float)

/** The Ramadan icon's night: a sky over the green, twinkling stars, a crescent and a swaying lantern. */
@Composable
private fun RamadanSky(height: Dp, statusTop: Dp, still: Boolean, modifier: Modifier) {
    val rtl = Settings.language.rtl
    val motion = rememberInfiniteTransition(label = "ramadan")
    val time by motion.animateFloat(0f, 1f, infiniteRepeatable(tween(9_000, easing = LinearEasing)), label = "time")
    val swing by motion.animateFloat(-5f, 5f, infiniteRepeatable(tween(2_200, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "swing")
    val flicker by motion.animateFloat(.75f, 1f, infiniteRepeatable(tween(1_100, easing = FastOutSlowInEasing), RepeatMode.Reverse), label = "flicker")
    val stars = remember {
        val r = Random(1448)
        List(46) { SplashStar(r.nextFloat(), r.nextFloat() * .62f, if (r.nextFloat() < .25f) 1.6f else 1f, r.nextFloat()) }
    }
    Box(modifier.fillMaxWidth().height(height)) {
        Canvas(Modifier.fillMaxSize()) {
            drawRect(Brush.verticalGradient(0f to skyTop, .45f to skyMid, 1f to green))
            val t = if (still) .25f else time
            stars.forEach { s ->
                val tw = .5f + .5f * sin((t * 3 + s.phase) * 2 * PI).toFloat()
                drawCircle(moonGold.copy(alpha = .15f + .55f * tw), s.size.dp.toPx() * (.8f + .5f * tw), Offset(s.x * size.width, s.y * size.height))
            }
            val r = 26.dp.toPx()
            val c = Offset(if (rtl) 64.dp.toPx() else size.width - 64.dp.toPx(), statusTop.toPx() + 84.dp.toPx())
            drawCircle(Brush.radialGradient(listOf(moonGold.copy(alpha = .3f), Color.Transparent), c, r * 2.6f), r * 2.6f, c)
            val crescent = Path().apply {
                op(
                    Path().apply { addOval(Rect(c, r)) },
                    Path().apply { addOval(Rect(c + Offset(r * .42f, -r * .3f), r * .88f)) },
                    PathOperation.Difference,
                )
            }
            drawPath(crescent, moonGold)
            // The lantern's string, from the top of the screen down to where it swings.
            val x = (28.dp + 24.dp).toPx().let { if (rtl) size.width - it else it }
            drawLine(Color(0xFFC9A75A), Offset(x, 0f), Offset(x, statusTop.toPx()), 1.6.dp.toPx())
        }
        Lantern(
            Modifier
                .align(if (rtl) Alignment.TopEnd else Alignment.TopStart)
                .padding(horizontal = 28.dp)
                .offset(y = statusTop)
                .size(48.dp, 132.dp)
                .graphicsLayer {
                    rotationZ = if (still) 0f else swing
                    transformOrigin = TransformOrigin(.5f, 0f)
                },
            glow = if (still) 1f else flicker,
        )
    }
}

/** The Ramadan icon's ribbon: a gold band with folded tails behind it. */
@Composable
private fun Ribbon(text: String) {
    Box(
        Modifier
            .padding(horizontal = 28.dp, vertical = 6.dp)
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
                drawPath(tail(true), ribbonTail)
                drawPath(tail(false), ribbonTail)
                drawPath(Path().apply { moveTo(0f, h); lineTo(inset, h + drop); lineTo(inset, h); close() }, ribbonFold)
                drawPath(Path().apply { moveTo(w, h); lineTo(w - inset, h + drop); lineTo(w - inset, h); close() }, ribbonFold)
                drawRect(ribbonGold)
            }
            .padding(horizontal = 18.dp, vertical = 8.dp),
    ) {
        Txt(text, style(16.sp, ribbonInk, FontWeight.Bold).copy(letterSpacing = 1.4.sp), maxLines = 1)
    }
}
