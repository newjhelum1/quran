package com.satechdev.rafeeqapp.screens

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
import androidx.compose.ui.graphics.Brush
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

private const val TIP_SEEN = "homeCountdownTipSeen.v1"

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
        Sheets.show {
            CountdownTipContent(onCustomize = {
                Analytics.event("countdown_tip_customize")
                Sheets.close()
                nav.push(Route.CustomizeHome)
            })
        }
    }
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

/** A small picture of Home with the big countdown or the slim bar; picking it switches Home to it. */
@Composable
private fun LayoutChoice(big: Boolean, selected: Boolean, label: String, modifier: Modifier, onClick: () -> Unit) {
    val p = palette
    val sky = CountdownColors.of(p.dark)
    val edge by animateColorAsState(if (selected) p.accent else p.divider, tween(180), label = "edge")
    Column(modifier.pressable(onClick, scale = .96f), horizontalAlignment = Alignment.CenterHorizontally) {
        Column(
            Modifier.fillMaxWidth().height(176.dp).clip(RoundedCornerShape(18.dp)).background(p.background)
                .border(if (selected) 2.dp else 1.dp, edge, RoundedCornerShape(18.dp)),
        ) {
            val skyBrush = Brush.verticalGradient(listOf(sky.top, sky.middle, sky.bottom))
            // The title bar.
            Row(Modifier.fillMaxWidth().background(if (big) sky.top else p.background).padding(horizontal = 10.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                Box(Modifier.width(34.dp).height(6.dp).clip(RoundedCornerShape(3.dp)).background(if (big) sky.ink.copy(alpha = .7f) else p.title.copy(alpha = .6f)))
                Spacer(Modifier.weight(1f))
                Box(Modifier.width(22.dp).height(8.dp).clip(RoundedCornerShape(4.dp)).background(p.subtitle.copy(alpha = .25f)))
            }
            if (big) {
                Column(Modifier.fillMaxWidth().height(58.dp).background(skyBrush), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center) {
                    Box(Modifier.width(40.dp).height(3.dp).clip(RoundedCornerShape(2.dp)).background(sky.inkSoft.copy(alpha = .7f)))
                    Spacer(Modifier.height(5.dp))
                    Txt("61:00:14", style(15.sp, sky.ink, FontWeight.Bold), maxLines = 1)
                }
            } else {
                Row(Modifier.fillMaxWidth().height(14.dp).background(skyBrush).padding(horizontal = 10.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.Center) {
                    Box(Modifier.size(4.dp).clip(CircleShape).background(sky.moon))
                    Spacer(Modifier.width(4.dp))
                    Box(Modifier.width(30.dp).height(3.dp).clip(RoundedCornerShape(2.dp)).background(sky.inkSoft))
                    Spacer(Modifier.width(4.dp))
                    Box(Modifier.width(18.dp).height(4.dp).clip(RoundedCornerShape(2.dp)).background(sky.ink))
                }
            }
            // Home's cards, more of them in sight with the slim bar.
            Column(Modifier.fillMaxSize().padding(8.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Box(Modifier.width(44.dp).height(4.dp).clip(RoundedCornerShape(2.dp)).background(p.subtitle.copy(alpha = .3f)))
                Box(Modifier.fillMaxWidth().height(34.dp).clip(RoundedCornerShape(8.dp)).background(p.card))
                Row(horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                    repeat(3) { Box(Modifier.weight(1f).height(30.dp).clip(RoundedCornerShape(7.dp)).background(p.card)) }
                }
                Row(horizontalArrangement = Arrangement.spacedBy(5.dp)) {
                    repeat(3) { Box(Modifier.weight(1f).height(30.dp).clip(RoundedCornerShape(7.dp)).background(p.card)) }
                }
            }
        }
        Spacer(Modifier.height(10.dp))
        Row(verticalAlignment = Alignment.CenterVertically) {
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
