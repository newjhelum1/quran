package com.satechdev.rafeeqapp.screens

import androidx.annotation.StringRes
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Outline
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathOperation
import androidx.compose.ui.graphics.Shape
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.nativeCanvas
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import com.satechdev.rafeeqapp.R
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/** The picture's look, the same in every theme: what it is drawn on and the colours of its words. */
enum class PictureStyle(@StringRes val title: Int, val colors: List<Color>, val ink: Color, val sub: Color) {
    Paper(R.string.stylePaper, listOf(Color(0xFFFFFFFF), Color(0xFFF2F2F6)), Color(0xFF111114), Color(0xFF5B5B63)),
    Vintage(R.string.styleVintage, listOf(Color(0xFFF1E0BC), Color(0xFFDCC195)), Color(0xFF3B2814), Color(0xFF6B4E2E)),
    Torn(R.string.styleTorn, listOf(Color(0xFFF1E0BC), Color(0xFFDCC195)), Color(0xFF3B2814), Color(0xFF6B4E2E)),
    Manuscript(R.string.styleManuscript, listOf(Color(0xFFF1E0BC), Color(0xFFDCC195)), Color(0xFF2F1F0E), Color(0xFF6B4E2E)),
    Watercolor(R.string.styleWatercolor, listOf(Color(0xFFFFFDF8), Color(0xFFFBF6EE)), Color(0xFF1E2A33), Color(0xFF4A5560)),
    Night(R.string.styleNight, listOf(Color(0xFF23232A), Color(0xFF0B0B0F)), Color.White, Color.White.copy(alpha = .78f)),
    Starry(R.string.styleStarry, listOf(Color(0xFF0B1238), Color(0xFF25124A)), Color.White, Color.White.copy(alpha = .78f)),
    Geometric(R.string.styleGeometric, listOf(Color(0xFF10304A), Color(0xFF081A2A)), Color.White, Color(0xFFE6D29E)),
    Emerald(R.string.styleEmerald, listOf(Color(0xFF0E6B63), Color(0xFF063F3A)), Color.White, Color.White.copy(alpha = .78f)),
    Royal(R.string.styleRoyal, listOf(Color(0xFF2952DB), Color(0xFF7D3DD9)), Color.White, Color.White.copy(alpha = .78f)),
    Sand(R.string.styleSand, listOf(Color(0xFFF7EEDF), Color(0xFFEADBC1)), Color(0xFF3A2D1E), Color(0xFF6E5B43));

    /** How far in from the edge the words keep, for a picture of shortest side [side]: inside the torn sheet or the manuscript's frame. */
    fun inset(side: Float): Float = when (this) {
        Torn -> side * .07f
        Manuscript -> side * .075f
        else -> 0f
    }

    /** Drawn on nothing: the torn sheet, its edges against whatever it is shared onto. */
    val transparent get() = this == Torn

    companion object {
        fun of(stored: String?) = entries.firstOrNull { it.name == stored } ?: Paper
    }
}

/** The picture's shape: square, portrait (4:5, a feed post), a story (9:16) or wide (16:9). */
enum class PictureRatio(val label: String, val value: Float) {
    Square("1:1", 1f), Portrait("4:5", 4f / 5f), Story("9:16", 9f / 16f), Wide("16:9", 16f / 9f);

    /** The largest picture of this shape that fits in [width] × [height]. */
    fun fit(width: Float, height: Float): Pair<Float, Float> {
        val h = min(height, width / value)
        return h * value to h
    }

    companion object {
        fun of(stored: String?) = entries.firstOrNull { it.name == stored } ?: Square
    }
}

