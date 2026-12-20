package com.mudoo.player

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.flow.launchIn
import kotlinx.coroutines.flow.onEach
import kotlinx.coroutines.launch
import kotlinx.coroutines.TimeoutCancellationException
import kotlinx.coroutines.withContext

/**
 * GemmaChannel wires all Gemma AI MethodChannel + EventChannel calls.
 * Architecture: Flutter UI → MethodChannel → GemmaChannel → Services → Response
 * Per RULES.md: Flutter ↔ Android via MethodChannel only.
 */
class GemmaChannel(private val context: Context) {

    companion object {
        const val METHOD_CHANNEL = "com.mudoo.player/gemma"
        const val DOWNLOAD_EVENT_CHANNEL = "com.mudoo.player/gemma_download"
    }

    private val scope = CoroutineScope(Dispatchers.Main + SupervisorJob())
    private val modelManager = GemmaModelManager(context)
    private val inferenceService = GemmaInferenceService(context)
    private var downloadEventSink: EventChannel.EventSink? = null
    private var downloadCollectJob: Job? = null

    fun register(flutterEngine: FlutterEngine) {
        registerMethodChannel(flutterEngine)
        registerDownloadEventChannel(flutterEngine)
    }

    // ── Method Channel ───────────────────────────────────────

    private fun registerMethodChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            METHOD_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {

                // ── Compatibility ──────────────────────────
                "checkCompatibility" -> {
                    scope.launch {
                        try {
                            val report = GemmaCompatibilityChecker.check(context)
                            result.success(GemmaCompatibilityChecker.toMap(report))
                        } catch (e: Exception) {
                            result.error("COMPATIBILITY_ERROR", e.message, null)
                        }
                    }
                }

                // ── Model state ───────────────────────────
                "isModelPresent" -> {
                    val type = modelTypeFromArg(call.argument("model")) ?: run {
                        result.error("INVALID_MODEL", "Unknown model name", null); return@setMethodCallHandler
                    }
                    scope.launch {
                        result.success(modelManager.isModelPresent(type))
                    }
                }

                "getModelPath" -> {
                    val type = modelTypeFromArg(call.argument("model")) ?: run {
                        result.error("INVALID_MODEL", "Unknown model name", null); return@setMethodCallHandler
                    }
                    scope.launch {
                        result.success(modelManager.getModelPath(type))
                    }
                }

                "getStorageInfo" -> scope.launch {
                    result.success(modelManager.getStorageInfo())
                }

                // ── Download management ───────────────────
                "startDownload" -> {
                    val type = modelTypeFromArg(call.argument("model")) ?: run {
                        result.error("INVALID_MODEL", "Unknown model name", null); return@setMethodCallHandler
                    }
                    val url = call.argument<String>("url").orEmpty()
                    if (url.isBlank()) {
                        result.error("INVALID_URL", "Download URL is required", null); return@setMethodCallHandler
                    }
                    scope.launch {
                        try {
                            val report = GemmaCompatibilityChecker.check(context)
                            if (report.freeStorageGb < 2.0) {
                                result.error(
                                    "INSUFFICIENT_STORAGE",
                                    "Need 2 GB free. Available: ${"%.1f".format(report.freeStorageGb)} GB",
                                    null,
                                )
                                return@launch
                            }
                            modelManager.startDownload(type, url)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("DOWNLOAD_START_ERROR", e.message, null)
                        }
                    }
                }

                "pauseDownload" -> {
                    modelManager.pauseDownload()
                    result.success(true)
                }

                "resumeDownload" -> {
                    val type = modelTypeFromArg(call.argument("model")) ?: run {
                        result.error("INVALID_MODEL", "Unknown model name", null); return@setMethodCallHandler
                    }
                    val url = call.argument<String>("url").orEmpty()
                    if (url.isBlank()) {
                        result.error("INVALID_URL", "Download URL is required", null); return@setMethodCallHandler
                    }
                    modelManager.resumeDownload(type, url)
                    result.success(true)
                }

                "deleteModel" -> {
                    val type = modelTypeFromArg(call.argument("model")) ?: run {
                        result.error("INVALID_MODEL", "Unknown model name", null); return@setMethodCallHandler
                    }
                    scope.launch {
                        try {
                            inferenceService.unloadModel()
                            val deleted = withContext(Dispatchers.IO) { modelManager.deleteModel(type) }
                            result.success(deleted)
                        } catch (e: Exception) {
                            result.error("DELETE_ERROR", e.message, null)
                        }
                    }
                }

                "verifyChecksum" -> {
                    val type = modelTypeFromArg(call.argument("model")) ?: run {
                        result.error("INVALID_MODEL", "Unknown model name", null); return@setMethodCallHandler
                    }
                    scope.launch {
                        try {
                            result.success(modelManager.verifyChecksum(type))
                        } catch (e: Exception) {
                            result.error("CHECKSUM_ERROR", e.message, null)
                        }
                    }
                }

                // ── Inference lifecycle ───────────────────
                "loadModel" -> {
                    val type = modelTypeFromArg(call.argument("model")) ?: run {
                        result.error("INVALID_MODEL", "Unknown model name", null); return@setMethodCallHandler
                    }
                    val maxTokens = call.argument<Int>("maxTokens") ?: 1024
                    scope.launch {
                        try {
                            // RULES.md: enforce device compatibility check before load
                            val report = GemmaCompatibilityChecker.check(context)
                            if (report.level == GemmaCapabilityLevel.NONE) {
                                result.error(
                                    "DEVICE_INCOMPATIBLE",
                                    "Device cannot run Gemma: ${report.warning ?: "unsupported"}",
                                    null,
                                )
                                return@launch
                            }
                            val modelPath = modelManager.getModelPath(type) ?: run {
                                result.error("MODEL_NOT_FOUND", "Model not downloaded. Call startDownload first.", null)
                                return@launch
                            }
                            // Fail-closed integrity gate: LlmInference only ever
                            // receives a file whose SHA-256 matched the trusted
                            // fingerprint. An unverified model is never loaded.
                            val verified = try {
                                modelManager.verifyChecksum(type)
                            } catch (e: Exception) {
                                result.error("INTEGRITY_CHECK_ERROR", "Model integrity check failed: ${e.message}", null)
                                return@launch
                            }
                            if (!verified) {
                                result.error(
                                    "INTEGRITY_CHECK_FAILED",
                                    "Model refused: missing or mismatched SHA-256 fingerprint.",
                                    null,
                                )
                                return@launch
                            }
                            inferenceService.loadModel(modelPath, maxTokens)
                            result.success(true)
                        } catch (e: OutOfMemoryError) {
                            result.error("OOM_ERROR", "Insufficient memory to load model. Free RAM and retry.", null)
                        } catch (e: Exception) {
                            result.error("LOAD_ERROR", e.message, null)
                        }
                    }
                }

                "unloadModel" -> {
                    scope.launch {
                        try {
                            inferenceService.unloadModel()
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("UNLOAD_ERROR", e.message, null)
                        }
                    }
                }

                "isModelLoaded" -> result.success(inferenceService.isLoaded)

                // ── Inference ─────────────────────────────
                "infer" -> {
                    val prompt = call.argument<String>("prompt").orEmpty()
                    if (prompt.isBlank()) {
                        result.error("INVALID_PROMPT", "Prompt cannot be empty", null); return@setMethodCallHandler
                    }
                    scope.launch {
                        try {
                            val response = inferenceService.infer(prompt)
                            result.success(inferenceService.responseToMap(response))
                        } catch (e: TimeoutCancellationException) {
                            result.error("TIMEOUT_ERROR", "Inference timeout (30s). Try a shorter prompt.", null)
                        } catch (e: IllegalStateException) {
                            result.error("MODEL_NOT_LOADED", e.message, null)
                        } catch (e: OutOfMemoryError) {
                            result.error("OOM_ERROR", "Insufficient memory for inference. Free RAM and retry.", null)
                        } catch (e: Exception) {
                            result.error("INFERENCE_ERROR", e.message, null)
                        }
                    }
                }

                else -> result.notImplemented()
            }
        }
    }

    // ── Download Event Channel ───────────────────────────────

    private fun registerDownloadEventChannel(flutterEngine: FlutterEngine) {
        EventChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DOWNLOAD_EVENT_CHANNEL,
        ).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                downloadEventSink = events
                downloadCollectJob = modelManager.downloadProgress
                    .onEach { progress ->
                        scope.launch(Dispatchers.Main) {
                            downloadEventSink?.success(
                                mapOf(
                                    "model" to progress.modelType.fileName,
                                    "bytesDownloaded" to progress.bytesDownloaded,
                                    "totalBytes" to progress.totalBytes,
                                    "percent" to progress.percent,
                                    "isComplete" to progress.isComplete,
                                    "error" to progress.error,
                                )
                            )
                        }
                    }
                    .launchIn(scope)
            }

            override fun onCancel(arguments: Any?) {
                downloadEventSink = null
                downloadCollectJob?.cancel()
                downloadCollectJob = null
            }
        })
    }

    // ── Helpers ──────────────────────────────────────────────

    private fun modelTypeFromArg(name: String?): GemmaModelType? = when (name?.lowercase()) {
        "e2b", "gemma_e2b", "gemma-2b-it-q4_k_m.task" -> GemmaModelType.E2B
        "e4b", "gemma_e4b", "gemma-4b-it-q4_k_m.task" -> GemmaModelType.E4B
        else -> null
    }

    fun dispose() {
        scope.cancel()
        modelManager.dispose()
        inferenceService.forceUnload()
    }
}
