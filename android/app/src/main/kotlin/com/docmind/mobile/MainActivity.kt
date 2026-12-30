package com.docmind.mobile

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.ParcelFileDescriptor
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.latin.TextRecognizerOptions
import com.tom_roush.pdfbox.android.PDFBoxResourceLoader
import com.tom_roush.pdfbox.io.MemoryUsageSetting
import com.tom_roush.pdfbox.pdmodel.PDDocument
import com.tom_roush.pdfbox.text.PDFTextStripper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import kotlin.math.max
import kotlin.math.min

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PDFBoxResourceLoader.init(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "docmind/documents")
            .setMethodCallHandler { call, result ->
                val path = call.argument<String>("path")
                if (path == null || !File(path).isFile) {
                    result.error("MISSING_FILE", "Source document is unavailable.", null)
                    return@setMethodCallHandler
                }
                if (call.method != "extract" && call.method != "previewPdf") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                worker.execute {
                    try {
                        val value: Any = when (call.method) {
                            "extract" -> {
                                if (call.argument<String>("extension") == "pdf") extractPdf(path)
                                else {
                                    val text = recognize(InputImage.fromFilePath(applicationContext, Uri.fromFile(File(path))))
                                    mapOf("text" to text, "pages" to 1,
                                        "note" to if (text.isBlank()) "No readable text found in the image. Try clearer lighting or correct the text manually." else "")
                                }
                            }
                            else -> previewPdf(path, call.argument<Int>("page") ?: 0)
                        }
                        runOnUiThread { result.success(value) }
                    } catch (e: Exception) {
                        runOnUiThread { result.error("DOCUMENT_ERROR", e.localizedMessage ?: "Could not read document.", null) }
                    }
                }
            }
    }

    private fun recognize(image: InputImage): String {
        val recognizer = TextRecognition.getClient(TextRecognizerOptions.DEFAULT_OPTIONS)
        return try {
            Tasks.await(recognizer.process(image), 60, TimeUnit.SECONDS).text
        } finally {
            recognizer.close()
        }
    }

    private fun openPdf(path: String): PdfRenderer =
        PdfRenderer(ParcelFileDescriptor.open(File(path), ParcelFileDescriptor.MODE_READ_ONLY))

    private fun renderPage(renderer: PdfRenderer, number: Int, maxDimension: Int): Bitmap {
        return renderer.openPage(number).use { page ->
            val scale = maxDimension.toDouble() / max(page.width, page.height)
            val width = max(1, (page.width * scale).toInt())
            val height = max(1, (page.height * scale).toInt())
            Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888).also { image ->
                image.eraseColor(Color.WHITE)
                page.render(image, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
            }
        }
    }

    private fun extractPdf(path: String): Map<String, Any> {
        val allPages = mutableListOf<String>()
        val count: Int
        PDDocument.load(File(path), MemoryUsageSetting.setupTempFileOnly()).use { document ->
            count = document.numberOfPages
            val stripper = PDFTextStripper()
            stripper.sortByPosition = true
            for (page in 1..min(count, 120)) {
                stripper.startPage = page
                stripper.endPage = page
                allPages.add(stripper.getText(document).trim())
            }
        }
        var ocrPages = 0
        var skipped = 0
        if (allPages.any { it.length < 12 }) {
            try {
                openPdf(path).use { renderer ->
                    for (index in allPages.indices) {
                        if (allPages[index].length >= 12) continue
                        if (ocrPages >= 8) { skipped++; continue }
                        val bitmap = renderPage(renderer, index, 2200)
                        try {
                            allPages[index] = recognize(InputImage.fromBitmap(bitmap, 0)).trim()
                        } finally {
                            bitmap.recycle()
                        }
                        ocrPages++
                    }
                }
            } catch (_: Exception) {
                skipped += allPages.count { it.length < 12 }
            }
        }
        val notes = mutableListOf<String>()
        if (count > 120) notes.add("Text extraction processes the first 120 pages. The entire original PDF is preserved.")
        if (skipped > 0) notes.add("Some image-only pages could not be OCR-processed; scan OCR is limited to 8 pages per PDF.")
        if (allPages.all { it.isBlank() }) notes.add("No readable text detected. You can correct extracted text manually.")
        return mapOf("text" to allPages.joinToString("\u000C"), "pages" to count, "note" to notes.joinToString(" "))
    }

    private fun previewPdf(path: String, number: Int): String {
        val cache = File(cacheDir, "pdf_previews")
        cache.mkdirs()
        val target = File(cache, "${File(path).nameWithoutExtension}_${number}.png")
        if (!target.exists()) {
            openPdf(path).use { renderer ->
                require(number in 0 until renderer.pageCount) { "Page is out of range." }
                val bitmap = renderPage(renderer, number, 1400)
                try {
                    target.outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 95, it) }
                } finally {
                    bitmap.recycle()
                }
            }
        }
        return target.absolutePath
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }
}