/** What a picture is drawn on, in its style. */
@Composable
fun PictureBackdrop(style: PictureStyle, modifier: Modifier = Modifier) {
    when (style) {
        PictureStyle.Vintage -> Canvas(modifier.fillMaxSize()) { agedPaper(light = false) }
        PictureStyle.Torn -> TornPaper(modifier)
        PictureStyle.Manuscript -> Canvas(modifier.fillMaxSize()) { agedPaper(light = true); manuscriptFrame() }
        PictureStyle.Watercolor -> Canvas(modifier.fillMaxSize()) { watercolor() }
        PictureStyle.Starry -> Canvas(modifier.fillMaxSize()) { starryNight() }
        PictureStyle.Geometric -> Canvas(modifier.fillMaxSize()) { geometricStars() }
        else -> Box(modifier.fillMaxSize().background(Brush.linearGradient(style.colors)))
    }
}

/** A fixed sequence of numbers between 0 and 1, so a picture comes out the same every time, and a shared one as its preview was. */
private class Seeded(private var state: Long) {
    fun next(): Float {
        state = state * 6364136223846793005L + 1442695040888963407L
        return (state ushr 33).toFloat() / (Int.MAX_VALUE.toFloat())
    }
}

private fun DrawScope.radial(center: Offset, radius: Float, stops: Array<Pair<Float, Color>>) {
    if (radius <= 0f) return
    drawCircle(Brush.radialGradient(*stops, center = center, radius = radius), radius, center)
}

/** Old paper: a warm parchment gradient, a fine grain, a few faint stains and a darker rim. */
private fun DrawScope.agedPaper(light: Boolean) {
    val base = if (light) listOf(Color(0xFFF6EBD2), Color(0xFFE6D2AC)) else listOf(Color(0xFFF1E0BC), Color(0xFFDCC195))
    val side = min(size.width, size.height)
    drawRect(Brush.linearGradient(base, Offset.Zero, Offset(size.width, size.height)))
    for ((x, y, r, a) in listOf(Quad(.18f, .22f, .28f, .10f), Quad(.82f, .70f, .34f, .09f), Quad(.62f, .12f, .18f, .07f), Quad(.30f, .86f, .22f, .08f))) {
        radial(Offset(x * size.width, y * size.height), r * side, arrayOf(0f to Color(0xFF8A5A22).copy(alpha = a), 1f to Color.Transparent))
    }
    val random = Seeded(-0x61c8864680b583ebL)
    val px = density
    repeat((size.width * size.height / (90 * px * px)).toInt()) {
        val x = random.next() * size.width
        val y = random.next() * size.height
        val r = (.3f + random.next() * .9f) * px
        val dark = random.next() > .35f
        val color = if (dark) Color(0xFF6B4520).copy(alpha = .05f + random.next() * .10f) else Color.White.copy(alpha = .10f + random.next() * .15f)
        drawCircle(color, r / 2, Offset(x, y))
    }
    drawRect(
        Brush.radialGradient(
            0f to Color.Transparent, .55f to Color.Transparent, 1f to Color(0xFF7A4E1E).copy(alpha = if (light) .22f else .32f),
            center = Offset(size.width / 2, size.height / 2), radius = max(size.width, size.height) * .75f,
        ),
    )
}

private data class Quad(val a: Float, val b: Float, val c: Float, val d: Float)

/** A sheet of old paper torn out, ragged all the way round, on nothing at all, with its pale fibres along the edge and a soft shadow. */
@Composable
private fun TornPaper(modifier: Modifier) {
    BoxWithConstraints(modifier.fillMaxSize()) {
        val side = min(maxWidth.value, maxHeight.value)
        Box(
            Modifier.fillMaxSize().padding((side * .025f).dp)
                .drawBehind {
                    // The shadow: the torn outline, blurred, a little below.
                    val outline = tornPath(Size(size.width, size.height))
                    drawIntoCanvasShadow(outline, side * .018f * density, side * .008f * density)
                }
                .clip(TornShape)
                .drawBehind {
                    agedPaper(light = true)
                    drawPath(tornPath(size), Color(0xFFFBF4E2), style = Stroke(max(1f, side * .005f * density) * 2))
                },
        )
    }
}

