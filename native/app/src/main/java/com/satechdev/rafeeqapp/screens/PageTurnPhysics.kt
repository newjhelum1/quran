package com.satechdev.rafeeqapp.screens

import kotlin.math.abs
import kotlin.math.sign

/** All positions and velocities are in pages, independent of density and reading direction. */
internal object PageTurnPhysics {
    fun target(start: Int, position: Float, velocity: Float, pageCount: Int): Int {
        if (pageCount <= 1) return 0
        val distance = position - start
        // Momentum helps a flick, but a small last-second reversal cannot undo a long drag.
        val projected = distance + (velocity * .12f).coerceIn(-.18f, .18f)
        val flick = abs(distance) > .08f && abs(velocity) > 1.2f && sign(distance) == sign(velocity)
        val direction = when {
            abs(distance) >= .65f -> sign(distance)
            abs(projected) >= .42f -> sign(projected)
            flick -> sign(distance)
            else -> 0f
        }
        return (start + direction.toInt()).coerceIn(0, pageCount - 1)
    }
}
