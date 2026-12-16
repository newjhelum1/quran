package com.satechdev.rafeeqapp.screens

import com.satechdev.rafeeqapp.data.HomeLayout
import com.satechdev.rafeeqapp.data.AppUpdateCheck
import android.app.Activity
import androidx.activity.compose.BackHandler
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalContext
import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.togetherWith
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.satechdev.rafeeqapp.LocalNavigator
import com.satechdev.rafeeqapp.BuildConfig
import com.satechdev.rafeeqapp.R
import com.satechdev.rafeeqapp.tr
import com.satechdev.rafeeqapp.ui.AppIcon
import com.satechdev.rafeeqapp.ui.CalligraphyMark
import com.satechdev.rafeeqapp.ui.QuranMarkIcon
import com.satechdev.rafeeqapp.ui.AppMotion
import com.satechdev.rafeeqapp.ui.Glyph
import com.satechdev.rafeeqapp.ui.Txt
import com.satechdev.rafeeqapp.ui.palette
import com.satechdev.rafeeqapp.ui.reducedMotion
import com.satechdev.rafeeqapp.ui.style

private const val HOME = 0

/**
 * The four tabs (Rafeeq, Qur'an, Qibla, Settings) over the bottom bar, as
 * lib/ui/app_home/home/app_home_screen.dart. Back on another tab goes home.
 */
@Composable
fun AppShell() {
    val nav = LocalNavigator.current
    val goHome = { nav.tab = HOME }
    val activity = LocalContext.current as? Activity
    var askExit by remember { mutableStateOf(false) }
    // Back goes home from another tab; on home it asks before leaving, as Flutter does.
    BackHandler { if (nav.tab != HOME) goHome() else askExit = true }
    if (askExit) ExitDialog(onDismiss = { askExit = false }, onExit = { askExit = false; activity?.finish() })
    // A Play update downloads in the background and then asks to install (release builds).
    AppUpdateCheck { install -> UpdatePrompt.install = install }

    Box(Modifier.fillMaxSize().background(palette.background)) {
        AnimatedContent(
            nav.tab,
            transitionSpec = { fadeIn(tween(AppMotion.FAST)) togetherWith fadeOut(tween(AppMotion.FAST)) },
            label = "tab",
        ) { tab ->
            when (tab) {
                HOME -> HomeScreen()
                1 -> QuranHomeScreen(onBack = goHome)
                2 -> QiblaScreen(onBack = goHome)
                else -> SettingsScreen(onBack = goHome)
            }
        }
        // The mini player rides on the tab bar, as in Flutter's app home.
        Column(Modifier.align(Alignment.BottomCenter)) {
            MiniPlayerSlot(PlayerPlace.Elsewhere)
            BottomBar(
                selected = nav.tab,
                // The Quran app's name is the Quran tab's too, so its Home is "Home".
                labels = listOf(tr(if (BuildConfig.QURAN) R.string.tabHome else R.string.appTitle), tr(R.string.quran), tr(R.string.qibla), tr(R.string.settings)),
                onSelect = { nav.tab = it },
            )
        }
    }
}

/** A tab's icon; with [quranMark] the round "القرآن الكريم", with no icon Rafeeq's wordmark. */
private class Tab(val icon: Glyph?, val selectedIcon: Glyph?, val quranMark: Boolean = false)

private val tabs = listOf(
    if (BuildConfig.QURAN) Tab(Glyph.Mosque, Glyph.Mosque) else Tab(null, null), // Rafeeq's is its calligraphy.
    Tab(null, null, quranMark = true), // In both apps.
    Tab(Glyph.Qibla, Glyph.QiblaSolid),
    Tab(Glyph.Settings, Glyph.SettingsSolid),
)

/**
 * Flutter's RafeeqBottomNavigationBar, made solid (owner, 2026-11-23): a bar
 * with a hairline on top. The pill behind the selected icon slides to the next tab on a spring.
 */
@Composable
private fun BottomBar(selected: Int, labels: List<String>, onSelect: (Int) -> Unit, modifier: Modifier = Modifier) {
    val p = palette
    val still = reducedMotion()
    val shadow = if (p.dark) Shadow(p.navShadow, blurRadius = 8f) else null
    Box(
        modifier
            .fillMaxWidth()
            // Solid: the page behind no longer shows through; Flutter's gradient tints it as before.
            .background(p.background)
            .background(Brush.verticalGradient(listOf(p.navTop, p.navBottom)))
            .drawBehind {
                drawLine(p.navBorder, Offset.Zero, Offset(size.width, 0f), strokeWidth = .7.dp.toPx())
            }
            .navigationBarsPadding(),
    ) {
        // Icons only (Settings › Bottom bar): a little bigger, centred, with no names under them.
        val iconsOnly = HomeLayout.tabIconsOnly
        val iconTop = if (iconsOnly) 18.dp else 12.dp
        val grow = if (iconsOnly) 4.dp else 0.dp
        BoxWithConstraints(Modifier.fillMaxWidth().height(68.dp)) {
            val slot = maxWidth / tabs.size
            val indicatorWidth = 64.dp
            val x by animateDpAsState(
                slot * selected + (slot - indicatorWidth) / 2,
                if (still) tween(0) else spring(dampingRatio = .78f, stiffness = Spring.StiffnessMediumLow),
                label = "indicator",
            )
            // The pill, under the icons. Offsets follow the layout direction, so it tracks the tab in Urdu too.
            Box(
                Modifier
                    .offset(x = x, y = iconTop)
                    .size(indicatorWidth, 32.dp)
                    .background(p.navIndicator, RoundedCornerShape(22.dp)),
            )
            Row(Modifier.fillMaxSize()) {
                tabs.forEachIndexed { index, tab ->
                    val isSelected = index == selected
                    val color by animateColorAsState(
                        if (isSelected) p.navSelected else p.navForeground,
                        tween(AppMotion.FAST),
                        label = "tab-$index",
                    )
                    Column(
                        Modifier
                            .weight(1f)
                            .fillMaxHeight()
                            .semantics { this.selected = isSelected; role = Role.Tab }
                            .clickable(remember { MutableInteractionSource() }, null) { onSelect(index) },
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        Spacer(Modifier.height(iconTop))
                        Box(Modifier.height(32.dp), contentAlignment = Alignment.Center) {
                            if (tab.quranMark) {
                                // Round, so a little over the others' size to weigh the same.
                                QuranMarkIcon(color, Modifier.size(30.dp + grow))
                            } else if (tab.icon == null) {
                                CalligraphyMark(color, Modifier.size(width = (27.dp + grow) * 1.4f, height = 27.dp + grow))
                            } else {
                                AppIcon(if (isSelected) tab.selectedIcon!! else tab.icon, color, 27.dp + grow, shadow = shadow)
                            }
                        }
                        if (!iconsOnly) Spacer(Modifier.height(4.dp))
                        if (!iconsOnly) Txt(
                            labels[index],
                            style(
                                12.sp,
                                color,
                                if (isSelected) FontWeight.Bold else FontWeight.Medium,
                            ).copy(shadow = if (p.dark) Shadow(p.navShadow, blurRadius = 6f) else null),
                            maxLines = 1,
                        )
                    }
                }
            }
        }
    }
}