private fun DrawScope.drawIntoCanvasShadow(path: Path, blur: Float, dy: Float) {
    val paint = android.graphics.Paint().apply {
        isAntiAlias = true
        // The sheet's own colour: the sheet itself covers it, so only the shadow shows.
        color = 0xFFF6EBD2.toInt()
        setShadowLayer(blur, 0f, dy, Color.Black.copy(alpha = .35f).toArgb())
    }
    val p = path.asAndroid()
    drawContext.canvas.nativeCanvas.drawPath(p, paint)
}

private fun Path.asAndroid(): android.graphics.Path = (this as androidx.compose.ui.graphics.AndroidPath).internalPath

private object TornShape : Shape {
    override fun createOutline(size: Size, layoutDirection: LayoutDirection, density: Density) = Outline.Generic(tornPath(size))
}

/** The outline of a torn sheet: every edge ragged, wandering in and out a little, with a few deeper bites here and there. */
private fun tornPath(size: Size): Path {
    val side = min(size.width, size.height)
    val random = Seeded(0xC0FFEE)
    val corners = listOf(Offset(0f, 0f), Offset(size.width, 0f), Offset(size.width, size.height), Offset(0f, size.height))
    val inward = listOf(Offset(0f, 1f), Offset(-1f, 0f), Offset(0f, -1f), Offset(1f, 0f))
    val bites = listOf(Quad(0f, .72f, .09f, .055f), Quad(1f, .30f, .06f, .04f), Quad(2f, .18f, .11f, .06f), Quad(3f, .58f, .07f, .035f))
    val path = Path()
    var first = true
    for (edge in 0 until 4) {
        val a = corners[edge]
        val b = corners[(edge + 1) % 4]
        val n = inward[edge]
        val length = hypot(b.x - a.x, b.y - a.y)
        val steps = max((length / max(side, 1f) * 110).toInt(), 40)
        var walk = side * .012f
        for (i in 0 until steps) {
            val t = i.toFloat() / steps
            walk = (walk + (random.next() - .5f) * side * .006f).coerceIn(side * .004f, side * .03f)
            var depth = walk + random.next() * side * .004f
            for (bite in bites) if (bite.a.toInt() == edge) {
                val reach = 1 - abs(t - bite.b) / bite.c
                if (reach > 0) depth += bite.d * side * reach * (.75f + random.next() * .25f)
            }
            val corner = min(t, 1 - t)
            if (corner < .05f) depth += (.05f - corner) * side * .5f
            val x = a.x + (b.x - a.x) * t + n.x * depth
            val y = a.y + (b.y - a.y) * t + n.y * depth
            if (first) { path.moveTo(x, y); first = false } else path.lineTo(x, y)
        }
    }
    path.close()
    return path
}

/** An old manuscript page's ruled double frame, with a small ornament at each corner. */
private fun DrawScope.manuscriptFrame() {
    val side = min(size.width, size.height)
    val ink = Color(0xFF7A5523)
    val o = side * .035f
    val outer = Rect(o, o, size.width - o, size.height - o)
    val i = side * .013f
    val inner = Rect(outer.left + i, outer.top + i, outer.right - i, outer.bottom - i)
    drawRect(ink.copy(alpha = .85f), outer.topLeft, outer.size, style = Stroke(side * .006f))
    drawRect(ink.copy(alpha = .7f), inner.topLeft, inner.size, style = Stroke(side * .0022f))
    for (c in listOf(outer.topLeft, outer.topRight, outer.bottomRight, outer.bottomLeft)) {
        val r = side * .024f
        val diamond = Path().apply {
            moveTo(c.x, c.y - r); lineTo(c.x + r, c.y); lineTo(c.x, c.y + r); lineTo(c.x - r, c.y); close()
        }
        drawPath(diamond, Color(0xFFF1E3C4))
        drawPath(diamond, ink, style = Stroke(side * .004f))
        drawCircle(ink, r * .32f, c)
    }
}

