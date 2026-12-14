package com.example.cutpro

import androidx.annotation.Keep

internal object OfflineSpeechNative {
    val available: Boolean = runCatching { System.loadLibrary("cutpro_speech") }.isSuccess

    external fun create(): Long
    external fun cancel(handle: Long)
    external fun destroy(handle: Long)

    external fun transcribe(
        handle: Long, model: String, pcm: String, language: String, threads: Int, signal: Signal,
        ranges: IntArray?, beam: Int, alignToAudio: Boolean,
    ): ByteArray

    @Keep
    class Signal(private val progress: (Int) -> Unit) {
        @Keep
        fun onNativeProgress(value: Int) = progress(value)
    }
}
