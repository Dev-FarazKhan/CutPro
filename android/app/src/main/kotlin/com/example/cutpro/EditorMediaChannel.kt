package com.example.cutpro

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.MediaRecorder
import android.media.PlaybackParams
import android.os.Build
import android.os.StatFs
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.math.abs

internal class EditorMediaChannel(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "cutpro/editor_media")
    private val players = mutableMapOf<String, PreviewTrack>()
    private var recorder: MediaRecorder? = null

    init {
        channel.setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "renderFreeBytes" -> {
                        result.success(StatFs(context.cacheDir.path).availableBytes)
                        return@setMethodCallHandler
                    }
                    "syncAudio" -> {
                        val tracks = call.arguments as List<*>
                        val active = mutableSetOf<String>()
                        for (entry in tracks) {
                            val track = entry as Map<*, *>
                            val id = track["id"] as String
                            val path = track["path"] as String
                            active.add(id)
                            if (players[id]?.path != path) players.remove(id)?.close()
                            val player = players.getOrPut(id) { PreviewTrack(path) }
                            player.sync(
                                (track["position"] as Number).toInt(),
                                (track["gain"] as Number).toFloat(),
                                (track["speed"] as Number).toFloat(),
                            )
                        }
                        (players.keys - active).forEach { players.remove(it)?.close() }
                    }
                    "startRecording" -> startRecording(call.arguments as String)
                    "stopRecording" -> stopRecording()
                    "stopMedia" -> release()
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                result.success(null)
            } catch (_: Exception) {
                result.error("EDITOR_MEDIA", "The media operation failed.", null)
            }
        }
    }

    private fun startRecording(path: String) {
        check(recorder == null)
        @Suppress("DEPRECATION")
        val next = if (Build.VERSION.SDK_INT >= 31) MediaRecorder(context) else MediaRecorder()
        try {
            next.setAudioSource(MediaRecorder.AudioSource.MIC)
            next.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            next.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            next.setOutputFile(path)
            next.prepare()
            next.start()
            recorder = next
        } catch (error: Exception) {
            next.release()
            throw error
        }
    }

    private fun stopRecording() {
        val current = recorder ?: return
        recorder = null
        try {
            current.stop()
        } finally {
            current.release()
        }
    }

    private fun release() {
        players.values.forEach { it.close() }
        players.clear()
        runCatching { stopRecording() }
    }

    fun close() {
        channel.setMethodCallHandler(null)
        release()
    }

    private class PreviewTrack(val path: String) {
        private val player = MediaPlayer()
        private var ready = false
        private var closed = false
        private var failed = false
        private var position = 0
        private var gain = 0f
        private var speed = 1f
        private var appliedSpeed = 1f

        init {
            try {
                player.setAudioAttributes(
                    AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build()
                )
                player.setDataSource(path)
                player.setOnPreparedListener {
                    if (!closed) {
                        ready = true
                        runCatching { apply(forceSeek = true) }.onFailure { failed = true }
                    }
                }
                player.setOnErrorListener { _, _, _ ->
                    if (!closed) failed = true
                    true
                }
                player.prepareAsync()
            } catch (error: Exception) {
                close()
                throw error
            }
        }

        fun sync(position: Int, gain: Float, speed: Float) {
            check(!failed)
            this.position = position
            this.gain = gain
            this.speed = speed
            if (ready) apply(forceSeek = false)
        }

        private fun apply(forceSeek: Boolean) {
            if (position >= player.duration) {
                if (player.isPlaying) player.pause()
                return
            }
            player.setVolume(gain, gain)
            if (forceSeek || abs(player.currentPosition - position) > 180) {
                if (Build.VERSION.SDK_INT >= 26) {
                    player.seekTo(position.toLong(), MediaPlayer.SEEK_CLOSEST)
                } else {
                    @Suppress("DEPRECATION")
                    player.seekTo(position)
                }
            }
            if (appliedSpeed != speed) {
                player.playbackParams = PlaybackParams().setSpeed(speed).setPitch(1f)
                appliedSpeed = speed
            }
            if (!player.isPlaying) player.start()
        }

        fun close() {
            closed = true
            player.release()
        }
    }
}
