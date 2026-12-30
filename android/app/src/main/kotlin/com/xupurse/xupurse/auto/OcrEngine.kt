package com.xupurse.xupurse.auto

import android.graphics.Bitmap
import android.graphics.Rect
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.chinese.ChineseTextRecognizerOptions
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * 自动记账：离线 OCR（ML Kit bundled 中文模型）。
 *
 * 为什么选 ML Kit bundled：
 * - 完全离线、不依赖 Google Play 服务（国产 ROM 大多没有 GMS）；
 * - 模型直接打进 APK（约 4MB/架构），不需要首次下载、没有模型版本管理；
 * - 只需「截图 → 逐行文字 + 坐标」，正好喂给 Dart 侧统一解析器。
 *
 * 只做「图 → 行文本 + 行框」这一件事；字段解析仍在 Dart 单点，避免两套规则漂移。
 */
object OcrEngine {

    data class Line(val text: String, val bounds: Rect)

    /** 单次识别等待上限：超过就放弃这一帧，不能卡住无障碍服务线程。 */
    private const val TIMEOUT_MS = 6000L

    /** 最多保留多少行：支付页文字很少，超过基本是商品详情页的长文案。 */
    private const val MAX_LINES = 120

    private val recognizer by lazy {
        TextRecognition.getClient(ChineseTextRecognizerOptions.Builder().build())
    }

    /**
     * 识别一张截图，按阅读顺序（上→下）返回行文本。
     *
     * 失败/超时返回空列表，调用方记 `ocr_failed` 即可，不抛异常。
     *
     * 串行化：无障碍服务与相册截图调账都可能调用，ML Kit 识别器不并发使用。
     * 调用方必须在后台线程（内部阻塞等待识别回调）。
     */
    @Synchronized
    fun recognize(bitmap: Bitmap): List<Line> {
        val latch = CountDownLatch(1)
        var lines: List<Line> = emptyList()
        try {
            val image = InputImage.fromBitmap(bitmap, 0)
            recognizer
                .process(image)
                .addOnSuccessListener { text ->
                    val result = ArrayList<Line>()
                    for (block in text.textBlocks) {
                        for (line in block.lines) {
                            val content = line.text.trim()
                            if (content.isEmpty()) continue
                            val box = line.boundingBox ?: continue
                            result.add(Line(content, box))
                            if (result.size >= MAX_LINES) break
                        }
                        if (result.size >= MAX_LINES) break
                    }
                    lines = result.sortedWith(
                        compareBy({ it.bounds.top }, { it.bounds.left }),
                    )
                }
                .addOnFailureListener { lines = emptyList() }
                .addOnCompleteListener { latch.countDown() }
        } catch (_: Throwable) {
            return emptyList()
        }
        try {
            if (!latch.await(TIMEOUT_MS, TimeUnit.MILLISECONDS)) return emptyList()
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
            return emptyList()
        }
        return lines
    }
}
