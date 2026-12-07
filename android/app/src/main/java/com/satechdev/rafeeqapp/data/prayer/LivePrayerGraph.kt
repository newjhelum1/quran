package com.satechdev.rafeeqapp.data.prayer

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.DashPathEffect
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PointF
import android.graphics.Shader

/**
 * The day drawn as the sun's path: low at Fajr, rising past sunrise to the
 * Dhuhr peak, then sinking through Asr and Maghrib to Isha.
 *
 * - elapsed part: a deepening accent line with a faint wash beneath it
 * - rest of the day: a thin neutral line with open (white) prayer points
 * - now: a crescent at night or a small sun by day, with a dashed run to the
 *   next prayer, which is a glowing ring
 *
 * The five prayer points sit at the centre of the five label columns below
 * the image, so they line up with the names and times.
 */
object LivePrayerGraph {
    // Heights as a fraction of the plot height (0 = bottom), by prayer
    // (Fajr, Dhuhr, Asr, Maghrib, Isha).
    private val H_PRAYER = floatArrayOf(0.20f, 0.76f, 0.60f, 0.225f, 0.11f)
    private const val H_SUNRISE = 0.485f
    private const val H_HORIZON = 0.215f

    // Faint stars in the sky: (x fraction of width, y fraction from the top).
    private val stars = arrayOf(
        floatArrayOf(0.259f, 0.20f), floatArrayOf(0.423f, 0.16f), floatArrayOf(0.596f, 0.25f),
        floatArrayOf(0.752f, 0.19f), floatArrayOf(0.825f, 0.36f),
    )

    /**
     * @param kinds the prayer (0 Fajr .. 4 Isha) shown in each of the five columns
     * @param nextIndex column of the next prayer (0..4)
     * @param progress 0..1 between the previous prayer and the next one
     * @param sunriseFraction where sunrise falls between Fajr (0) and Dhuhr (1)
     * @param neutral colour (any alpha) for the not-yet-reached part of the day
     */
    fun draw(
        widthPx: Int,
        heightPx: Int,
        density: Float,
        kinds: IntArray,
        nextIndex: Int,
        progress: Float,
        sunriseFraction: Float,
        accent: Int,
        neutral: Int,
    ): Bitmap {
        val bmp = Bitmap.createBitmap(widthPx, heightPx, Bitmap.Config.ARGB_8888)
        val c = Canvas(bmp)
        val padTop = 4f * density
        val padBottom = 6f * density
        val plot = heightPx - padTop - padBottom
        fun y(f: Float) = padTop + plot * (1f - f)

        val col = widthPx / 5f
        fun colX(i: Int) = col * i + col / 2f
        val fajrCol = kinds.indexOf(0)
        val fajrX = colX(fajrCol)
        val sunriseX = fajrX + col * sunriseFraction.coerceIn(0.15f, 0.85f)

        // Points: lead-in, each column (sunrise right after Fajr), tail.
        val pts = ArrayList<PointF>(8)
        val prayerPoint = IntArray(5)
        val firstH = H_PRAYER[kinds[0]]
        val lastH = H_PRAYER[kinds[4]]
        pts += PointF(col * 0.15f, y(maxOf(firstH - 0.075f, 0.08f)))
        for (i in 0 until 5) {
            prayerPoint[i] = pts.size
            pts += PointF(colX(i), y(H_PRAYER[kinds[i]]))
            if (kinds[i] == 0) pts += PointF(sunriseX, y(H_SUNRISE))
        }
        pts += PointF(widthPx - col * 0.14f, y(maxOf(lastH - 0.08f, 0.08f)))
        val sunIdx = prayerPoint[fajrCol] + 1

        // Smooth curve through the points (Catmull-Rom as cubic Beziers).
        val segs = Array(pts.size - 1) { i ->
            val p0 = pts[maxOf(i - 1, 0)]
            val p1 = pts[i]
            val p2 = pts[i + 1]
            val p3 = pts[minOf(i + 2, pts.size - 1)]
            arrayOf(
                p1,
                PointF(p1.x + (p2.x - p0.x) / 6f, p1.y + (p2.y - p0.y) / 6f),
                PointF(p2.x - (p3.x - p1.x) / 6f, p2.y - (p3.y - p1.y) / 6f),
                p2,
            )
        }
        val curve = Path().apply {
            moveTo(pts[0].x, pts[0].y)
            for (s in segs) cubicTo(s[1].x, s[1].y, s[2].x, s[2].y, s[3].x, s[3].y)
        }

        // "Now" moves linearly in x from the previous prayer to the next one.
        val nextPt = pts[prayerPoint[nextIndex]]
        val prevX = if (nextIndex == 0) pts[0].x else pts[prayerPoint[nextIndex - 1]].x
        val nowX = prevX + (nextPt.x - prevX) * progress.coerceIn(0f, 1f)
        val now = PointF(nowX, yOnCurve(segs, nowX))
        val nextKind = kinds[nextIndex]
        val night = nextKind == 0 || nextKind == 4 || (nextKind == 1 && nowX < sunriseX)

        val p = Paint(Paint.ANTI_ALIAS_FLAG)

        // Stars and horizon.
        p.color = withAlpha(neutral, 0x40)
        for (s in stars) c.drawCircle(s[0] * widthPx, padTop + s[1] * plot, 1f * density, p)
        p.strokeWidth = 1f * density
        p.color = withAlpha(neutral, 0x26)
        c.drawLine(pts[0].x, y(H_HORIZON), pts.last().x, y(H_HORIZON), p)

        // Rest of the day: thin neutral line.
        p.style = Paint.Style.STROKE
        p.strokeCap = Paint.Cap.ROUND
        p.strokeJoin = Paint.Join.ROUND
        p.strokeWidth = 1.25f * density
        p.color = withAlpha(neutral, 0x70)
        c.drawPath(curve, p)

        // Elapsed part: wash beneath, then a deepening accent line.
        if (now.x > pts[0].x + 1) {
            c.save()
            c.clipRect(0f, 0f, now.x, heightPx.toFloat())
            val wash = Path(curve).apply {
                lineTo(pts.last().x, y(H_HORIZON))
                lineTo(pts[0].x, y(H_HORIZON))
                close()
            }
            val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = LinearGradient(
                    0f, y(H_PRAYER[1]), 0f, y(H_HORIZON),
                    withAlpha(accent, 0x2A), withAlpha(accent, 0x05), Shader.TileMode.CLAMP,
                )
            }
            c.drawPath(wash, fill)
            val line = Paint(p).apply {
                strokeWidth = 2.25f * density
                color = Color.BLACK
                shader = LinearGradient(
                    pts[0].x, 0f, maxOf(now.x, pts[0].x + 1), 0f,
                    darken(accent, 0.35f), accent, Shader.TileMode.CLAMP,
                )
            }
            c.drawPath(curve, line)
            c.restore()
        }

