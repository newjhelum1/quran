package com.satechdev.rafeeqapp.screens

import org.junit.Assert.assertEquals
import org.junit.Test

class PageTurnPhysicsTest {
    @Test fun shortDragReturnsToSamePage() {
        assertEquals(10, PageTurnPhysics.target(10, 10.25f, 0f, 548))
        assertEquals(10, PageTurnPhysics.target(10, 9.75f, 0f, 548))
    }
    @Test fun longDragSurvivesSmallReverseOnRelease() {
        assertEquals(11, PageTurnPhysics.target(10, 10.7f, -.4f, 548))
        assertEquals(9, PageTurnPhysics.target(10, 9.3f, .4f, 548))
    }
    @Test fun deliberateReverseCanCancelBeforeCommitRegion() {
        assertEquals(10, PageTurnPhysics.target(10, 10.5f, -2f, 548))
        assertEquals(10, PageTurnPhysics.target(10, 9.5f, 2f, 548))
    }
    @Test fun fastFlickTurnsOnePage() {
        assertEquals(11, PageTurnPhysics.target(10, 10.15f, 3f, 548))
        assertEquals(9, PageTurnPhysics.target(10, 9.85f, -3f, 548))
        assertEquals(11, PageTurnPhysics.target(10, 10.9f, 100f, 548))
    }
    @Test fun stationaryHoldUsesDistance() {
        assertEquals(11, PageTurnPhysics.target(10, 10.55f, 0f, 548))
        assertEquals(9, PageTurnPhysics.target(10, 9.45f, 0f, 548))
    }
    @Test fun boundariesNeverWrap() {
        assertEquals(0, PageTurnPhysics.target(0, 0f, -10f, 548))
        assertEquals(547, PageTurnPhysics.target(547, 547f, 10f, 548))
        assertEquals(0, PageTurnPhysics.target(0, 0f, 10f, 1))
    }
    @Test fun touchJitterDoesNotTurnPages() {
        assertEquals(10, PageTurnPhysics.target(10, 10.02f, 4f, 548))
    }
}
