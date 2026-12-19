package com.mudoo.player

import android.content.Context
import com.google.mediapipe.tasks.genai.llminference.LlmInference
import com.google.mediapipe.tasks.genai.llminference.LlmInference.LlmInferenceOptions
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.Semaphore
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.sync.withPermit
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout
import org.json.JSONObject

data class GemmaAction(
    val action: String,
    val params: Map<String, String>,
)

data class GemmaResponse(
    val text: String,
    val action: GemmaAction?,
    val latencyMs: Long,
)

class GemmaInferenceService(private val context: Context) {

    private val llmMutex = Mutex()
    private val inferenceSemaphore = Semaphore(1)
    @Volatile private var llm: LlmInference? = null
    private var loadedModelPath: String? = null

    // ── Lifecycle ────────────────────────────────────────────

    @Throws(Exception::class)
    suspend fun loadModel(modelPath: String, maxTokens: Int = 1024): Unit = llmMutex.withLock {
        if (loadedModelPath == modelPath && llm != null) return@withLock
        withContext(Dispatchers.IO) {
            llm?.close()
            llm = null
            loadedModelPath = null
        }
        val options = LlmInferenceOptions.builder()
            .setModelPath(modelPath)
            .setMaxTokens(maxTokens) // verified: tasks-genai 0.10.27
            // MediaPipe 0.10.27 defaults temperature to 0.8f; keep that
            // default because this artifact's builder does not expose a setter.
            .build()
        withContext(Dispatchers.IO) {
            llm = LlmInference.createFromOptions(context, options)
            loadedModelPath = modelPath
        }
    }

    suspend fun unloadModel(): Unit = llmMutex.withLock {
        withContext(Dispatchers.IO) { llm?.close() }
        llm = null
        loadedModelPath = null
    }

    fun forceUnload() {
        val handle = llm
        llm = null
        loadedModelPath = null
        if (handle != null) {
            CoroutineScope(Dispatchers.IO).launch {
                inferenceSemaphore.withPermit {
                    try { handle.close() } catch (_: Exception) { }
                }
            }
        }
    }

    val isLoaded: Boolean get() = llm != null

    // ── Inference ────────────────────────────────────────────

    @Throws(IllegalStateException::class, Exception::class)
    suspend fun infer(prompt: String): GemmaResponse {
        val engine = llmMutex.withLock { llm }
            ?: throw IllegalStateException("Model not loaded. Call loadModel() first.")
        return inferenceSemaphore.withPermit {
            withContext(Dispatchers.IO) {
                val start = System.currentTimeMillis()
                val rawText = withTimeout(30_000L) { engine.generateResponse(prompt) }
                val latency = System.currentTimeMillis() - start
                GemmaResponse(
                    text = rawText,
                    action = tryParseAction(rawText),
                    latencyMs = latency,
                )
            }
        }
    }

    // ── Function calling ─────────────────────────────────────

    // Gemma outputs JSON action blocks per GEMMA.md spec:
    // { "action": "play_music", "filter": "favorites" }
    private fun tryParseAction(text: String): GemmaAction? {
        val start = text.indexOf('{')
        val end = text.lastIndexOf('}')
        if (start < 0 || end <= start) return null
        return try {
            val json = JSONObject(text.substring(start, end + 1))
            val action = json.optString("action").takeIf { it.isNotBlank() } ?: return null
            val params = mutableMapOf<String, String>()
            val keys = json.keys()
            while (keys.hasNext()) {
                val key = keys.next()
                if (key != "action") params[key] = json.optString(key)
            }
            GemmaAction(action = action, params = params)
        } catch (_: Exception) {
            null
        }
    }

    fun responseToMap(response: GemmaResponse): Map<String, Any?> = mapOf(
        "text" to response.text,
        "action" to response.action?.let {
            mapOf("action" to it.action, "params" to it.params)
        },
        "latencyMs" to response.latencyMs,
    )
}