        // Dashed run from now to the next prayer.
        c.save()
        c.clipRect(now.x, 0f, nextPt.x, heightPx.toFloat())
        val dash = Paint(p).apply {
            strokeWidth = 1.75f * density
            color = accent
            pathEffect = DashPathEffect(floatArrayOf(3.5f * density, 3f * density), 0f)
        }
        c.drawPath(curve, dash)
        c.restore()

        // Prayer points and sunrise.
        p.style = Paint.Style.FILL
        val ring = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE }
        for ((i, idx) in prayerPoint.withIndex()) {
            val pt = pts[idx]
            when {
                i == nextIndex -> {
                    p.color = withAlpha(accent, 0x33)
                    c.drawCircle(pt.x, pt.y, 7f * density, p)
                    p.color = Color.WHITE
                    c.drawCircle(pt.x, pt.y, 3.5f * density, p)
                    ring.strokeWidth = 1.75f * density
                    ring.color = accent
                    c.drawCircle(pt.x, pt.y, 3.5f * density, ring)
                }
                pt.x < now.x -> {
                    p.color = darken(accent, 0.25f)
                    c.drawCircle(pt.x, pt.y, 2.25f * density, p)
                }
                else -> {
                    p.color = Color.WHITE
                    c.drawCircle(pt.x, pt.y, 2.75f * density, p)
                    ring.strokeWidth = 1f * density
                    ring.color = withAlpha(neutral, 0x80)
                    c.drawCircle(pt.x, pt.y, 2.75f * density, ring)
                }
            }
        }
        val sun = pts[sunIdx]
        p.color = if (sun.x < now.x) darken(accent, 0.25f) else withAlpha(neutral, 0x80)
        c.drawCircle(sun.x, sun.y, 1.75f * density, p)

        // Now: crescent at night, small sun by day, with a soft glow.
        p.color = withAlpha(accent, 0x30)
        c.drawCircle(now.x, now.y, 8f * density, p)
        p.color = darken(accent, 0.2f)
        if (night) {
            val r = 4.5f * density
            val moon = Path().apply { addCircle(now.x, now.y, r, Path.Direction.CW) }
            val bite = Path().apply {
                addCircle(now.x + r * 0.5f, now.y - r * 0.35f, r * 0.85f, Path.Direction.CW)
            }
            moon.op(bite, Path.Op.DIFFERENCE)
            c.drawPath(moon, p)
        } else {
            c.drawCircle(now.x, now.y, 3.5f * density, p)
        }
        return bmp
    }

    /** y of the curve at x, by bisecting the Bezier segment that spans x. */
    private fun yOnCurve(segs: Array<Array<PointF>>, x: Float): Float {
        val s = segs.firstOrNull { x <= it[3].x } ?: segs.last()
        if (x <= s[0].x) return s[0].y
        var lo = 0f
        var hi = 1f
        repeat(24) {
            val mid = (lo + hi) / 2
            if (bezier(s, mid).x < x) lo = mid else hi = mid
        }
        return bezier(s, (lo + hi) / 2).y
    }

    private fun bezier(s: Array<PointF>, t: Float): PointF {
        val u = 1 - t
        val a = u * u * u
        val b = 3 * u * u * t
        val c = 3 * u * t * t
        val d = t * t * t
        return PointF(
            a * s[0].x + b * s[1].x + c * s[2].x + d * s[3].x,
            a * s[0].y + b * s[1].y + c * s[2].y + d * s[3].y,
        )
    }

    private fun darken(color: Int, amount: Float): Int {
        val k = 1f - amount
        return Color.argb(
            Color.alpha(color),
            (Color.red(color) * k).toInt(),
            (Color.green(color) * k).toInt(),
            (Color.blue(color) * k).toInt(),
        )
    }

    private fun withAlpha(color: Int, alpha: Int): Int = (color and 0x00FFFFFF) or (alpha shl 24)
}
