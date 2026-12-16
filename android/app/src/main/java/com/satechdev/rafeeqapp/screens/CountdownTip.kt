package com.satechdev.rafeeqapp.screens

import com.satechdev.rafeeqapp.Navigator
import kotlin.math.roundToInt
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.layout.layout
import androidx.compose.ui.graphics.TransformOrigin
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.foundation.layout.statusBars
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.Route
import com.satechdev.rafeeqapp.data.Analytics
import com.satechdev.rafeeqapp.data.HomeLayout
import com.satechdev.rafeeqapp.data.Settings
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Sheets
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.pressable
import com.satechdev.rafeeqapp.ui.style
import kotlinx.coroutines.delay

internal const val TIP_SEEN = "homeCountdownTipSeen.v1"

/**
 * Once, while Home shows the big Ramadan or Eid countdown: a sheet showing it can shrink to the
 * slim bar under the title, with both pictured to pick from, and the way to Customize Home.
 * Waits until the first-launch note has been read and nothing else is open.
 */
@Composable
fun CountdownTip(showing: Boolean) {
    val nav = LocalNavigator.current
    LaunchedEffect(showing) {
        if (!showing || Settings.flag(TIP_SEEN) || !Settings.flag(FIRST_NOTE_SEEN)) return@LaunchedEffect
        delay(1_500) // let Home settle and the countdown be seen first
        if (Sheets.content != null) return@LaunchedEffect
        Settings.setFlag(TIP_SEEN)
        Analytics.event("countdown_tip_shown")
        showCountdownSheet(nav)
    }
}

/** The countdown's sheet: big or slim, both pictured, and the way to Customize Home. Opens once by itself, and on a tap on the countdown. */
fun showCountdownSheet(nav: Navigator) = Sheets.show {
    CountdownTipContent(onCustomize = {
        Analytics.event("countdown_tip_customize")
        Sheets.close()
        nav.push(Route.CustomizeHome)
    })
}

@Composable
private fun ColumnScope.CountdownTipContent(onCustomize: () -> Unit) {
    val p = palette
    val urdu = Settings.language.rtl
    val big = HomeLayout.bigCountdown
    Txt(tr(R.string.countdownTipTitle), style(20.sp, p.title, FontWeight.Bold, lineHeight = if (urdu) 1.6f else 1.25f, align = TextAlign.Center), Modifier.fillMaxWidth())
    Spacer(Modifier.height(8.dp))
    Txt(tr(R.string.countdownTipBody), style(15.sp, p.subtitle, lineHeight = if (urdu) 1.9f else 1.4f, align = TextAlign.Center), Modifier.fillMaxWidth())
    Spacer(Modifier.height(18.dp))
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        LayoutChoice(big = true, selected = big, label = tr(R.string.countdownTipBig), Modifier.weight(1f)) { HomeLayout.bigCountdown = true }
        LayoutChoice(big = false, selected = !big, label = tr(R.string.countdownTipSlim), Modifier.weight(1f)) { HomeLayout.bigCountdown = false }
    }
    Spacer(Modifier.height(20.dp))
    Pill(tr(R.string.gotIt), filled = true) { Sheets.close() }
    Spacer(Modifier.height(8.dp))
    Pill(tr(R.string.customizeHome), filled = false, icon = Glyph.Tune, onClick = onCustomize)
}

/** Home itself, small, with the big countdown or the slim bar; picking it switches Home to it. */
@Composable
private fun LayoutChoice(big: Boolean, selected: Boolean, label: String, modifier: Modifier, onClick: () -> Unit) {
    val p = palette
    val edge by animateColorAsState(if (selected) p.accent else p.divider, tween(180), label = "edge")
    val screen = LocalConfiguration.current.screenWidthDp.dp
    Column(modifier, horizontalAlignment = Alignment.CenterHorizontally) {
        Box(
            Modifier.fillMaxWidth().clip(RoundedCornerShape(18.dp))
                .border(if (selected) 2.dp else 1.dp, edge, RoundedCornerShape(18.dp)),
        ) {
            // The top of Home as wide as the phone, scaled down to the tile; only the tile takes taps.
            Miniature(screen, screen * 1.25f) { HomeScreen(previewBigCountdown = big) }
            Box(Modifier.matchParentSize().pressable(onClick, scale = .96f))
        }
        Spacer(Modifier.height(10.dp))
        Row(Modifier.pressable(onClick), verticalAlignment = Alignment.CenterVertically) {
            Box(
                Modifier.size(20.dp).clip(CircleShape).background(if (selected) p.accent else p.background).border(1.5.dp, edge, CircleShape),
                contentAlignment = Alignment.Center,
            ) {
                if (selected) AppIcon(Glyph.Check, p.background, 14.dp)
            }
            Spacer(Modifier.width(8.dp))
            Txt(label, style(14.sp, if (selected) p.title else p.subtitle, FontWeight.SemiBold), maxLines = 1)
        }
    }
}

/** [content] laid out at [width] by [height], drawn scaled down to the width it is given, without the status bar's inset. */
@Composable
private fun Miniature(width: Dp, height: Dp, content: @Composable () -> Unit) {
    BoxWithConstraints(Modifier.fillMaxWidth()) {
        val scale = maxWidth / width
        Box(
            Modifier.clipToBounds().consumeWindowInsets(WindowInsets.statusBars).layout { measurable, _ ->
                val placeable = measurable.measure(Constraints.fixed(width.roundToPx(), height.roundToPx()))
                layout((placeable.width * scale).roundToInt(), (placeable.height * scale).roundToInt()) {
                    placeable.placeWithLayer(0, 0) {
                        scaleX = scale
                        scaleY = scale
                        transformOrigin = TransformOrigin(0f, 0f)
                    }
                }
            },
        ) { content() }
    }
}
