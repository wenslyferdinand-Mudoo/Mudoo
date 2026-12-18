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
        recoverInterruptedPromotion(type)
        modelsDir.resolve(type.fileName).exists()
    }

    suspend fun getModelPath(type: GemmaModelType): String? = withContext(Dispatchers.IO) {
        recoverInterruptedPromotion(type)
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

    fun deleteModel(type: GemmaModelType): Boolean =
        deleteModelFiles(modelsDir, type.fileName)

    // ── Checksum ─────────────────────────────────────────────

    suspend fun verifyChecksum(type: GemmaModelType): Boolean = withContext(Dispatchers.IO) {
        recoverInterruptedPromotion(type)
        verifyFileChecksum(modelsDir.resolve(type.fileName), type.expectedSha256)
    }

    /**
     * Restore a model left mid-promotion by a process crash: if the live file
     * is missing but its .bak remains, put the backup back in place so the
     * previous working model is never lost.
     */
    private fun recoverInterruptedPromotion(type: GemmaModelType) {
        recoverInterruptedPromotion(modelsDir, type.fileName)
    }

    // ── Internal download ────────────────────────────────────

    private suspend fun performDownload(
        type: GemmaModelType,
        urlStr: String,
        temp: File,
        dest: File,
    ) {
        // Fail closed before any byte is downloaded: without a trusted
        // fingerprint the file can never be promoted or loaded, so starting
        // the transfer would only waste bandwidth. Any existing .part is
        // preserved so a properly pinned retry can resume it.
        val expected = type.expectedSha256.trim()
        if (!isValidSha256Hex(expected)) {
            throw SecurityException(
                "No trusted SHA-256 fingerprint configured for ${type.fileName}; " +
                    "download refused because promotion is fail-closed.",
            )
        }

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

            // The fingerprint was validated before the download started; a
            // mismatch here means the transferred bytes are corrupt or hostile,
            // so the partial file is dropped rather than kept for resume.
            if (!verifyFileChecksum(temp, expected)) {
                temp.delete()
                throw java.io.IOException("SHA-256 checksum verification failed.")
            }

            promoteModelFile(temp, dest, expected)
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
         * A missing, unreadable or unreadable-while-hashing file is unverified.
         */
        fun verifyFileChecksum(file: File, expectedSha256: String): Boolean {
            val expected = expectedSha256.trim()
            if (!isValidSha256Hex(expected)) return false
            if (!file.exists() || !file.canRead()) return false
            return try {
                computeSha256Hex(file).equals(expected, ignoreCase = true)
            } catch (e: java.io.IOException) {
                false
            }
        }

        /**
         * Load gate used before handing a model path to LlmInference: the file
         * must exist, be readable and match its trusted SHA-256 fingerprint.
         */
        fun isModelFileLoadable(file: File, expectedSha256: String): Boolean =
            verifyFileChecksum(file, expectedSha256)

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
         * Transactionally promote a downloaded file to [dest] while preserving
         * the previous model.
         *
         * Order of operations (fail-closed at every step):
         * 1. Verify [temp] against [expectedSha256] before touching [dest].
         * 2. Move the current model aside to `<dest>.bak`.
         * 3. Move [temp] into place.
         * 4. Re-verify the promoted file in place; only a verified new model
         *    may retire the backup.
         *
         * On an operation failure, rollback is attempted. If the failed
         * destination cannot be removed or the backup rename fails, the backup
         * is retained and an IOException is raised; a failed restore is never
         * reported as successful. A crash between steps 2 and 3 leaves
         * `<dest>.bak` behind with no [dest]; the next model-state query
         * restores it via [recoverInterruptedPromotion].
         */
        fun promoteModelFile(temp: File, dest: File, expectedSha256: String) {
            if (!verifyFileChecksum(temp, expectedSha256)) {
                throw SecurityException(
                    "Downloaded file failed SHA-256 verification; promotion refused.",
                )
            }
            val backup = File(dest.parentFile, "${dest.name}.bak")

            // A backup may be the only remaining copy after a process crash.
            // Never delete it blindly: recover it if the live file is absent,
            // or retire it only when the live file is already verified against
            // this exact trusted fingerprint. Otherwise stop and preserve both.
            if (backup.exists()) {
                if (!dest.exists()) {
                    if (!backup.renameTo(dest)) {
                        throw java.io.IOException(
                            "Cannot recover existing backup ${backup.absolutePath}",
                        )
                    }
                } else if (verifyFileChecksum(dest, expectedSha256)) {
                    if (!backup.delete()) {
                        throw java.io.IOException(
                            "Cannot clear stale backup ${backup.absolutePath}",
                        )
                    }
                } else {
                    throw java.io.IOException(
                        "Existing backup preserved because the live model is not verified; " +
                            "refusing to overwrite the only recoverable copy.",
                    )
                }
            }

            if (dest.exists() && !dest.renameTo(backup)) {
                throw java.io.IOException("Cannot preserve existing model ${dest.absolutePath}")
            }
            if (!temp.renameTo(dest)) {
                restoreBackupOrThrow(backup, dest, "Model promotion failed")
                throw java.io.IOException("Model promotion failed; previous model restored.")
            }
            if (!verifyFileChecksum(dest, expectedSha256)) {
                if (!dest.delete()) {
                    throw java.io.IOException(
                        "Promoted file failed in-place SHA-256 verification; " +
                            "backup preserved at ${backup.absolutePath} because the invalid file could not be removed.",
                    )
                }
                restoreBackupOrThrow(backup, dest, "Promoted file failed in-place verification")
                throw SecurityException(
                    "Promoted file failed in-place SHA-256 verification; previous model restored.",
                )
            }
            if (backup.exists() && !backup.delete()) {
                Log.w(TAG, "Could not clear backup ${backup.absolutePath}")
            }
        }

        /**
         * Delete the live model first. A failed live-file deletion must never
         * destroy the only recoverable backup or partial download.
         */
        fun deleteModelFiles(dir: File, fileName: String): Boolean {
            val live = File(dir, fileName)
            if (live.exists() && !live.delete()) return false

            val partial = File(dir, "$fileName.part")
            val backup = File(dir, "$fileName.bak")
            val partialDeleted = !partial.exists() || partial.delete()
            val backupDeleted = !backup.exists() || backup.delete()
            return partialDeleted && backupDeleted
        }

        /**
         * Restore the backup after a failed promotion. Never report success
         * unless both removal of the failed destination and backup rename work.
         */
        private fun restoreBackupOrThrow(backup: File, dest: File, operation: String) {
            if (!backup.exists()) return
            if (dest.exists() && !dest.delete()) {
                throw java.io.IOException(
                    "$operation; destination could not be removed. " +
                        "Backup preserved at ${backup.absolutePath}.",
                )
            }
            if (!backup.renameTo(dest)) {
                throw java.io.IOException(
                    "$operation; backup restoration failed. " +
                        "Backup preserved at ${backup.absolutePath}.",
                )
            }
        }

        /**
         * Undo a promotion interrupted between "backup created" and "new file
         * installed": when [dir] holds `<fileName>.bak` but no `fileName`,
         * rename the backup back so the previous model keeps working.
         */
        fun recoverInterruptedPromotion(dir: File, fileName: String) {
            val dest = File(dir, fileName)
            val backup = File(dir, "$fileName.bak")
            if (!dest.exists() && backup.exists()) {
                if (backup.renameTo(dest)) {
                    Log.i(TAG, "Recovered interrupted promotion for $fileName")
                } else {
                    Log.w(TAG, "Interrupted promotion detected but restore failed for $fileName")
                }
            }
        }
    }
}
