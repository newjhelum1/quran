package com.satechdev.rafeeqapp.data

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.hapticfeedback.HapticFeedback
import androidx.compose.ui.hapticfeedback.HapticFeedbackType

/**
 * The app's haptics: off unless turned on in Settings (the iOS app has them on unless turned
 * off). While off, the root hands every screen [Silent] in place of the system's haptics, and
 * the Qibla dial checks [on] itself.
 */
object Haptics {
    private const val KEY = "haptics"

    var on by mutableStateOf(Settings.bool(KEY, false))
        private set

    fun set(value: Boolean) {
        on = value
        Settings.setBool(KEY, value)
    }

    /** Haptic feedback that does nothing. */
    object Silent : HapticFeedback {
        override fun performHapticFeedback(hapticFeedbackType: HapticFeedbackType) = Unit
    }
}
