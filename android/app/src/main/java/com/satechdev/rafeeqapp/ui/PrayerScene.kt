package com.satechdev.rafeeqapp.ui

import androidx.annotation.DrawableRes
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.prayer.PrayerDay
import com.satechdev.rafeeqapp.data.prayer.local
import java.time.LocalDateTime
import java.time.LocalTime

/**
 * The photo behind the Home prayer card, one for each part of the day.
 * The sky (under the labels) and the land (under the countdown) can differ in
 * brightness, so each has its own text colour: [lightTop] and [lightBottom]
 * mean white text there, otherwise dark. Suhoor and Iftar scenes for Ramadan
 * can join later as two more entries.
 */
enum class PrayerScene(@param:DrawableRes val image: Int, val lightTop: Boolean, val lightBottom: Boolean) {
    Fajr(R.drawable.prayer_fajr, true, true),
    Sunrise(R.drawable.prayer_sunrise, false, true),
    Dhuhr(R.drawable.prayer_dhuhr, false, false),
    Asr(R.drawable.prayer_asr, false, true),
    Sunset(R.drawable.prayer_sunset, false, true),
    Maghrib(R.drawable.prayer_maghrib, true, true),
    Isha(R.drawable.prayer_isha, true, true);

    companion object {
        /** Sunrise shows for this long after the sun is up, then the day scene. */
        private const val SUNRISE_MINUTES = 30L
        /** Sunset shows for this long before Maghrib. */
        private const val SUNSET_MINUTES = 20L

        /** The scene for [now]: from today's prayer times, or the clock alone without a location. */
        fun at(now: LocalDateTime, day: PrayerDay?): PrayerScene {
            val t = day?.today
            val date = now.toLocalDate()
            fun clock(h: Int, m: Int = 0) = date.atTime(LocalTime.of(h, m))
            val fajr = t?.fajr?.local() ?: clock(4, 30)
            val sunrise = t?.sunrise?.local() ?: clock(6)
            val asr = t?.asr?.local() ?: clock(15, 30)
            val maghrib = t?.maghrib?.local() ?: clock(18)
            val isha = t?.isha?.local() ?: clock(19, 30)
            return when {
                now.isBefore(fajr) -> Isha
                now.isBefore(sunrise) -> Fajr
                now.isBefore(sunrise.plusMinutes(SUNRISE_MINUTES)) -> Sunrise
                now.isBefore(asr) -> Dhuhr
                now.isBefore(maghrib.minusMinutes(SUNSET_MINUTES)) -> Asr
                now.isBefore(maghrib) -> Sunset
                now.isBefore(isha) -> Maghrib
                else -> Isha
            }
        }
    }
}

/**
 * The scene, and a slow cross-dissolve to the next one when the time comes:
 * the new photo fades in over the old while easing back from a slight zoom.
 */
@Composable
fun PrayerSceneArt(scene: PrayerScene, modifier: Modifier = Modifier) {
    val still = reducedMotion()
    var shown by remember { mutableStateOf(scene) }
    var leaving by remember { mutableStateOf<PrayerScene?>(null) }
    val enter = remember { Animatable(1f) }
    LaunchedEffect(scene) {
        if (scene == shown) return@LaunchedEffect
        leaving = shown
        shown = scene
        enter.snapTo(0f)
        enter.animateTo(1f, tween(if (still) 300 else 1600, easing = AppMotion.easeOut))
        leaving = null
    }
    Box(modifier) {
        leaving?.let { Image(painterResource(it.image), null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop) }
        Image(
            painterResource(shown.image), null,
            Modifier.fillMaxSize().graphicsLayer {
                val t = enter.value
                alpha = t
                if (!still) {
                    val s = 1.06f - .06f * t
                    scaleX = s
                    scaleY = s
                }
            },
            contentScale = ContentScale.Crop,
        )
    }
}
