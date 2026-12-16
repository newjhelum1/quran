package com.satechdev.rafeeqapp.screens

import androidx.annotation.DrawableRes
import com.satechdev.rafeeqapp.R

/**
 * Ramadan 2027: Home's countdown and the Ramadan touches across the app. Set to false after
 * Eid ul-Fitr, together with the launcher icon (appIcon in build.gradle.kts).
 */
object Ramadan {
    const val ON = true
}

/** The app icon as a picture: Ramadan's while Ramadan.ON, light or dark with the app's theme. */
@DrawableRes
fun appLogo(dark: Boolean): Int = when {
    Ramadan.ON && dark -> R.drawable.logo_ramadan
    Ramadan.ON -> R.drawable.logo_ramadan_light
    dark -> R.drawable.logo
    else -> R.drawable.logo_light
}
