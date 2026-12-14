package com.example.cutpro

import android.app.ActivityManager
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.StatFs
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.net.URL
import java.security.MessageDigest
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import javax.net.ssl.HttpsURLConnection

internal class OfflineCaptionChannel(context: Context, messenger: BinaryMessenger) {
    private val app = context.applicationContext
    private val channel = MethodChannel(messenger, "cutpro/offline_captions")
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private val directory = File(app.noBackupFilesDir, "offline_models")
    private fun modelFile(model: Model) = File(directory, model.fileName)
    private var active: Task? = null
    private var closed = false

    init {
        channel.setMethodCallHandler { call, result ->
            val model = models[call.argument<String>("model") ?: "tiny"]
            if (model == null) {
                result.error("INPUT", "Choose an available speech model.", null)
                return@setMethodCallHandler
            }
            val file = modelFile(model)
            when (call.method) {
                "status" -> {
                    val reason = compatibility()
                    val memory = if (reason == null) speechMemoryInfo() else null
                    val small = models.getValue("small")
                    result.success(mapOf(
                        "supported" to (reason == null),
                        "reason" to reason,
                        "tinyInstalled" to (modelFile(models.getValue("tiny")).length() == models.getValue("tiny").bytes),
                        "baseInstalled" to (modelFile(models.getValue("base")).length() == models.getValue("base").bytes),
                        "smallInstalled" to (modelFile(small).length() == small.bytes),
                        "smallEligible" to (memory != null && !memory.lowMemory &&
                            memory.availMem >= small.memoryMiB * 1024L * 1024),
                    ))
                }
                "checkScratch" -> {
                    val required = call.argument<Number>("bytes")?.toLong() ?: 0L
                    if (required <= 0L || StatFs(app.cacheDir.path).availableBytes < required) {
                        result.error("STORAGE", "Free app storage before preparing audio for the full timeline.", null)
                    } else result.success(null)
                }
                "cancel" -> {
                    active?.cancel()
                    result.success(null)
                }
                "install" -> runTask(result) { task ->
                    install(task, model)
                    null
                }
                "remove" -> {
                    if (active != null) {
                        result.error("BUSY", "Finish caption generation before removing its model.", null)
                    } else if (file.exists() && !file.delete()) {
                        result.error("STORAGE", "Could not remove the speech model.", null)
                    } else {
                        result.success(null)
                    }
                }
                "transcribe" -> {
                    val path = call.argument<String>("pcm")
                    val language = call.argument<String>("language")
                    val ranges = call.argument<IntArray>("ranges")
                    if (path == null || (language != "en" && language != "ur" && language != "auto")) {
                        result.error("INPUT", "Choose an eligible clip and a supported language.", null)
                    } else {
                        runTask(result) { task -> transcribe(task, path, language, model, ranges) }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun compatibility(): String? =
        if (!Process.is64Bit()) "Offline captions require a 64-bit Android device."
        else if (!OfflineSpeechNative.available) "The speech engine is unavailable for this Android ABI."
        else null

    private fun runTask(result: MethodChannel.Result, block: (Task) -> ByteArray?) {
        if (active != null) {
            result.error("BUSY", "Another offline caption operation is running.", null)
            return
        }
        val task = Task()
        active = task
        worker.execute {
            try {
                compatibility()?.let { throw IOException(it) }
                val output = block(task)
                task.check()
                complete(task) {
                    if (task.cancelled.get()) {
                        result.error("CANCELLED", "Caption operation cancelled.", null)
                    } else {
                        result.success(output)
                    }
                }
            } catch (_: Cancelled) {
                complete(task) { result.error("CANCELLED", "Caption operation cancelled.", null) }
            } catch (error: Exception) {
                complete(task) {
                    if (task.cancelled.get()) {
                        result.error("CANCELLED", "Caption operation cancelled.", null)
                    } else {
                        result.error("CAPTION_ENGINE", error.message ?: "Could not complete offline captions.", null)
                    }
                }
            } catch (_: OutOfMemoryError) {
                complete(task) { result.error("MEMORY", "Close other apps or choose a shorter clip.", null) }
            } finally {
                task.releaseNative()
            }
        }
    }

    private fun complete(task: Task, reply: () -> Unit) {
        main.post {
            if (!closed && active === task) {
                active = null
                reply()
            }
        }
    }

    private fun progress(task: Task, stage: String, fraction: Double) {
        main.post {
            if (!closed && active === task && !task.cancelled.get()) {
                channel.invokeMethod("progress", mapOf("stage" to stage, "fraction" to fraction.coerceIn(0.0, 1.0)))
            }
        }
    }

    private fun install(task: Task, model: Model) {
        if (verifiedModel(task, model)) return
        val destination = modelFile(model)
        if (!directory.exists() && !directory.mkdirs()) throw IOException("Could not create local model storage.")
        val minimumBytes = model.bytes + 16L * 1024 * 1024
        if (StatFs(directory.path).availableBytes < minimumBytes) {
            throw IOException("Free at least ${(minimumBytes + 999999) / 1000000} MB before downloading this model.")
        }
        val temporary = File(directory, "${model.fileName}.partial")
        try {
            val connection = openModelConnection(task, model)
            try {
                val size = connection.contentLengthLong
                if (size > 0 && size != model.bytes) throw IOException("Unexpected model download size.")
                val digest = MessageDigest.getInstance("SHA-256")
                connection.inputStream.use { input ->
                    temporary.outputStream().use { output ->
                        val buffer = ByteArray(64 * 1024)
                        var total = 0L
                        var reported = -1
                        while (true) {
                            task.check()
                            val count = input.read(buffer)
                            if (count < 0) break
                            total += count
                            if (total > model.bytes) throw IOException("The model download exceeded its expected size.")
                            digest.update(buffer, 0, count)
                            output.write(buffer, 0, count)
                            val percent = (total * 100 / model.bytes).toInt()
                            if (percent != reported) {
                                reported = percent
                                progress(task, "Downloading speech model", total.toDouble() / model.bytes)
                            }
                        }
                        output.fd.sync()
                        task.check()
                        if (total != model.bytes || !digest.digest().contentEquals(model.hash)) {
                            throw IOException("The speech model failed its integrity check. Download it again.")
                        }
                    }
                }
                if (!temporary.renameTo(destination)) throw IOException("Could not install the verified model.")
            } finally {
                connection.disconnect()
            }
        } finally {
            temporary.delete()
        }
    }

    private fun openModelConnection(task: Task, model: Model): HttpsURLConnection {
        var url = URL(MODEL_ROOT + model.remoteName + "?download=true")
        repeat(6) {
            task.check()
            if (url.protocol != "https") throw IOException("The model host returned an insecure redirect.")
            val connection = url.openConnection() as HttpsURLConnection
            connection.instanceFollowRedirects = false
            connection.connectTimeout = 12000
            connection.readTimeout = 7000
            connection.setRequestProperty("Accept-Encoding", "identity")
            try {
                val response = connection.responseCode
                if (response == 200) return connection
                if (response !in setOf(301, 302, 303, 307, 308)) {
                    throw IOException("The speech model host returned HTTP $response.")
                }
                val next = connection.getHeaderField("Location")
                    ?: throw IOException("The speech model redirect is incomplete.")
                url = URL(url, next)
                connection.disconnect()
            } catch (error: Exception) {
                connection.disconnect()
                throw error
            }
        }
        throw IOException("The speech model host returned too many redirects.")
    }

    private fun verifiedModel(task: Task, model: Model): Boolean {
        val file = modelFile(model)
        if (file.length() != model.bytes) return false
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                task.check()
                val count = input.read(buffer)
                if (count < 0) break
                digest.update(buffer, 0, count)
            }
        }
        return digest.digest().contentEquals(model.hash)
    }

    private fun speechMemoryInfo(): ActivityManager.MemoryInfo? {
        val manager = app.getSystemService(ActivityManager::class.java) ?: return null
        return ActivityManager.MemoryInfo().also { manager.getMemoryInfo(it) }
    }

    private fun transcribe(task: Task, path: String, language: String, model: Model, ranges: IntArray?): ByteArray {
        val memory = speechMemoryInfo() ?: throw IOException("Could not check available device memory.")
        if (memory.lowMemory || memory.availMem < model.memoryMiB * 1024L * 1024) {
            throw IOException("Free ${model.memoryMiB} MiB of memory, close other apps, or select the smaller speech model.")
        }
        val input = File(path).canonicalFile
        if (!input.path.startsWith(app.cacheDir.canonicalPath + File.separator) || !input.isFile) {
            throw IOException("The extracted caption audio is unavailable.")
        }
        progress(task, "Loading speech model", 0.0)
        if (!verifiedModel(task, model)) throw IOException("Download the speech model before transcribing.")
        val handle = task.createNative()
        val signal = OfflineSpeechNative.Signal { value ->
            progress(task, "Transcribing on this device", value / 100.0)
        }
        // Keep Whisper's optional DTW workspace out of the model's RAM budget.
        val alignToAudio = memory.availMem >= (model.memoryMiB + 160) * 1024L * 1024
        val beam = if (language == "ur" && memory.availMem >= (model.memoryMiB + 128) * 1024L * 1024) 4 else 1
        return OfflineSpeechNative.transcribe(
            handle, modelFile(model).path, input.path, language,
            (Runtime.getRuntime().availableProcessors() / 2).coerceIn(1, 4), signal, ranges, beam, alignToAudio,
        )
    }

    fun close() {
        closed = true
        active?.cancel()
        active = null
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }

    private class Cancelled : Exception()

    private class Task {
        val cancelled = AtomicBoolean(false)
        private var native = 0L

        fun check() {
            if (cancelled.get()) throw Cancelled()
        }

        @Synchronized
        fun createNative(): Long {
            check()
            native = OfflineSpeechNative.create()
            if (native == 0L) throw IOException("Could not allocate the speech engine.")
            return native
        }

        @Synchronized
        fun cancel() {
            cancelled.set(true)
            if (native != 0L) OfflineSpeechNative.cancel(native)
        }

        @Synchronized
        fun releaseNative() {
            if (native != 0L) OfflineSpeechNative.destroy(native)
            native = 0L
        }
    }

    private class Model(val remoteName: String, val fileName: String, val bytes: Long,
                        val memoryMiB: Int, sha256: String) {
        val hash = sha256.chunked(2).map { it.toInt(16).toByte() }.toByteArray()
    }

    companion object {
        private const val MODEL_ROOT = "https://huggingface.co/ggerganov/whisper.cpp/resolve/" +
            "c521a4b02f422512d734391fdf08bb08c0862f68/"
        private val models = mapOf(
            "tiny" to Model("ggml-tiny-q5_1.bin", "whisper-tiny-multilingual-q5_1.bin",
                32152673L, 384, "818710568da3ca15689e31a743197b520007872ff9576237bda97bd1b469c3d7"),
            "base" to Model("ggml-base-q5_1.bin", "whisper-base-multilingual-q5_1.bin",
                59707625L, 640, "422f1ae452ade6f30a004d7e5c6a43195e4433bc370bf23fac9cc591f01a8898"),
            "small" to Model("ggml-small-q5_1.bin", "whisper-small-multilingual-q5_1.bin",
                190085487L, 1152, "ae85e4a935d7a567bd102fe55afc16bb595bdb618e11b2fc7591bc08120411bb"),
        )
    }
}
