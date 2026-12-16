package com.satechdev.rafeeqapp.ui

import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.BlendMode
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.CompositingStrategy
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp

/**
 * The Quran app's faint ground: eight-point stars (the Rub el Hizb) in a diagonal lattice, as in
 * mosque tiles, in [color] at [alpha], each tile [tile] square, a star on the middle line. With
 * [fadeFrom] (a fraction of the height) it is strongest there and fades out towards the edges.
 */
@Composable
fun StarPattern(color: Color, alpha: Float, modifier: Modifier, tile: Dp = 94.dp, fadeFrom: Float? = null) {
    // One tile, 100 units square: a star in its middle and one at its corner, joined along the diagonals.
    val shape = remember {
        fun Path.square(cx: Float, cy: Float, turn: Boolean) {
            val r = 17f
            val pts = if (turn) listOf(0f to -r * 1.4142f, r * 1.4142f to 0f, 0f to r * 1.4142f, -r * 1.4142f to 0f)
            else listOf(-r to -r, r to -r, r to r, -r to r)
            moveTo(cx + pts[0].first, cy + pts[0].second)
            pts.drop(1).forEach { (x, y) -> lineTo(cx + x, cy + y) }
            close()
        }
        val d = 24f / 1.4142f
        val e = (70.71f - 24f) / 1.4142f
        Path().apply {
            for ((cx, cy) in listOf(50f to 50f, 0f to 0f)) { square(cx, cy, false); square(cx, cy, true) }
            for ((ax, ay, bx, by) in listOf(
                listOf(50 - d, 50 - d, e, e), listOf(50 + d, 50 - d, 100 - e, e),
                listOf(50 - d, 50 + d, e, 100 - e), listOf(50 + d, 50 + d, 100 - e, 100 - e),
            )) { moveTo(ax, ay); lineTo(bx, by) }
        }
    }
    Canvas(modifier.graphicsLayer { this.alpha = alpha; compositingStrategy = CompositingStrategy.Offscreen }) {
        if (alpha <= 0f) return@Canvas
        val step = tile.toPx()
        val k = step / 100f
        val startX = (center.x - step / 2) % step - step
        var y = -step
        while (y < size.height + step) {
            var x = startX
            while (x < size.width + step) {
                withTransform({ translate(x, y); scale(k, k, Offset.Zero) }) { drawPath(shape, color, style = Stroke(2.2f)) }
                x += step
            }
            y += step
        }
        if (fadeFrom != null) {
            val focus = Offset(center.x, size.height * fadeFrom)
            val reach = size.width * 1.5f
            val full = size
            withTransform({ scale(1f, full.height * .75f / reach, focus) }) {
                drawRect(
                    Brush.radialGradient(0f to Color.Black, .25f to Color.Black, .75f to Color.Black.copy(alpha = .35f), 1f to Color.Transparent, center = focus, radius = reach),
                    topLeft = Offset(-reach, -reach * 4), size = Size(full.width + 2 * reach, reach * 8),
                    blendMode = BlendMode.DstIn,
                )
            }
        }
    }
}
