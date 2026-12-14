package com.example.cutpro

import android.app.ActivityManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.ImageDecoder
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.os.StatFs
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.tensorflow.lite.DataType
import org.tensorflow.lite.Interpreter
import java.io.File
import java.io.IOException
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

internal class OfflineImageChannel(context: Context, messenger: BinaryMessenger) {
    private val app = context.applicationContext
    private val channel = MethodChannel(messenger, "cutpro/offline_image")
    private val main = Handler(Looper.getMainLooper())
    private val worker = Executors.newSingleThreadExecutor()
    private var current: Task? = null
    private var closed = false

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> result.success(compatibility())
                "videoRates" -> result.success(availableRates())
                "checkVideoStorage" -> {
                    val frames = call.argument<Int>("frames") ?: 0
                    val rate = call.argument<Int>("rate") ?: 6
                    val edge = call.argument<Int>("edge") ?: 720
                    val reserveBytes = frames * edge.toLong() * edge * 7 + 32L * 1024 * 1024
                    if (rate !in availableRates()) {
                        result.error("MEMORY", "Select a lower frame rate or free memory before processing.", null)
                    } else if (edge !in setOf(540, 720) || frames !in 2..maximumFramesAt(rate) ||
                        StatFs(app.cacheDir.path).availableBytes < reserveBytes) {
                        result.error("STORAGE", "Free additional app storage or use a shorter clip for person processing.", null)
                    } else result.success(null)
                }
                "cancel" -> {
                    current?.cancel()
                    result.success(null)
                }
                "process", "processSequence" -> {
                    val trackOnly = call.argument<Boolean>("trackOnly") == true
                    val input = call.argument<String>("input")
                    val output = call.argument<String>("output")
                    val frame = call.argument<Boolean>("frame") == true
                    val sequence = call.method == "processSequence"
                    if (input == null || output == null) {
                        result.error("INPUT", "Select a readable still image.", null)
                    } else if (current != null) {
                        result.error("BUSY", "Another image operation is running.", null)
                    } else {
                        val task = Task()
                        current = task
                        worker.execute {
                            try {
                                compatibility()?.let { throw IOException(it) }
                                val source = cacheFile(input)
                                val target = cacheFile(output)
                                val dimensions = if (sequence) {
                                    processSequence(task, source, target, trackOnly)
                                } else {
                                    if (source == target || !source.isFile || target.exists()) {
                                        throw IOException("The isolated image files are not available.")
                                    }
                                    withSegmenter(task) { engine ->
                                        process(task, engine, source, target, frame)
                                    }
                                }
                                task.check()
                                complete(task) { result.success(dimensions) }
                            } catch (error: Exception) {
                                complete(task) {
                                    if (task.cancelled.get()) result.error("CANCELLED", "Image processing cancelled.", null)
                                    else result.error("SEGMENTATION", error.message ?: "Could not process this image.", null)
                                }
                            } catch (_: OutOfMemoryError) {
                                complete(task) { result.error("MEMORY", "Close other apps before processing this image.", null) }
                            } catch (_: LinkageError) {
                                complete(task) { result.error("RUNTIME", "The image model runtime could not load on this device.", null) }
                            }
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun compatibility(): String? =
        if (Build.VERSION.SDK_INT < 28 || !Process.is64Bit()) "Image AI requires Android 9 or newer on a 64-bit device."
        else null

    private fun cacheFile(path: String): File {
        val file = File(path).canonicalFile
        if (!file.path.startsWith(app.cacheDir.canonicalPath + File.separator)) {
            throw IOException("Image processing requires an app-local input and output.")
        }
        return file
    }

    private fun complete(task: Task, reply: () -> Unit) {
        main.post {
            if (!closed && current === task) {
                current = null
                reply()
            }
        }
    }

    private fun update(task: Task, stage: String, percent: Double?) {
        main.post {
            if (!closed && current === task && !task.cancelled.get()) {
                channel.invokeMethod("progress", mapOf("stage" to stage, "fraction" to percent))
            }
        }
    }

    private fun processSequence(task: Task, source: File, target: File, trackOnly: Boolean): Map<String, Any> {
        val frames = source.listFiles()?.filter { it.isFile && it.name.matches(Regex("frame_[0-9]{4}\\.png")) }
            ?.sortedBy { it.name } ?: throw IOException("The extracted video frames are unavailable.")
        if (!target.isDirectory || target.list()?.isNotEmpty() != false || frames.size !in 2..MAX_VIDEO_FRAMES ||
            frames.withIndex().any { (index, file) -> file.name != "frame_" + (index + 1).toString().padStart(4, '0') + ".png" }) {
            throw IOException("The video cutout needs 2 to $MAX_VIDEO_FRAMES consecutive image frames.")
        }
        var subjects = 0
        val positions = mutableListOf<Map<String, Int>>()
        var imageWidth = 0
        var imageHeight = 0
        val tensors = SegmentBuffers()
        val temporal = TemporalMask(256 * 256)
        withSegmenter(task) { engine ->
            for ((index, input) in frames.withIndex()) {
                task.check()
                update(task, "Processing video frame ${index + 1} of ${frames.size}", index.toDouble() / frames.size)
                val result = process(task, engine, input, if (trackOnly) null else File(target, input.name),
                    frame = false, sequence = true, tensors = tensors, temporal = temporal)
                if ((result["subjectPixels"] ?: 0) > 0) {
                    subjects++
                    if (trackOnly) {
                        imageWidth = result.getValue("width")
                        imageHeight = result.getValue("height")
                        positions.add(mapOf("index" to index, "centerX" to result.getValue("centerX"),
                            "centerY" to result.getValue("centerY")))
                    }
                }
                input.delete()
            }
        }
        if (subjects == 0) throw IOException("The model did not detect a person in this video excerpt.")
        if (!trackOnly) return mapOf("frames" to frames.size)
        return mapOf("frames" to frames.size, "positions" to positions,
            "width" to imageWidth, "height" to imageHeight)
    }

    private fun availableRates(): List<Int> {
        if (compatibility() != null) return emptyList()
        val memory = ActivityManager.MemoryInfo()
        app.getSystemService(ActivityManager::class.java)?.getMemoryInfo(memory) ?: return emptyList()
        if (memory.lowMemory || memory.availMem < 128L * 1024 * 1024) return emptyList()
        val mib = 1024L * 1024
        return buildList {
            add(6)
            if (memory.totalMem >= 3400 * mib && memory.availMem >= 384 * mib) add(12)
            if (memory.totalMem >= 5200 * mib && memory.availMem >= 896 * mib) add(24)
        }
    }

    private fun <T> withSegmenter(task: Task, run: (Interpreter) -> T): T {
        val memory = ActivityManager.MemoryInfo()
        val manager = app.getSystemService(ActivityManager::class.java)
            ?: throw IOException("Could not check available device memory.")
        manager.getMemoryInfo(memory)
        if (memory.lowMemory || memory.availMem < 128L * 1024 * 1024) {
            throw IOException("Close other apps before processing an image.")
        }
        val bytes = app.assets.open("offline_ai/selfie_segmenter.tflite").use { it.readBytes() }
        val model = buffer(bytes.size).apply { put(bytes); rewind() }
        return Interpreter(model, Interpreter.Options().setNumThreads((Runtime.getRuntime().availableProcessors() / 2).coerceIn(1, 4)).setCancellable(true)).use { engine ->
            task.attach(engine)
            try {
                task.check()
                if (!engine.getInputTensor(0).shape().contentEquals(intArrayOf(1, 256, 256, 3)) ||
                    !engine.getOutputTensor(0).shape().contentEquals(intArrayOf(1, 256, 256, 1)) ||
                    engine.getInputTensor(0).dataType() != DataType.FLOAT32 ||
                    engine.getOutputTensor(0).dataType() != DataType.FLOAT32) {
                    throw IOException("The installed person-segmentation model has an unexpected tensor layout.")
                }
                run(engine)
            } finally {
                task.detach()
            }
        }
    }

    @android.annotation.TargetApi(28)
    private fun process(task: Task, engine: Interpreter, source: File, target: File?, frame: Boolean,
                        sequence: Boolean = false, tensors: SegmentBuffers = SegmentBuffers(),
                        temporal: TemporalMask? = null): Map<String, Int> {
        if (!sequence) update(task, "Decoding image", 0.05)
        val bitmap = ImageDecoder.decodeBitmap(ImageDecoder.createSource(source)) { decoder, info, _ ->
            val w = info.size.width
            val h = info.size.height
            val scale = min(1.0, 1920.0 / max(w, h))
            decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            decoder.setTargetSize(max(1, (w * scale).roundToInt()), max(1, (h * scale).roundToInt()))
        }
        try {
            task.check()
            val w = bitmap.width
            val h = bitmap.height
            val pixels = tensors.pixels(w * h)
            bitmap.getPixels(pixels, 0, w, 0, 0, w, h)
            val geometry = MaskGeometry(w, h, 256)
            val input = tensors.input.apply { clear() }
            var luma = 0L
            var lumaSamples = 0
            for (y in 0 until 256) {
                task.check()
                for (x in 0 until 256) {
                    val sample = geometry.inputPixel(x, y)
                    val color = if (sample == null) Color.BLACK else pixels[sample]
                    if (temporal != null && sample != null && (x and 15) == 0 && (y and 15) == 0) {
                        luma += 54L * Color.red(color) + 183L * Color.green(color) + 19L * Color.blue(color)
                        lumaSamples++
                    }
                    input.putFloat(Color.red(color) / 255f)
                    input.putFloat(Color.green(color) / 255f)
                    input.putFloat(Color.blue(color) / 255f)
                }
            }
            input.rewind()
            val output = tensors.output.apply { clear() }
            if (!sequence) update(task, "Identifying the person on this device", null)
            engine.run(input, output)
            task.check()
            output.rewind()
            val mask = tensors.mask
            output.asFloatBuffer().get(mask)
            if (mask.any { !it.isFinite() }) throw IOException("The model returned an invalid person mask.")
            if (temporal != null && lumaSamples > 0) {
                temporal.apply(mask, luma.toFloat() / (lumaSamples * 65280f))
            }
            var left = w
            var top = h
            var right = -1
            var bottom = -1
            var count = 0
            val chunk = max(1, h / 20)
            for (y in 0 until h) {
                task.check()
                if (!sequence && y % chunk == 0) update(task, "Applying the person mask", 0.55 + 0.35 * y / h)
                for (x in 0 until w) {
                    val i = y * w + x
                    val score = geometry.confidence(mask, x, y)
                    if (score >= .6f && Color.alpha(pixels[i]) > 16) {
                        left = min(left, x); top = min(top, y)
                        right = max(right, x); bottom = max(bottom, y)
                        count++
                    }
                    if (!frame && target != null) {
                        val unit = ((score - .34f) / .34f).coerceIn(0f, 1f)
                        val alpha = (Color.alpha(pixels[i]) * unit * unit * (3 - 2 * unit)).roundToInt()
                        pixels[i] = (pixels[i] and 0x00ffffff) or (alpha shl 24)
                    }
                }
            }
            val detected = count >= max(24, w * h / 500)
            if (!detected && !sequence) throw IOException("The model did not detect a person in this image.")
            if (target == null) {
                return mapOf("width" to w, "height" to h, "subjectPixels" to if (detected) count else 0,
                    "centerX" to ((left + right + 1) * 1000.0 / w - 1000).roundToInt(),
                    "centerY" to ((top + bottom + 1) * 1000.0 / h - 1000).roundToInt())
            }
            if (!detected) pixels.fill(0)
            val area = if (!frame) intArrayOf(0, 0, w, h) else {
                val mx = max(6, (right - left) / 6)
                val my = max(6, (bottom - top) / 6)
                intArrayOf(max(0, left - mx), max(0, top - my), min(w, right + mx + 1), min(h, bottom + my + 1))
            }
            task.check()
            if (!sequence) update(task, "Writing the image layer", .95)
            val width = area[2] - area[0]
            val height = area[3] - area[1]
            val rendered = Bitmap.createBitmap(pixels, area[1] * w + area[0], w, width, height, Bitmap.Config.ARGB_8888)
            var success = false
            try {
                target.outputStream().use { stream ->
                    if (!rendered.compress(Bitmap.CompressFormat.PNG, 100, stream)) {
                        throw IOException("Could not encode the output PNG image.")
                    }
                }
                task.check()
                success = true
            } finally {
                rendered.recycle()
                if (!success) target.delete()
            }
            return mapOf("width" to width, "height" to height, "subjectPixels" to if (detected) count else 0)
        } finally {
            bitmap.recycle()
        }
    }

    private inner class SegmentBuffers {
        val input = buffer(256 * 256 * 3 * 4)
        val output = buffer(256 * 256 * 4)
        val mask = FloatArray(256 * 256)
        private var framePixels = IntArray(0)
        fun pixels(size: Int): IntArray {
            if (framePixels.size != size) framePixels = IntArray(size)
            return framePixels
        }
    }

    private companion object {
        const val MAX_VIDEO_FRAMES = 480
        fun maximumFramesAt(rate: Int) = when (rate) {
            6, 12 -> 360
            24 -> MAX_VIDEO_FRAMES
            else -> 0
        }
    }

    private fun buffer(size: Int): ByteBuffer = ByteBuffer.allocateDirect(size).order(ByteOrder.nativeOrder())

    fun close() {
        closed = true
        current?.cancel()
        current = null
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }

    private class Task {
        val cancelled = AtomicBoolean(false)
        private var engine: Interpreter? = null
        fun check() {
            if (cancelled.get()) throw IOException("Image processing cancelled.")
        }
        @Synchronized fun attach(value: Interpreter) { engine = value }
        @Synchronized fun detach() { engine = null }
        @Synchronized fun cancel() {
            cancelled.set(true)
            runCatching { engine?.setCancelled(true) }
        }
    }

    private class MaskGeometry(val width: Int, val height: Int, val size: Int) {
        private val scale = min(size.toFloat() / width, size.toFloat() / height)
        private val padX = (size - width * scale) / 2
        private val padY = (size - height * scale) / 2

        fun inputPixel(x: Int, y: Int): Int? {
            val sx = (x + .5f - padX) / scale
            val sy = (y + .5f - padY) / scale
            return if (sx >= 0 && sx < width && sy >= 0 && sy < height) sy.toInt() * width + sx.toInt()
                else null
        }

        fun confidence(values: FloatArray, x: Int, y: Int): Float {
            val fx = ((x + .5f) * scale + padX - .5f).coerceIn(0f, size - 1f)
            val fy = ((y + .5f) * scale + padY - .5f).coerceIn(0f, size - 1f)
            val x0 = floor(fx).toInt()
            val x1 = ceil(fx).toInt()
            val y0 = floor(fy).toInt()
            val y1 = ceil(fy).toInt()
            val dx = fx - x0
            val dy = fy - y0
            val top = values[y0 * size + x0] * (1 - dx) + values[y0 * size + x1] * dx
            val bottom = values[y1 * size + x0] * (1 - dx) + values[y1 * size + x1] * dx
            return top * (1 - dy) + bottom * dy
        }
    }
}
