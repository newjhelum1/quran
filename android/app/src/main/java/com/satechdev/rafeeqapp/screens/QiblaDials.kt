package com.satechdev.rafeeqapp.screens

import androidx.annotation.StringRes
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.drawText
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.rememberTextMeasurer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Sheets
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.localNumber
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.sin

/** How the Qibla compass is drawn, chosen from the Qibla tab and kept (the same key as on iOS). */
enum class QiblaStyle(@StringRes val label: Int, val glyph: Glyph) {
    /** A large reading in the middle of a ring of directions with no edge, fading away toward the bottom. */
    Halo(R.string.qiblaStyleHalo, Glyph.DonutLarge),
    /** A heading tape across the screen under a large reading. */
    Horizon(R.string.qiblaStyleHorizon, Glyph.Straighten);

    val stored get() = name.lowercase()

    companion object {
        private const val KEY = "qibla.style"
        private var chosen by mutableStateOf<QiblaStyle?>(null)

        val current: QiblaStyle get() = chosen ?: entries.firstOrNull { it.stored == Settings.string(KEY) } ?: Halo

        fun choose(style: QiblaStyle) {
            chosen = style
            Settings.setString(KEY, style.stored)
        }
    }
}

/** Degrees from the Qibla, -180 to 180; negative means turn left. */
internal fun qiblaGap(heading: Float, bearing: Float) = ((bearing - heading) % 360 + 540) % 360 - 180

/** The point of the compass a heading faces: N, NE, E and so on. */
internal fun compassPoint(degrees: Float): String {
    val names = listOf("N", "NE", "E", "SE", "S", "SW", "W", "NW")
    return names[((normalize(degrees.toDouble()) + 22.5) / 45).toInt() % 8]
}

private val CompassRed = Color(0xFFE5534B)

/**
 * A compass scale turning with the phone while its writing stays upright: a tick every 2
 * degrees, longer every 10, figures every 30 and the four directions (N in [north]). [fade]
 * dims the scale toward the bottom of the circle.
 */
@Composable
internal fun CompassScale(heading: Float, ink: Color, north: Color, modifier: Modifier = Modifier, fade: Boolean = false, labelRadius: Float = .74f) {
    val measurer = rememberTextMeasurer()
    Canvas(modifier) {
        val outer = size.minDimension / 2 - 2.dp.toPx()
        fun strength(a: Double) = if (fade) .08 + .92 * ((1 + cos(a)) / 2).pow(1.6) else 1.0
        for (i in 0 until 180) {
            val a = (i * 2 - heading) * PI / 180
            val major = i % 5 == 0
            val length = outer * if (major) .085f else .045f
            val dir = Offset(sin(a).toFloat(), -cos(a).toFloat())
            val color = if (i == 0) north else ink.copy(alpha = ((if (major) .8 else .32) * strength(a)).toFloat())
            drawLine(color, center + dir * (outer - length), center + dir * outer, (if (major) 1.8f else 1f).dp.toPx(), StrokeCap.Round)
        }
        val names = mapOf(0 to "N", 90 to "E", 180 to "S", 270 to "W")
        for (degree in 0 until 360 step 30) {
            val a = (degree - heading) * PI / 180
            val cardinal = degree % 90 == 0
            val r = outer * if (cardinal) labelRadius - .02f else labelRadius + .03f
            val color = if (degree == 0) north else ink.copy(alpha = ((if (cardinal) 1.0 else .5) * strength(a)).toFloat())
            val text = measurer.measure(
                names[degree] ?: "$degree",
                TextStyle(fontSize = (outer * if (cardinal) .13f else .07f).toSp(), fontWeight = if (cardinal) FontWeight.SemiBold else FontWeight.Medium, color = color),
            )
            val at = Offset(center.x + r * sin(a).toFloat(), center.y - r * cos(a).toFloat())
            drawText(text, topLeft = at - Offset(text.size.width / 2f, text.size.height / 2f))
        }
    }
}