/** Soft washes of colour bleeding into white paper. */
private fun DrawScope.watercolor() {
    val side = max(size.width, size.height)
    drawRect(Color(0xFFFFFDF8))
    val washes = listOf(
        Triple(Offset(.12f, .16f), .55f, Color(0xFF7FC8C0).copy(alpha = .38f)),
        Triple(Offset(.88f, .26f), .50f, Color(0xFFF6B89A).copy(alpha = .34f)),
        Triple(Offset(.74f, .92f), .58f, Color(0xFFB9A7E8).copy(alpha = .32f)),
        Triple(Offset(.16f, .88f), .42f, Color(0xFFF3DD8C).copy(alpha = .26f)),
    )
    for ((at, r, color) in washes) {
        radial(Offset(at.x * size.width, at.y * size.height), r * side, arrayOf(0f to color, .45f to color.copy(alpha = color.alpha * .5f), 1f to Color.Transparent))
    }
    val random = Seeded(0xABCDEF)
    val px = density
    repeat((size.width * size.height / (140 * px * px)).toInt()) {
        drawCircle(Color.Black.copy(alpha = .03f), .4f * px, Offset(random.next() * size.width, random.next() * size.height))
    }
}

/** A deep night sky: scattered stars, a few bright ones glowing, and a thin crescent. */
private fun DrawScope.starryNight() {
    val side = min(size.width, size.height)
    val px = density
    drawRect(Brush.linearGradient(PictureStyle.Starry.colors, Offset.Zero, Offset(size.width, size.height)))
    val random = Seeded(0x5EED)
    for (i in 0 until (size.width * size.height / (1400 * px * px)).toInt()) {
        val x = random.next() * size.width
        val y = random.next() * size.height
        val bright = i % 14 == 0
        val r = (if (bright) 1.6f + random.next() * 1.2f else .5f + random.next() * 1f) * px
        if (bright) radial(Offset(x, y), r * 4, arrayOf(0f to Color.White.copy(alpha = .35f), 1f to Color.Transparent))
        drawCircle(Color.White.copy(alpha = .4f + random.next() * .6f), r / 2, Offset(x, y))
    }
    val r = side * .04f
    val c = Offset(size.width / 2, side * .075f)
    val moon = Path().apply {
        op(
            Path().apply { addOval(Rect(c, r)) },
            Path().apply { addOval(Rect(c.x - r * .55f, c.y - r * 1.15f, c.x - r * .55f + r * 2, c.y - r * 1.15f + r * 2)) },
            PathOperation.Difference,
        )
    }
    drawPath(moon, Color(0xFFF5E6B8))
}

/** Deep blue tiled with eight-pointed stars in faint gold, as on old tiles and doors. */
private fun DrawScope.geometricStars() {
    val side = min(size.width, size.height)
    drawRect(Brush.linearGradient(PictureStyle.Geometric.colors, Offset.Zero, Offset(size.width, size.height)))
    val gold = Color(0xFFD9B86A)
    val step = side / 5
    val half = step * .3f
    var y = -step / 2
    var row = 0
    while (y < size.height + step) {
        var x = (if (row % 2 == 0) 0f else step / 2) - step / 2
        while (x < size.width + step) {
            for (turn in listOf(0.0, Math.PI / 4)) {
                val square = Path()
                for (k in 0 until 4) {
                    val angle = turn + k * Math.PI / 2 + Math.PI / 4
                    val px = x + (cos(angle) * half * 1.414).toFloat()
                    val py = y + (sin(angle) * half * 1.414).toFloat()
                    if (k == 0) square.moveTo(px, py) else square.lineTo(px, py)
                }
                square.close()
                drawPath(square, gold.copy(alpha = .22f), style = Stroke(max(.6f * density, side * .0025f)))
            }
            drawCircle(gold.copy(alpha = .25f), half * .18f, Offset(x, y))
            x += step
        }
        y += step / 2
        row++
    }
    radial(Offset(size.width / 2, size.height / 2), side * .55f, arrayOf(0f to Color(0xFF10304A).copy(alpha = .85f), 1f to Color.Transparent))
}
