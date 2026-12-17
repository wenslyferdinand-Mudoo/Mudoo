package com.mudoo.player

import android.content.Context
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.util.concurrent.atomic.AtomicBoolean

// Model file names align with GEMMA.md supported models.
// Files are stored in internal storage (filesDir) — not assets, which are read-only.
enum class GemmaModelType(
    val fileName: String,
    val expectedSha256: String,
    val minRamGb: Double,
) {
    E2B(
        fileName = "gemma-2b-it-q4_k_m.task",
        expectedSha256 = "",   // Set to actual SHA-256 when model is published
        minRamGb = 4.0,
    ),
    E4B(
        fileName = "gemma-4b-it-q4_k_m.task",
        expectedSha256 = "",   // Set to actual SHA-256 when model is published
        minRamGb = 8.0,
    ),
}

data class DownloadProgress(
    val modelType: GemmaModelType,
    val bytesDownloaded: Long,
    val totalBytes: Long,
    val percent: Int,
    val isComplete: Boolean,
    val error: String?,
)

class GemmaModelManager(private val context: Context) {

    private val modelsDir: File
        get() = context.filesDir.resolve("gemma_models").also { it.mkdirs() }

    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private var downloadJob: Job? = null
    private val isPaused = AtomicBoolean(false)

    private val _downloadProgress = MutableSharedFlow<DownloadProgress>(replay = 0)
    val downloadProgress: SharedFlow<DownloadProgress> = _downloadProgress

    // ── Model state ──────────────────────────────────────────

    suspend fun isModelPresent(type: GemmaModelType): Boolean = withContext(Dispatchers.IO) {
        modelsDir.resolve(type.fileName).exists()
    }

    suspend fun getModelPath(type: GemmaModelType): String? = withContext(Dispatchers.IO) {
        val file = modelsDir.resolve(type.fileName)
        if (file.exists()) file.absolutePath else null
    }

    suspend fun getStorageInfo(): Map<String, Any> = withContext(Dispatchers.IO) {
        val dir = modelsDir
        val totalUsedBytes = dir.walkTopDown().filter { it.isFile }.sumOf { it.length() }
        val models = GemmaModelType.entries.associate { type ->
            type.fileName to mapOf(
                "present" to dir.resolve(type.fileName).exists(),
                "sizeBytes" to (dir.resolve(type.fileName)
                    .takeIf { it.exists() }?.length() ?: 0L),
            )
        }
        mapOf(
            "modelsDir" to dir.absolutePath,
            "totalUsedBytes" to totalUsedBytes,
            "models" to models,
        )
    }

    // ── Download lifecycle ───────────────────────────────────

    fun startDownload(type: GemmaModelType, downloadUrl: String) {
        val parsedUrl = URL(downloadUrl)
        require(parsedUrl.protocol.equals("https", ignoreCase = true) && parsedUrl.host.isNotBlank()) {
            "Gemma model downloads require a valid HTTPS URL."
        }
        require(hasValidExpectedChecksum(type)) {
            "A valid SHA-256 checksum must be configured before downloading this Gemma model."
        }
        if (downloadJob?.isActive == true) return
        isPaused.set(false)
        downloadJob = scope.launch {
            val dest = modelsDir.resolve(type.fileName)
            val temp = modelsDir.resolve("${type.fileName}.part")
            try {
                performDownload(type, downloadUrl, temp, dest)
            } catch (e: InterruptedException) {
                // Paused — .part file preserved for resume
            } catch (e: Exception) {
                if (e is CancellationException) throw e
                _downloadProgress.emit(
                    DownloadProgress(
                        modelType = type,
                        bytesDownloaded = 0L,
                        totalBytes = 0L,
                        percent = 0,
                        isComplete = false,
                        error = e.message ?: "Unknown download error",
                    )
                )
            }
        }
    }

    fun pauseDownload() {
        isPaused.set(true)
        downloadJob?.cancel()
    }

    fun resumeDownload(type: GemmaModelType, downloadUrl: String) {
        if (downloadJob?.isActive == true) return
        isPaused.set(false)
        startDownload(type, downloadUrl)
    }

    fun deleteModel(type: GemmaModelType): Boolean {
        modelsDir.resolve("${type.fileName}.part").delete()
        return modelsDir.resolve(type.fileName).delete()
    }

    // ── Checksum ─────────────────────────────────────────────

    suspend fun verifyChecksum(type: GemmaModelType): Boolean = withContext(Dispatchers.IO) {
        verifyChecksumFile(type, modelsDir.resolve(type.fileName))
    }

    private fun hasValidExpectedChecksum(type: GemmaModelType): Boolean =
        type.expectedSha256.matches(Regex("(?i)^[a-f0-9]{64}$"))

    private fun verifyChecksumFile(type: GemmaModelType, file: File): Boolean {
        if (!hasValidExpectedChecksum(type) || !file.isFile) return false

        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(8192)
            while (true) {
                val read = input.read(buffer)
                if (read == -1) break
                digest.update(buffer, 0, read)
            }
        }
        val actual = digest.digest().joinToString("") { "%02x".format(it) }
        return actual.equals(type.expectedSha256, ignoreCase = true)
    }

    // ── Internal download ────────────────────────────────────

    private suspend fun performDownload(
        type: GemmaModelType,
        urlStr: String,
        temp: File,
        dest: File,
    ) {
        val resumeFrom = if (temp.exists()) temp.length() else 0L
        val connection = (URL(urlStr).openConnection() as HttpURLConnection).apply {
            connectTimeout = 15_000
            readTimeout = 30_000
            if (resumeFrom > 0) setRequestProperty("Range", "bytes=$resumeFrom-")
        }
        connection.connect()
        try {
            val responseCode = connection.responseCode
            if (responseCode == 416) {
                temp.delete()  // Stale resume offset — force clean restart
                throw java.io.IOException("HTTP 416: resume range invalid. Partial file cleared. Retry to start fresh.")
            }
            val serverContentLength = connection.contentLengthLong
            val totalBytes = if (resumeFrom > 0 && serverContentLength > 0) {
                resumeFrom + serverContentLength
            } else {
                serverContentLength
            }

            connection.inputStream.use { input ->
                FileOutputStream(temp, resumeFrom > 0).use { output ->
                    val buf = ByteArray(256 * 1024)
                    var downloaded = resumeFrom
                    var read: Int
                    while (input.read(buf).also { read = it } != -1) {
                        if (isPaused.get()) throw InterruptedException("Download paused by user")
                        output.write(buf, 0, read)
                        downloaded += read
                        _downloadProgress.emit(
                            DownloadProgress(
                                modelType = type,
                                bytesDownloaded = downloaded,
                                totalBytes = totalBytes,
                                percent = if (totalBytes > 0) ((downloaded * 100) / totalBytes).toInt() else 0,
                                isComplete = false,
                                error = null,
                            )
                        )
                    }
                }
            }

            if (!verifyChecksumFile(type, temp)) {
                throw SecurityException(
                    "Gemma model SHA-256 verification failed. The model was not installed."
                )
            }
            if (!temp.renameTo(dest)) {
                throw java.io.IOException("Unable to finalize the verified Gemma model file.")
            }
            _downloadProgress.emit(
                DownloadProgress(
                    modelType = type,
                    bytesDownloaded = totalBytes,
                    totalBytes = totalBytes,
                    percent = 100,
                    isComplete = true,
                    error = null,
                )
            )
        } finally {
            connection.disconnect()
        }
    }

    fun dispose() {
        scope.cancel()
    }
}