/** The Kaaba on a compass, [size] across; green and a little larger once facing it. */
@Composable
private fun KaabaMarker(size: Dp, facing: Boolean, modifier: Modifier = Modifier) {
    val p = palette
    val green = compassGreenColor()
    val still = reducedMotion()
    val scale by animateFloatAsState(if (facing) 1.12f else 1f, if (still) tween(0) else spring(dampingRatio = .55f, stiffness = 420f), label = "kaaba")
    val tint by animateColorAsState(if (facing) green else p.title, tween(250), label = "kaabaTint")
    Box(modifier.size(size).graphicsLayer { scaleX = scale; scaleY = scale }, contentAlignment = Alignment.Center) {
        AppIcon(Glyph.KaabaSolid, tint, size * .85f)
    }
}

/** Under a compass: how far there is still to turn and which way, or a green tick on the Qibla. */
@Composable
private fun TurnPill(off: Float, facing: Boolean) {
    val p = palette
    val green = compassGreenColor()
    val fill by animateColorAsState(if (facing) green else p.card, tween(250), label = "pill")
    val ink = if (facing) Color.White else p.title
    Row(
        Modifier.clip(RoundedCornerShape(50)).background(fill).padding(horizontal = 18.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (facing) {
            AppIcon(Glyph.CheckCircle, ink, 20.dp)
        } else {
            AppIcon(if (off < 0) Glyph.ArrowBack else Glyph.ArrowForward, ink, 18.dp)
            Spacer(Modifier.width(8.dp))
            Txt("${localNumber(abs(off).roundToInt())}°", style(17.sp, ink, FontWeight.SemiBold))
        }
    }
}

/** The colour of being on the Qibla: Rafeeq's green, or the Quran app's blue. */
@Composable
internal fun compassGreenColor() = when {
    com.satechdev.rafeeqapp.BuildConfig.QURAN -> if (palette.dark) Color(0xFF6F93F0) else Color(0xFF1E3A8A)
    else -> if (palette.dark) Color(0xFF43807A) else Color(0xFF07524E)
}

/**
 * The Halo look (the default): a large reading in the middle of a ring of directions with no
 * edge, crisp at the top and fading away toward the bottom. The Kaaba rides outside the ring
 * and a faint arc shows how far there is to turn; under it a pill gives the degrees left and
 * turns into a green tick on the Qibla.
 */
@Composable
internal fun HaloDial(size: Dp, heading: Float, bearing: Float, facing: Boolean) {
    val p = palette
    val green = compassGreenColor()
    val off = qiblaGap(heading, bearing)
    val dial = size * .86f
    val scale = dial * .8f
    androidx.compose.runtime.CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Box(Modifier.size(dial), contentAlignment = Alignment.Center) {
                CompassScale(heading, p.title, CompassRed, Modifier.size(scale), fade = true, labelRadius = .76f)
                // How far there is still to turn, along the ring.
                if (!facing) {
                    Canvas(Modifier.size(scale + 14.dp)) {
                        val stroke = 3.dp.toPx()
                        drawArc(
                            Brush.verticalGradient(listOf(green.copy(alpha = .7f), green.copy(alpha = .15f))),
                            -90f, off, false, Offset(stroke / 2, stroke / 2), Size(this.size.width - stroke, this.size.height - stroke),
                            style = Stroke(stroke, cap = StrokeCap.Round),
                        )
                    }
                }
                // The fixed mark: where the phone points.
                Box(
                    Modifier.offset(y = -scale / 2 + dial * .02f).size(4.dp, dial * .07f)
                        .clip(RoundedCornerShape(50)).background(if (facing) green else p.accent),
                )
                // The Kaaba just outside the ring, upright, at its bearing.
                val a = off * PI / 180
                val r = scale / 2 + dial * .07f
                KaabaMarker(dial * .11f, facing, Modifier.offset(r * sin(a).toFloat(), -r * cos(a).toFloat()))
                // The reading.
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Row(verticalAlignment = Alignment.Top) {
                        Txt("${(heading.roundToInt()) % 360}", style((dial.value * .2f).sp, p.title, FontWeight.Light))
                        Txt("°", style((dial.value * .09f).sp, p.title, FontWeight.Light))
                    }
                    Txt(compassPoint(heading), style((dial.value * .055f).sp, p.subtitle, FontWeight.SemiBold))
                }
            }
            Spacer(Modifier.height(14.dp))
            TurnPill(off, facing)
        }
    }
}

