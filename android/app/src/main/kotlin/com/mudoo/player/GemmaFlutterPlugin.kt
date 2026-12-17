package com.mudoo.player

import io.flutter.embedding.engine.plugins.FlutterPlugin

/**
 * Registers Gemma channels for the lifetime of the shared FlutterEngine.
 *
 * audio_service keeps its FlutterEngine alive after MainActivity detaches.
 * Keeping Gemma resources in a FlutterPlugin prevents Activity teardown from
 * disposing channels or the local inference runtime while the engine survives.
 */
class GemmaFlutterPlugin : FlutterPlugin {
    private var gemmaChannel: GemmaChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        check(gemmaChannel == null) { "GemmaFlutterPlugin is already attached." }
        gemmaChannel = GemmaChannel(binding.applicationContext).also { channel ->
            channel.register(binding.binaryMessenger)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        gemmaChannel?.dispose()
        gemmaChannel = null
    }
}
