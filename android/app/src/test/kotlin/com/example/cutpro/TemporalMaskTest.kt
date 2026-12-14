package com.example.cutpro

import org.junit.Assert.assertEquals
import org.junit.Test

class TemporalMaskTest {
    @Test
    fun steadiesUncertainEdgesAndKeepsStrongMovement() {
        val filter = TemporalMask(289)
        val first = FloatArray(289) { .53f }
        filter.apply(first, .4f)
        val next = FloatArray(289) { .62f }
        next[2] = .97f
        next[3] = .02f
        filter.apply(next, .43f)
        assertEquals(.5876f, next[0], .0001f)
        assertEquals(.97f, next[2], .0001f)
        assertEquals(.02f, next[3], .0001f)
    }

    @Test
    fun discardsMasksAcrossBrightnessOrSilhouetteCuts() {
        val filter = TemporalMask(289)
        filter.apply(FloatArray(289) { .22f }, .15f)
        val firstCut = FloatArray(289) { .45f }
        filter.apply(firstCut, .6f)
        assertEquals(.45f, firstCut[0], .0001f)
        val secondCut = FloatArray(289) { .72f }
        filter.apply(secondCut, .61f)
        assertEquals(.72f, secondCut[0], .0001f)
    }
}