/**
 * The Horizon look: the heading in large light figures, and a tape of the directions sliding
 * under a fixed line as the phone turns, the Kaaba riding on it. On the Qibla the Kaaba reaches
 * the line and the reading and the line turn green.
 */
@Composable
internal fun HorizonDial(width: Dp, heading: Float, bearing: Float, facing: Boolean) {
    val p = palette
    val green = compassGreenColor()
    val off = qiblaGap(heading, bearing)
    val reading by animateColorAsState(if (facing) green else p.title, tween(250), label = "reading")
    val measurer = rememberTextMeasurer()
    val span = 100f
    androidx.compose.runtime.CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Row(verticalAlignment = Alignment.Top) {
                Txt("${(heading.roundToInt()) % 360}", style(minOf(width.value * .26f, 104f).sp, reading, FontWeight.Light))
                Txt("°", style(minOf(width.value * .12f, 48f).sp, reading, FontWeight.Light))
            }
            Txt(compassPoint(heading), style(20.sp, p.subtitle, FontWeight.SemiBold))
            Spacer(Modifier.height(18.dp))
            Box(Modifier.size(width, 118.dp)) {
                Canvas(
                    Modifier.size(width, 118.dp)
                        .graphicsLayer { compositingStrategy = CompositingStrategy.Offscreen }
                        .drawWithContent {
                            drawContent()
                            // The tape fades out at both ends.
                            drawRect(
                                Brush.horizontalGradient(0f to Color.Transparent, .18f to Color.Black, .82f to Color.Black, 1f to Color.Transparent),
                                blendMode = BlendMode.DstIn,
                            )
                        },
                ) {
                    val perDegree = size.width / span
                    val mid = size.width / 2
                    val base = size.height - 18.dp.toPx()
                    val first = kotlin.math.floor(heading - span / 2).toInt()
                    val names = mapOf(0 to "N", 90 to "E", 180 to "S", 270 to "W")
                    for (degree in first..(first + span.toInt() + 1)) {
                        if (degree % 5 != 0) continue
                        val x = mid + (degree - heading) * perDegree
                        val d = ((degree % 360) + 360) % 360
                        val cardinal = d % 90 == 0
                        val labelled = d % 15 == 0
                        val length = (if (cardinal) 26 else if (labelled) 18 else 10).dp.toPx()
                        drawLine(
                            p.title.copy(alpha = if (cardinal) .9f else if (labelled) .6f else .3f),
                            Offset(x, base), Offset(x, base - length), (if (cardinal) 2f else 1.2f).dp.toPx(),
                        )
                        if (labelled) {
                            val text = measurer.measure(
                                names[d] ?: "$d",
                                TextStyle(
                                    fontSize = if (cardinal) 17.sp else 12.sp,
                                    fontWeight = if (cardinal) FontWeight.Bold else FontWeight.Medium,
                                    color = if (d == 0) CompassRed else p.title.copy(alpha = if (cardinal) 1f else .6f),
                                ),
                            )
                            drawText(text, topLeft = Offset(x - text.size.width / 2f, base + 10.dp.toPx() - text.size.height / 2f))
                        }
                    }
                    // The fixed line: where the phone points.
                    drawLine(if (facing) green else p.accent, Offset(mid, 40.dp.toPx()), Offset(mid, base + 2.dp.toPx()), 3.dp.toPx(), StrokeCap.Round)
                }
                // The Kaaba on the tape, or at the edge pointing the way when it is out of sight.
                val inSight = abs(off) < span / 2 - 4
                val perDegree = width.value / span
                val kx = if (inSight) width.value / 2 + off * perDegree else if (off < 0) 18f else width.value - 18f
                KaabaMarker(36.dp, facing, Modifier.offset((kx - 18).dp, 4.dp))
                if (!inSight) {
                    AppIcon(if (off < 0) Glyph.ArrowBack else Glyph.ArrowForward, p.subtitle, 16.dp, Modifier.offset((kx - 8).dp, 42.dp))
                }
            }
            Spacer(Modifier.height(18.dp))
            TurnPill(off, facing)
        }
    }
}

