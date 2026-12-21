package com.mudoo.player

import io.flutter.embedding.engine.plugins.FlutterPlugin

/**
 * Owns the Gemma channel and native inference resources for the lifetime of the
 * FlutterEngine. audio_service may keep its shared engine alive after the
 * Activity detaches, so Activity lifecycle must not dispose these resources.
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
