package com.microart.microart

import android.content.Intent
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import java.io.ByteArrayOutputStream
import kotlin.math.roundToInt
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val NATIVE_CHANNEL = "microart/native"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NATIVE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "moveTaskToBack" -> {
                        moveTaskToBack(true)
                        result.success(null)
                    }
                    "bringToFront" -> {
                        val intent = Intent(this, MainActivity::class.java).apply {
                            addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(null)
                    }
                    "extractPreviewFrames" -> {
                        val path = call.argument<String>("path")
                        val startMs = call.argument<Number>("startMs")?.toLong()
                        val frameCount = call.argument<Number>("frameCount")?.toInt() ?: 3
                        if (path == null || startMs == null || startMs < 0 || (frameCount != 3 && frameCount != 10)) {
                            result.error("invalid_preview", "Invalid preview path, start time, or frame count", null)
                        } else {
                            Thread {
                                try {
                                    val frames = extractPreviewFrames(path, startMs, frameCount)
                                    runOnUiThread { result.success(frames) }
                                } catch (error: Exception) {
                                    runOnUiThread { result.error("preview_failed", error.message, null) }
                                }
                            }.start()
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
    private fun extractPreviewFrames(path: String, startMs: Long, frameCount: Int): List<ByteArray> {
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(path)
            val durationMs = retriever.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
                ?.toLongOrNull() ?: error("Unknown video duration")
            val offsets = if (frameCount == 3) listOf(4000L, 5000L, 6000L)
                          else List(frameCount) { index -> 500L + 1000L * index }
            require(startMs + offsets.last() < durationMs) { "Video is too short for preview" }
            return offsets.map { offset ->
                val frameMs = startMs + offset
                val bitmap = retriever.getFrameAtTime(
                    frameMs * 1000L, MediaMetadataRetriever.OPTION_CLOSEST
                ) ?: error("Could not extract preview")
                var scaled = bitmap
                try {
                    val scale = minOf(1f, 640f / maxOf(bitmap.width, bitmap.height))
                    if (scale < 1f) {
                        scaled = Bitmap.createScaledBitmap(
                            bitmap,
                            (bitmap.width * scale).roundToInt().coerceAtLeast(1),
                            (bitmap.height * scale).roundToInt().coerceAtLeast(1),
                            true
                        )
                    }
                    ByteArrayOutputStream().use { output ->
                        check(scaled.compress(Bitmap.CompressFormat.JPEG, 80, output))
                        output.toByteArray()
                    }
                } finally {
                    if (scaled !== bitmap) scaled.recycle()
                    bitmap.recycle()
                }
            }
        } finally {
            retriever.release()
        }
    }
}
