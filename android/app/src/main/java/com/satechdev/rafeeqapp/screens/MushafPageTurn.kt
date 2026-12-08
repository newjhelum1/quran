package com.satechdev.rafeeqapp.screens

import androidx.compose.animation.core.animate
import androidx.compose.animation.core.spring
import androidx.compose.foundation.gestures.ScrollScope
import androidx.compose.foundation.gestures.TargetedFlingBehavior
import androidx.compose.foundation.pager.PagerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.translate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.zIndex
import androidx.compose.ui.unit.dp
import kotlin.math.PI
import kotlin.math.sin

/** Retains the pager's touch slop, cancellation, accessibility and interruptible dragging. */
@Composable
internal fun rememberMushafFling(pager: PagerState, reducedMotion: Boolean): TargetedFlingBehavior =
    remember(pager, reducedMotion) {
        object : TargetedFlingBehavior {
            override suspend fun ScrollScope.performFling(
                initialVelocity: Float,
                onRemainingDistanceUpdated: (Float) -> Unit,
            ): Float {
                val width = pager.layoutInfo.pageSize.toFloat()
                if (width <= 0f) return 0f
                val position = pager.currentPage + pager.currentPageOffsetFraction
                val target = PageTurnPhysics.target(pager.settledPage, position, initialVelocity / width, pager.pageCount)
                val distance = (target - position) * width
                onRemainingDistanceUpdated(distance)
                if (reducedMotion) {
                    scrollBy(distance)
                } else {
                    var travelled = 0f
                    animate(
                        initialValue = 0f,
                        targetValue = distance,
                        initialVelocity = initialVelocity.coerceIn(-width * 4, width * 4),
                        animationSpec = spring(dampingRatio = 1f, stiffness = 320f, visibilityThreshold = .5f),
                    ) { value, _ ->
                        travelled += scrollBy(value - travelled)
                        onRemainingDistanceUpdated(distance - travelled)
                    }
                    scrollBy(distance - travelled)
                }
                onRemainingDistanceUpdated(0f)
                return 0f
            }
        }
    }

/**
 * RTL leaf: the next sheet stays still underneath while this sheet peels to the right.
 * Only drawing changes during a drag; Quran text is not remeasured or rasterized to bitmaps.
 * The fold is slightly oblique according to finger height, with a rounded paper back and
 * separate contact/cast shadows. Reversing the gesture reverses this exact geometry.
 */
internal fun Modifier.mushafPageTurn(
    pager: PagerState,
    index: Int,
    paper: Color,
    dark: Boolean,
    touchHeight: () -> Float,
): Modifier = this
    .zIndex(-index.toFloat())
    .graphicsLayer {
        val position = pager.currentPage - index + pager.currentPageOffsetFraction
        // Cancel normal paging translation only for visible sheets. Offscreen pages must
        // stay offscreen so their invisible ayah tap targets cannot cover the current page.
        translationX = if (position > -1f && position < 1f) -position * size.width else 0f
    }
    .drawWithContent {
        val progress = pager.currentPage - index + pager.currentPageOffsetFraction
        if (progress <= 0f) {
            drawRect(paper)
            drawContent()
        } else if (progress < 1f) {
            val w = size.width
            val h = size.height
            val lift = sin(progress * PI).toFloat()
            val bend = w * .22f * lift
            val tilt = (touchHeight() - .5f) * w * .18f * lift
            val top = w * progress + tilt
            val bottom = w * progress - tilt
            val front = Path().apply {
                moveTo(top, 0f); lineTo(w, 0f); lineTo(w, h); lineTo(bottom, h); close()
            }
            val back = Path().apply {
                moveTo(top, 0f)
                cubicTo(top + bend * .58f, h * .035f, top + bend, h * .025f, top + bend, h * .09f)
                lineTo(bottom + bend, h * .91f)
                cubicTo(bottom + bend, h * .975f, bottom + bend * .58f, h * .965f, bottom, h)
                close()
            }
            clipRect {
                // Shadow on the revealed sheet, behind the fold.
                val shadowWidth = w * .075f * lift
                if (shadowWidth > .1f) {
                    val shadow = Path().apply {
                        moveTo(top - shadowWidth, 0f); lineTo(top, 0f)
                        lineTo(bottom, h); lineTo(bottom - shadowWidth, h); close()
                    }
                    drawPath(shadow, Brush.linearGradient(
                        listOf(Color.Transparent, Color.Black.copy(alpha = .22f * lift)),
                        Offset(top - shadowWidth, 0f), Offset(top, 0f),
                    ))
                }
                clipPath(front) { drawRect(paper); this@drawWithContent.drawContent() }
                // A layered soft cast shadow avoids expensive per-frame blur or software layers.
                for (step in 4 downTo 1) {
                    translate(left = step * 2.dp.toPx() * lift) {
                        drawPath(back, Color.Black.copy(alpha = .035f * lift))
                    }
                }
                drawPath(back, Brush.linearGradient(
                    0f to lerp(paper, Color.Black, if (dark) .45f else .2f),
                    .24f to lerp(paper, Color.White, if (dark) .10f else .01f),
                    .65f to paper,
                    1f to lerp(paper, Color.Black, if (dark) .25f else .09f),
                    start = Offset(top, 0f), end = Offset(top + bend.coerceAtLeast(1f), 0f),
                ))
            }
        }
    }
