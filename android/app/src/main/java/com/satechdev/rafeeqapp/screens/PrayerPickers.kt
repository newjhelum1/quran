package com.satechdev.rafeeqapp.screens

import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.data.hijri.HijriCorrection
import com.satechdev.rafeeqapp.data.prayer.AsrMethod
import com.satechdev.rafeeqapp.data.prayer.HighLatitude
import com.satechdev.rafeeqapp.data.prayer.PrayerCalcMethod
import com.satechdev.rafeeqapp.data.prayer.TimeFormat
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.hijriShort
import java.time.LocalDate

/*
 * The prayer settings pickers, as the Flutter picker screens in lib/ui/app_home/home: one
 * card per choice, in the Flutter app's order.
 */

@Composable
fun CalculationMethodScreen() = PushedScreen(tr(R.string.calculationMethod)) {
    PrayerCalcMethod.entries.forEach { method ->
        item(key = method.stored) {
            PickerTile(tr(method.label), selected = Settings.calcMethod == method) { Settings.setCalcMethod(method) }
        }
    }
}
