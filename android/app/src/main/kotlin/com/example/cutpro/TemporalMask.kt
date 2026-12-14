package com.example.cutpro

import kotlin.math.abs

/** Stabilizes uncertain edges without carrying a previous person across a cut. */
internal class TemporalMask(size: Int) {
    private val history = FloatArray(size)
    private var previousLight: Float? = null

    fun apply(values: FloatArray, light: Float) {
        require(values.size == history.size)
        val priorLight = previousLight
        previousLight = light
        var difference = 0f
        var samples = 0
        for (index in values.indices step 17) {
            difference += abs(values[index] - history[index])
            samples++
        }
        val reset = priorLight == null || abs(light - priorLight) > .22f ||
            difference / samples > .22f
        if (!reset) {
            for (index in values.indices) {
                val score = values[index]
                val before = history[index]
                if (score in .18f..0.84f && abs(score - before) < .32f) {
                    values[index] = .64f * score + .36f * before
                }
            }
        }
        values.copyInto(history)
    }
}
