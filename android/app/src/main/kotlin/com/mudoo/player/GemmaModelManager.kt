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
import java.nio.file.AtomicMoveNotSupportedException
import java.nio.file.Files
import java.nio.file.StandardCopyOption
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
        GemmaDownloadProtocol.validateHttpsUrl(URL(downloadUrl))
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
                // Paused — .part file preserved for resume.
            } catch (e: Exception) {
                if (e is CancellationException) throw e
                _downloadProgress.emit(
                    DownloadProgress(
                        modelType = type,
                        bytesDownloaded = temp.length(),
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
        GemmaDownloadProtocol.isValidSha256(type.expectedSha256)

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
        val initialUrl = GemmaDownloadProtocol.validateHttpsUrl(URL(urlStr))
        var resumeFrom = if (temp.exists()) temp.length() else 0L
        var connection = openHttpsConnection(initialUrl, resumeFrom)

        try {
            var responseCode = connection.responseCode

            if (responseCode == 416) {
                temp.delete()
                throw java.io.IOException(
                    "HTTP 416: resume range invalid. Partial file cleared. Retry to start fresh."
                )
            }

            // Some servers ignore Range and return the complete object (200).
            // Never append that response to an existing partial file.
            if (resumeFrom > 0L && responseCode == HttpURLConnection.HTTP_OK) {
                connection.disconnect()
                if (temp.exists() && !temp.delete()) {
                    throw java.io.IOException("Unable to clear the stale partial Gemma model.")
                }
                resumeFrom = 0L
                connection = openHttpsConnection(initialUrl, 0L)
                responseCode = connection.responseCode
            }

            if (resumeFrom > 0L) {
                if (responseCode != HttpURLConnection.HTTP_PARTIAL) {
                    throw java.io.IOException(
                        "Server did not honor the requested byte range (HTTP $responseCode)."
                    )
                }
                val actualStart = parseContentRangeStart(connection.getHeaderField("Content-Range"))
                if (actualStart != resumeFrom) {
                    throw java.io.IOException("Server returned an unexpected Content-Range offset.")
                }
            } else {
                if (responseCode != HttpURLConnection.HTTP_OK &&
                    responseCode != HttpURLConnection.HTTP_PARTIAL
                ) {
                    throw java.io.IOException("Gemma download failed with HTTP $responseCode.")
                }
                if (responseCode == HttpURLConnection.HTTP_PARTIAL &&
                    parseContentRangeStart(connection.getHeaderField("Content-Range")) != 0L
                ) {
                    throw java.io.IOException("Server returned a partial response that does not start at byte zero.")
                }
            }

            val contentLength = connection.contentLengthLong
            val totalBytes = parseContentRangeTotal(connection.getHeaderField("Content-Range"))
                ?: if (contentLength >= 0L) resumeFrom + contentLength else -1L

            connection.inputStream.use { input ->
                FileOutputStream(temp, resumeFrom > 0L).use { output ->
                    val buffer = ByteArray(256 * 1024)
                    var downloaded = resumeFrom
                    while (true) {
                        val read = input.read(buffer)
                        if (read == -1) break
                        if (isPaused.get()) throw InterruptedException("Download paused by user")

                        output.write(buffer, 0, read)
                        downloaded += read
                        _downloadProgress.emit(
                            DownloadProgress(
                                modelType = type,
                                bytesDownloaded = downloaded,
                                totalBytes = totalBytes,
                                percent = if (totalBytes > 0L) {
                                    ((downloaded * 100L) / totalBytes).toInt().coerceIn(0, 100)
                                } else {
                                    0
                                },
                                isComplete = false,
                                error = null,
                            )
                        )
                    }
                }
            }

            val actualBytes = temp.length()
            if (totalBytes > 0L && actualBytes != totalBytes) {
                throw java.io.IOException(
                    "Gemma download size mismatch: expected $totalBytes bytes, received $actualBytes."
                )
            }

            if (!verifyChecksumFile(type, temp)) {
                temp.delete()
                throw SecurityException(
                    "Gemma model SHA-256 verification failed. The model was not installed."
                )
            }

            try {
                Files.move(
                    temp.toPath(),
                    dest.toPath(),
                    StandardCopyOption.ATOMIC_MOVE,
                    StandardCopyOption.REPLACE_EXISTING,
                )
            } catch (_: AtomicMoveNotSupportedException) {
                Files.move(temp.toPath(), dest.toPath(), StandardCopyOption.REPLACE_EXISTING)
            }

            val completedBytes = dest.length()
            _downloadProgress.emit(
                DownloadProgress(
                    modelType = type,
                    bytesDownloaded = completedBytes,
                    totalBytes = completedBytes,
                    percent = 100,
                    isComplete = true,
                    error = null,
                )
            )
        } finally {
            connection.disconnect()
        }
    }

    private fun openHttpsConnection(url: URL, resumeFrom: Long): HttpURLConnection {
        var currentUrl = GemmaDownloadProtocol.validateHttpsUrl(url)
        var redirectCount = 0

        while (true) {
            val connection = (currentUrl.openConnection() as HttpURLConnection).apply {
                instanceFollowRedirects = false
                connectTimeout = 15_000
                readTimeout = 30_000
                useCaches = false
                requestMethod = "GET"
                setRequestProperty("Accept-Encoding", "identity")
                if (resumeFrom > 0L) {
                    setRequestProperty("Range", "bytes=$resumeFrom-")
                }
            }

            val responseCode = connection.responseCode
            if (!GemmaDownloadProtocol.isRedirectCode(responseCode)) return connection

            val location = connection.getHeaderField("Location")
            connection.disconnect()
            if (location.isNullOrBlank()) {
                throw java.io.IOException("HTTPS redirect did not include a Location header.")
            }
            if (++redirectCount > GemmaDownloadProtocol.MAX_REDIRECTS) {
                throw java.io.IOException("Gemma download exceeded the maximum redirect count.")
            }

            // Resolve relative redirects, then re-validate the scheme on every hop.
            currentUrl = GemmaDownloadProtocol.resolveRedirect(currentUrl, location)
        }
    }

    private fun parseContentRangeStart(value: String?): Long? =
        GemmaDownloadProtocol.parseContentRangeStart(value)

    private fun parseContentRangeTotal(value: String?): Long? =
        GemmaDownloadProtocol.parseContentRangeTotal(value)


    fun dispose() {
        scope.cancel()
    }
}


/** Pure validation rules shared by the downloader and JVM unit tests. */
internal object GemmaDownloadProtocol {
    const val MAX_REDIRECTS = 5
    private val redirectCodes = setOf(301, 302, 303, 307, 308)

    fun isValidSha256(value: String): Boolean =
        value.matches(Regex("(?i)^[a-f0-9]{64}$"))

    fun validateHttpsUrl(url: URL): URL {
        require(
            url.protocol.equals("https", ignoreCase = true) &&
                url.host.isNotBlank() &&
                url.userInfo == null
        ) {
            "Gemma model downloads require a valid HTTPS URL without embedded credentials."
        }
        return url
    }

    fun resolveRedirect(currentUrl: URL, location: String): URL {
        require(location.isNotBlank()) { "HTTPS redirect did not include a Location header." }
        return validateHttpsUrl(URL(currentUrl, location))
    }

    fun isRedirectCode(code: Int): Boolean = code in redirectCodes

    fun parseContentRangeStart(value: String?): Long? {
        val match = value?.let {
            Regex("^bytes\\s+(\\d+)-(\\d+)/(\\d+|\\*)$", RegexOption.IGNORE_CASE)
                .matchEntire(it.trim())
        } ?: return null

        val start = match.groupValues[1].toLongOrNull() ?: return null
        val end = match.groupValues[2].toLongOrNull() ?: return null
        val total = match.groupValues[3].toLongOrNull()
        if (end < start || (total != null && (start >= total || end >= total))) return null
        return start
    }

    fun parseContentRangeTotal(value: String?): Long? {
        val total = value?.substringAfterLast('/', missingDelimiterValue = "") ?: return null
        if (total.isBlank() || total == "*") return null
        return total.toLongOrNull()
    }
}
