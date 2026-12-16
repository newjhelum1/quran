package com.satechdev.rafeeqapp.ui

import android.content.Context
import androidx.compose.foundation.Canvas
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.drawscope.scale
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.vector.PathParser
import androidx.compose.ui.platform.LocalContext
import com.satechdev.rafeeqapp.BuildConfig
import com.satechdev.rafeeqapp.R
import kotlin.math.min

/**
 * The wordmark: Rafeeq's from assets/calligraphy.svg, the Quran app's "القرآن" from its flavor's
 * res/raw. Its one path is too long for a vector drawable, so it is read from res/raw once and kept.
 */
object Calligraphy {
    // The path's box: Rafeeq's SVG viewBox; the Quran app's "القرآن الكريم" (store/icons/quran_calligraphy.py)
    // is already at the origin, 1000 wide.
    val LEFT = if (BuildConfig.QURAN) 0f else 320f
    val TOP = if (BuildConfig.QURAN) 0f else 632f
    val WIDTH = if (BuildConfig.QURAN) 1000f else 1896f
    val HEIGHT = if (BuildConfig.QURAN) 1022.2f else 1448f

    @Volatile private var path: Path? = null

    fun path(context: Context): Path = path ?: synchronized(this) {
        path ?: run {
            val data = context.resources.openRawResource(R.raw.calligraphy_path).bufferedReader().use { it.readText() }
            PathParser().parsePathString(data).toPath().apply { fillType = PathFillType.EvenOdd }.also { path = it }
        }
    }
}

/** The round "القرآن الكريم" of the Qur'an tab, in both apps (res/raw/quran_mark_path.txt), 1000 × 1022.2 at the origin. */
object QuranMark {
    const val WIDTH = 1000f
    const val HEIGHT = 1022.2f

    @Volatile private var path: Path? = null

    fun path(context: Context): Path = path ?: synchronized(this) {
        path ?: run {
            val data = context.resources.openRawResource(R.raw.quran_mark_path).bufferedReader().use { it.readText() }
            PathParser().parsePathString(data).toPath().apply { fillType = PathFillType.EvenOdd }.also { path = it }
        }
    }
}

/** The Qur'an tab's round mark in [color], fitted and centred in its bounds. */
@Composable
fun QuranMarkIcon(color: Color, modifier: Modifier = Modifier) {
    val path = QuranMark.path(LocalContext.current)
    Canvas(modifier) {
        val s = min(size.width / QuranMark.WIDTH, size.height / QuranMark.HEIGHT)
        translate((size.width - QuranMark.WIDTH * s) / 2, (size.height - QuranMark.HEIGHT * s) / 2) {
            scale(s, pivot = Offset.Zero) { drawPath(path, color) }
        }
    }
}

/** The wordmark in [color], fitted and centred in its bounds: "رفیق", or the Quran app's "القرآن الكريم". */
@Composable
fun CalligraphyMark(color: Color, modifier: Modifier = Modifier) {
    val path = Calligraphy.path(LocalContext.current)
    Canvas(modifier) {
        val s = min(size.width / Calligraphy.WIDTH, size.height / Calligraphy.HEIGHT)
        translate((size.width - Calligraphy.WIDTH * s) / 2, (size.height - Calligraphy.HEIGHT * s) / 2) {
            scale(s, pivot = Offset.Zero) {
                translate(-Calligraphy.LEFT, -Calligraphy.TOP) { drawPath(path, color) }
            }
        }
    }
}
