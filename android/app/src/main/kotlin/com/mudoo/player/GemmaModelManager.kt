package com.mudoo.player

import android.content.Context
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.currentCoroutineContext
import kotlinx.coroutines.ensureActive
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.SharedFlow
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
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
        expectedSha256 = "",
        minRamGb = 4.0,
    ),
    E4B(
        fileName = "gemma-4b-it-q4_k_m.task",
        expectedSha256 = "",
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
        get() = context.filesDir.resolve("gemma_models").also {
            it.mkdirs()
        }

    private val scope = CoroutineScope(
        Dispatchers.IO + SupervisorJob()
    )

    private val downloadLock = Any()

    @Volatile
    private var downloadJob: Job? = null

    private val isPaused = AtomicBoolean(false)

    private val _downloadProgress =
        MutableSharedFlow<DownloadProgress>(replay = 0)

    val downloadProgress: SharedFlow<DownloadProgress> =
        _downloadProgress

    // ── Model state ──────────────────────────────────────────

    suspend fun isModelPresent(type: GemmaModelType): Boolean =
        withContext(Dispatchers.IO) {
            modelsDir.resolve(type.fileName).exists()
        }

    suspend fun getModelPath(type: GemmaModelType): String? =
        withContext(Dispatchers.IO) {
            val file = modelsDir.resolve(type.fileName)

            if (file.exists()) file.absolutePath else null
        }

    suspend fun getStorageInfo(): Map<String, Any> =
        withContext(Dispatchers.IO) {

            val dir = modelsDir

            val totalUsedBytes = dir.walkTopDown()
                .filter { it.isFile }
                .sumOf { it.length() }

            val models = GemmaModelType.entries.associate { type ->

                val file = dir.resolve(type.fileName)

                type.fileName to mapOf(
                    "present" to file.exists(),
                    "sizeBytes" to (
                        file.takeIf { it.exists() }?.length() ?: 0L
                    ),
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

        synchronized(downloadLock) {

            // Prevent overlapping downloads, including jobs
            // that have been cancelled but have not completed yet.
            if (downloadJob?.isCompleted == false) return

            isPaused.set(false)

            downloadJob = scope.launch {

                val dest = modelsDir.resolve(type.fileName)
                val temp = modelsDir.resolve("${type.fileName}.part")

                try {

                    performDownload(
                        type = type,
                        urlStr = downloadUrl,
                        temp = temp,
                        dest = dest,
                    )

                } catch (e: InterruptedException) {

                    // Download paused.
                    // The partial file is preserved for resuming.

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
    }

    fun pauseDownload() {

        synchronized(downloadLock) {

            isPaused.set(true)

            downloadJob?.cancel()
        }
    }

    fun resumeDownload(type: GemmaModelType, downloadUrl: String) {

        val currentJob = synchronized(downloadLock) {

            val current = downloadJob

            if (current != null && !current.isCompleted) {
                current
            } else {
                null
            }
        }

        if (currentJob != null) {

            // Wait for the cancelled download to finish before
            // starting another one on the same partial file.
            currentJob.invokeOnCompletion {
                startDownload(type, downloadUrl)
            }

        } else {

            startDownload(type, downloadUrl)
        }
    }

    fun deleteModel(type: GemmaModelType): Boolean {

        modelsDir.resolve("${type.fileName}.part").delete()

        return modelsDir.resolve(type.fileName).delete()
    }

    // ── Checksum ─────────────────────────────────────────────

    suspend fun verifyChecksum(type: GemmaModelType): Boolean =
        withContext(Dispatchers.IO) {

            val file = modelsDir.resolve(type.fileName)

            isChecksumValid(file, type)
        }

    private fun isChecksumValid(
        file: File,
        type: GemmaModelType,
    ): Boolean {

        val expected = type.expectedSha256.trim()

        // Checksum verification is skipped until a real hash is configured.
        if (expected.isBlank()) return true

        if (!file.isFile) return false

        val digest = MessageDigest.getInstance("SHA-256")

        file.inputStream().use { input ->

            val buffer = ByteArray(8192)

            while (true) {

                val read = input.read(buffer)

                if (read == -1) break

                digest.update(buffer, 0, read)
            }
        }

        val actual = digest.digest().joinToString("") {
            "%02x".format(it)
        }

        return actual.equals(expected, ignoreCase = true)
    }

    // ── Internal download ────────────────────────────────────

    private suspend fun performDownload(
        type: GemmaModelType,
        urlStr: String,
        temp: File,
        dest: File,
    ) {

        val resumeFrom = if (temp.exists()) {
            temp.length()
        } else {
            0L
        }

        val connection =
            URL(urlStr).openConnection() as HttpURLConnection

        try {

            connection.connectTimeout = 15_000
            connection.readTimeout = 30_000

            if (resumeFrom > 0) {
                connection.setRequestProperty(
                    "Range",
                    "bytes=$resumeFrom-",
                )
            }

            connection.connect()

            val responseCode = connection.responseCode

            if (responseCode == 416) {

                if (temp.exists() && !temp.delete()) {
                    throw IOException(
                        "Unable to delete invalid partial download."
                    )
                }

                throw IOException(
                    "HTTP 416: resume range invalid. " +
                        "Partial file cleared. Retry to start fresh."
                )
            }

            var appendToFile = false
            var downloaded = 0L
            var totalBytes = 0L

            when {

                // Server correctly accepts the resume request.
                resumeFrom > 0 && responseCode == 206 -> {

                    val contentRange =
                        connection.getHeaderField("Content-Range")

                    val match = Regex(
                        "^bytes\\s+(\\d+)-(\\d+)/(\\d+|\\*)$",
                        RegexOption.IGNORE_CASE,
                    ).matchEntire(contentRange.orEmpty())
                        ?: throw IOException(
                            "Invalid or missing Content-Range header."
                        )

                    val rangeStart =
                        match.groupValues[1].toLong()

                    val rangeEnd =
                        match.groupValues[2].toLong()

                    val rangeTotal =
                        match.groupValues[3].toLongOrNull() ?: 0L

                    if (rangeStart != resumeFrom ||
                        rangeEnd < rangeStart
                    ) {
                        throw IOException(
                            "Server returned an invalid resume range."
                        )
                    }

                    if (rangeTotal > 0 &&
                        (rangeEnd >= rangeTotal ||
                            rangeEnd != rangeTotal - 1)
                    ) {
                        throw IOException(
                            "Server returned an incomplete byte range."
                        )
                    }

                    appendToFile = true
                    downloaded = resumeFrom
                    totalBytes = rangeTotal
                }

                // Server ignored Range and returned the complete file.
                // Restart from zero instead of appending corrupted data.
                resumeFrom > 0 && responseCode == 200 -> {

                    appendToFile = false
                    downloaded = 0L

                    totalBytes = connection.contentLengthLong
                        .takeIf { it > 0 }
                        ?: 0L
                }

                // Normal initial download.
                resumeFrom == 0L && responseCode == 200 -> {

                    appendToFile = false
                    downloaded = 0L

                    totalBytes = connection.contentLengthLong
                        .takeIf { it > 0 }
                        ?: 0L
                }

                else -> {

                    throw IOException(
                        "Unexpected HTTP response: $responseCode"
                    )
                }
            }

            connection.inputStream.use { input ->

                FileOutputStream(
                    temp,
                    appendToFile,
                ).use { output ->

                    val buffer = ByteArray(256 * 1024)

                    while (true) {

                        val read = input.read(buffer)

                        if (read == -1) break

                        if (isPaused.get()) {
                            throw InterruptedException(
                                "Download paused by user"
                            )
                        }

                        currentCoroutineContext().ensureActive()

                        output.write(buffer, 0, read)

                        downloaded += read

                        val percent = if (totalBytes > 0) {

                            (
                                downloaded.toDouble() /
                                    totalBytes.toDouble() * 100
                                ).toInt().coerceIn(0, 99)

                        } else {
                            0
                        }

                        _downloadProgress.emit(
                            DownloadProgress(
                                modelType = type,
                                bytesDownloaded = downloaded,
                                totalBytes = totalBytes,
                                percent = percent,
                                isComplete = false,
                                error = null,
                            )
                        )
                    }

                    output.fd.sync()
                }
            }

            currentCoroutineContext().ensureActive()

            if (totalBytes > 0 && downloaded != totalBytes) {

                throw IOException(
                    "Incomplete download: expected $totalBytes bytes, " +
                        "received $downloaded bytes."
                )
            }

            // Validate the downloaded file before replacing the model.
            if (!isChecksumValid(temp, type)) {

                throw IOException(
                    "SHA-256 checksum verification failed."
                )
            }

            // Promote the downloaded file while preserving an existing model.
            promoteDownloadedFile(temp, dest)

            val finalSize = dest.length()

            _downloadProgress.emit(
                DownloadProgress(
                    modelType = type,
                    bytesDownloaded = finalSize,
                    totalBytes = finalSize,
                    percent = 100,
                    isComplete = true,
                    error = null,
                )
            )

        } finally {

            connection.disconnect()
        }
    }

    // ── Safe file promotion ──────────────────────────────────

    private fun promoteDownloadedFile(
        temp: File,
        dest: File,
    ) {

        if (!temp.isFile) {
            throw IOException(
                "Downloaded temporary file does not exist."
            )
        }

        val backup = File(
            dest.parentFile,
            "${dest.name}.bak",
        )

        // Remove an obsolete backup before proceeding.
        if (backup.exists() && !backup.delete()) {
            throw IOException(
                "Unable to remove previous model backup."
            )
        }

        var existingModelBackedUp = false

        if (dest.exists()) {

            if (!dest.renameTo(backup)) {
                throw IOException(
                    "Unable to preserve the existing model."
                )
            }

            existingModelBackedUp = true
        }

        if (!temp.renameTo(dest)) {

            if (existingModelBackedUp && !backup.renameTo(dest)) {

                throw IOException(
                    "Model replacement failed. " +
                        "The previous model remains in: ${backup.absolutePath}"
                )
            }

            throw IOException(
                "Unable to move downloaded model into final destination."
            )
        }

        // The new model is now installed.
        if (existingModelBackedUp) {
            backup.delete()
        }
    }

    // ── Cleanup ──────────────────────────────────────────────

    fun dispose() {

        synchronized(downloadLock) {

            isPaused.set(true)

            downloadJob?.cancel()

            scope.cancel()
        }
    }
}