package com.mudoo.player

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    companion object {
        private const val INTENT_CHANNEL = "com.mudoo.player/intent"
    }

    private var channel: MethodChannel? = null
    private var pendingUri: String? = null

    // ── FlutterEngine setup ───────────────────────────────────

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            INTENT_CHANNEL
        )

        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getInitialUri" -> {
                    result.success(pendingUri)
                    pendingUri = null
                }
                else -> result.notImplemented()
            }
        }

        // Process the intent that launched the activity
        handleIntent(intent)
    }

    // ── Lifecycle ─────────────────────────────────────────────

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        // App was already running — forward immediately via channel or store
        val uri = resolveAudioUri(intent)
        if (uri != null) {
            val sent = trySendUri(uri)
            if (!sent) {
                pendingUri = uri
            }
        }
    }

    // ── Helpers ───────────────────────────────────────────────

    private fun handleIntent(intent: Intent?) {
        val uri = resolveAudioUri(intent) ?: return
        pendingUri = uri
    }

    /**
     * Extract audio URI from ACTION_VIEW or ACTION_SEND intents.
     * Returns null if the intent is not an audio open request.
     */
    private fun resolveAudioUri(intent: Intent?): String? {
        if (intent == null) return null

        return when (intent.action) {
            Intent.ACTION_VIEW -> {
                intent.data?.toString()
            }
            Intent.ACTION_SEND -> {
                @Suppress("DEPRECATION")
                val uri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM)
                uri?.toString()
            }
            else -> null
        }
    }

    /**
     * Try to send the URI to Flutter via MethodChannel.
     * Returns true if the channel is ready and the call was made.
     */
    private fun trySendUri(uri: String): Boolean {
        val ch = channel ?: return false
        return try {
            ch.invokeMethod("onAudioIntent", mapOf("uri" to uri))
            true
        } catch (e: Exception) {
            false
        }
    }
}
