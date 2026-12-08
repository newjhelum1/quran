package com.satechdev.rafeeqapp.ui

import androidx.compose.animation.core.animate
import androidx.activity.compose.BackHandler
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.BlurEffect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.TileMode
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.launch

/**
 * How far a sheet is in (0 to 1). AppRoot blurs the screen behind by it,
 * as the Urdu Audio Quran app's showAppSheet does.
 */
object SheetBlur {
    var amount by mutableFloatStateOf(0f)

    /** Blur for the screen behind; a no-op before Android 12, where only the dim shows. */
    fun Modifier.sheetBlur(): Modifier = graphicsLayer {
        val t = amount
        val r = 16.dp.toPx() * t
        renderEffect = if (r > .5f) BlurEffect(r, r, TileMode.Clamp) else null
    }
}

private val easeInCubic = CubicBezierEasing(.32f, 0f, .67f, 0f)

/**
 * A floating bottom sheet over a blurred, dimmed screen: the Urdu Audio Quran
 * app's one style for notes. The blur leads (fully in over the first 40% of
 * the rise), then the sheet settles. With [dismissible], tapping the blur,
 * dragging the sheet down or pressing back closes it; without it, only the
 * sheet's own buttons can.
 */
@Composable
fun AppSheet(
    visible: Boolean,
    onDismiss: () -> Unit,
    dismissible: Boolean = true,
    /** The content runs to the sheet's edges and keeps its own padding. */
    bleed: Boolean = false,
    content: @Composable ColumnScope.() -> Unit,
) {
    val p = palette
    val still = reducedMotion()
    val progress = remember { Animatable(0f) }
    val drag = remember { Animatable(0f) }
    val scope = rememberCoroutineScope()
    LaunchedEffect(visible) {
        if (visible) {
            drag.snapTo(0f)
            // In, the blur leads the sheet.
            progress.animateTo(1f, tween(340, easing = AppMotion.easeOut)) {
                SheetBlur.amount = AppMotion.easeOut.transform((value / .4f).coerceIn(0f, 1f))
            }
        } else {
            // Out, the blur clears as soon as the sheet starts to go, and is gone with it.
            launch {
                animate(SheetBlur.amount, 0f, animationSpec = tween(220, easing = AppMotion.easeOut)) { v, _ -> SheetBlur.amount = v }
            }
            progress.animateTo(0f, tween(260, easing = easeInCubic))
            SheetBlur.amount = 0f
        }
    }
    if (!visible && progress.value == 0f) return

    // Back closes it, or does nothing for a sheet that must be answered.
    BackHandler(visible) { if (dismissible) onDismiss() }
    val height = LocalConfiguration.current.screenHeightDp.dp
    val closeAt = with(LocalDensity.current) { 90.dp.toPx() }
    val blur = SheetBlur.amount

    Box(Modifier.fillMaxSize()) {
        // The dim over the blurred screen; it also takes every tap behind the sheet.
        Box(
            Modifier.fillMaxSize()
                .background(Color.Black.copy(alpha = .28f * blur))
                .clickable(remember { MutableInteractionSource() }, indication = null) { if (dismissible) onDismiss() },
        )
        Column(
            Modifier.align(Alignment.BottomCenter)
                .statusBarsPadding()
                .padding(top = 40.dp)
                .navigationBarsPadding()
                .padding(start = 8.dp, end = 8.dp, bottom = 8.dp)
                .widthIn(max = 560.dp)
                .fillMaxWidth()
                .graphicsLayer {
                    val t = progress.value
                    if (still) {
                        alpha = t
                    } else {
                        translationY = (1 - t) * height.toPx() * .6f + drag.value
                    }
                }
                .draggable(
                    rememberDraggableState { d ->
                        scope.launch { drag.snapTo(drag.value + if (drag.value + d < 0) d * .2f else d) }
                    },
                    Orientation.Vertical,
                    enabled = dismissible,
                    onDragStopped = { v ->
                        if (v > 700f || drag.value > closeAt) onDismiss()
                        else drag.animateTo(0f, spring(dampingRatio = .9f, stiffness = Spring.StiffnessMedium), v)
                    },
                )
                .clip(RoundedCornerShape(28.dp))
                .background(p.background)
                .clickable(remember { MutableInteractionSource() }, indication = null) {},
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            if (!bleed) {
                Spacer(Modifier.height(10.dp))
                if (dismissible) {
                    Box(Modifier.width(36.dp).height(5.dp).clip(RoundedCornerShape(3.dp)).background(p.subtitle.copy(alpha = .35f)))
                } else {
                    Spacer(Modifier.size(5.dp))
                }
            }
            Column(
                Modifier.fillMaxWidth().verticalScroll(rememberScrollState())
                    .then(if (bleed) Modifier.padding(bottom = 20.dp) else Modifier.padding(start = 12.dp, end = 12.dp, top = 16.dp, bottom = 20.dp)),
                horizontalAlignment = Alignment.CenterHorizontally,
                content = content,
            )
        }
    }
}

/**
 * A sheet any screen can open. AppRoot hosts it above everything (the tabs
 * and the bottom bar too), so the whole app blurs behind it.
 */
object Sheets {
    internal var content by mutableStateOf<(@Composable ColumnScope.() -> Unit)?>(null)
        private set

    fun show(content: @Composable ColumnScope.() -> Unit) {
        this.content = content
    }

    fun close() {
        content = null
    }
}

/** Shows [Sheets]' current sheet, keeping the last one on screen while it slides away. */
@Composable
fun SheetHost() {
    val current = Sheets.content
    val last = remember { mutableStateOf(current) }
    if (current != null) last.value = current
    AppSheet(current != null, onDismiss = Sheets::close) { last.value?.invoke(this) }
}
