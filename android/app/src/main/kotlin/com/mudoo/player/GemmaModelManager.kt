package com.mudoo.player

import android.content.Context
import android.util.Log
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

private const val TAG = "GemmaModelManager"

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
        verifyFileChecksum(modelsDir.resolve(type.fileName), type.expectedSha256)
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

            val finalBytes = temp.length()
            if (totalBytes > 0 && finalBytes != totalBytes) {
                // Keep the .part file so the next attempt resumes correctly.
                throw java.io.IOException(
                    "Incomplete download: expected $totalBytes bytes, received $finalBytes bytes."
                )
            }

            val expected = type.expectedSha256.trim()
            if (isValidSha256Hex(expected)) {
                if (!verifyFileChecksum(temp, expected)) {
                    temp.delete()
                    throw java.io.IOException("SHA-256 checksum verification failed.")
                }
            } else {
                // No trusted fingerprint configured: the model still loads
                // locally, but it is never treated as integrity-verified.
                Log.w(TAG, "SHA-256 fingerprint not configured for ${type.fileName}; model promoted without integrity verification.")
            }

            promoteModelFile(temp, dest)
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

    internal companion object {

        /** True only for a well-formed 64-char hexadecimal SHA-256 fingerprint. */
        fun isValidSha256Hex(value: String): Boolean {
            val v = value.trim()
            return v.length == 64 && v.all { c ->
                c in '0'..'9' || c in 'a'..'f' || c in 'A'..'F'
            }
        }

        /**
         * Strict integrity check: an empty or malformed expected fingerprint is
         * never accepted as valid — it means "cannot verify", not "verified".
         */
        fun verifyFileChecksum(file: File, expectedSha256: String): Boolean {
            val expected = expectedSha256.trim()
            if (!isValidSha256Hex(expected)) return false
            if (!file.exists()) return false
            return computeSha256Hex(file).equals(expected, ignoreCase = true)
        }

        fun computeSha256Hex(file: File): String {
            val digest = MessageDigest.getInstance("SHA-256")
            file.inputStream().use { input ->
                val buf = ByteArray(8192)
                var read: Int
                while (input.read(buf).also { read = it } != -1) {
                    digest.update(buf, 0, read)
                }
            }
            return digest.digest().joinToString("") { "%02x".format(it) }
        }

        /**
         * Atomically promote a downloaded file to [dest] while preserving the
         * previous model: dest is moved aside first and restored if the
         * promotion fails, so a failed update never destroys a working model.
         */
        fun promoteModelFile(temp: File, dest: File) {
            val backup = File(dest.parentFile, "${dest.name}.bak")
            if (backup.exists() && !backup.delete()) {
                throw java.io.IOException("Cannot clear stale backup ${backup.absolutePath}")
            }
            if (dest.exists() && !dest.renameTo(backup)) {
                throw java.io.IOException("Cannot preserve existing model ${dest.absolutePath}")
            }
            if (!temp.renameTo(dest)) {
                if (backup.exists()) backup.renameTo(dest)
                throw java.io.IOException("Model promotion failed; previous model restored.")
            }
            backup.delete()
        }
    }
}
