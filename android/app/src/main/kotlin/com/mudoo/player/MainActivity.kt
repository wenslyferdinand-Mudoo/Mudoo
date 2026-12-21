package com.mudoo.player

import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

// AudioServiceFragmentActivity provides the shared FlutterEngine required by
// audio_service. Register app-specific channels on that same engine.
class MainActivity : AudioServiceFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        if (!flutterEngine.plugins.has(GemmaFlutterPlugin::class.java)) {
            flutterEngine.plugins.add(GemmaFlutterPlugin())
        }
    }
}