/** A phone tracing a figure 8, the motion that calibrates the compass; still, with the path alone, under reduced motion. */
@Composable
private fun FigureEight() {
    val p = palette
    val still = reducedMotion()
    val time = rememberInfiniteTransition(label = "figure8")
    val moving by time.animateFloat(0f, (2 * PI).toFloat(), infiniteRepeatable(tween(3000, easing = LinearEasing)), label = "t")
    val t = if (still) (PI / 4).toFloat() else moving
    val density = LocalDensity.current
    androidx.compose.foundation.layout.BoxWithConstraints(Modifier.fillMaxWidth().height(150.dp)) {
        val w = constraints.maxWidth.toFloat()
        val h = constraints.maxHeight.toFloat()
        fun point(t: Double) = Offset(w / 2 + w * .36f * sin(t).toFloat(), h / 2 + h * .34f * 2 * (sin(t) * cos(t)).toFloat())
        Canvas(Modifier.matchParentSize()) {
            val path = Path()
            path.moveTo(point(0.0).x, point(0.0).y)
            for (i in 1..120) point(i / 120.0 * 2 * PI).let { path.lineTo(it.x, it.y) }
            drawPath(path, p.accent.copy(alpha = .35f), style = Stroke(3.dp.toPx(), cap = StrokeCap.Round, pathEffect = PathEffect.dashPathEffect(floatArrayOf(6.dp.toPx(), 8.dp.toPx()))))
        }
        val here = point(t.toDouble())
        val ahead = point(t + .01)
        val tilt = Math.toDegrees(kotlin.math.atan2((ahead.y - here.y).toDouble(), (ahead.x - here.x).toDouble())).toFloat() * .35f
        with(density) {
            Box(Modifier.offset(here.x.toDp() - 20.dp, here.y.toDp() - 20.dp).size(40.dp).graphicsLayer { rotationZ = tilt }, contentAlignment = Alignment.Center) {
                AppIcon(Glyph.Smartphone, p.accent, 34.dp)
            }
        }
    }
}

/** The Qibla tab's style choice, in a sheet. */
fun showQiblaStyleSheet() = Sheets.show {
    SheetHeading(Glyph.Palette, tr(R.string.qiblaStyle))
    QiblaStyle.entries.forEach { option ->
        PickerTile(tr(option.label), selected = option == QiblaStyle.current) {
            QiblaStyle.choose(option)
            Sheets.close()
        }
        Spacer(Modifier.height(8.dp))
    }
}

/** How to use the compass, from the Qibla tab's info button or search: calibrating it with a figure 8 and what spoils it, then finding the Qibla on the dial. */
fun showQiblaGuide() = Sheets.show { QiblaGuideContent() }

@Composable
private fun ColumnScope.QiblaGuideContent() {
    SheetHeading(Glyph.Info, tr(R.string.qiblaGuide))
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(palette.card).padding(vertical = 4.dp)) {
        Box(Modifier.padding(horizontal = 16.dp, vertical = 8.dp)) { SectionTitle(tr(R.string.qiblaGuideCalibrate)) }
        FigureEight()
        GuideStep(Glyph.AllInclusive, tr(R.string.qiblaGuideFigure8))
        GuideStep(Glyph.Smartphone, tr(R.string.qiblaGuideFlat))
        GuideStep(Glyph.Warning, tr(R.string.qiblaGuideMetal))
        GuideStep(Glyph.LocationOn, tr(R.string.qiblaGuideLocation))
    }
    Spacer(Modifier.height(8.dp))
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(palette.card).padding(vertical = 4.dp)) {
        Box(Modifier.padding(horizontal = 16.dp, vertical = 8.dp)) { SectionTitle(tr(R.string.qiblaGuideFind)) }
        GuideStep(Glyph.RotateRight, tr(R.string.qiblaGuideTurn))
        GuideStep(Glyph.CheckCircleOutline, tr(R.string.qiblaGuideFacing))
        GuideStep(Glyph.Explore, tr(R.string.qiblaGuideBearing))
    }
}

@Composable
private fun GuideStep(icon: Glyph, text: String) {
    val p = palette
    Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp), verticalAlignment = Alignment.Top, horizontalArrangement = Arrangement.Start) {
        AppIcon(icon, p.accent, 22.dp)
        Spacer(Modifier.width(12.dp))
        Txt(text, style(15.sp, p.title, lineHeight = 1.3f), Modifier.weight(1f))
    }
}
