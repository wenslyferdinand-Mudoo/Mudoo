package com.mudoo.player

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterFragmentActivity() {
    // FlutterFragmentActivity required by audio_service package.
    private var gemmaChannel: GemmaChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        gemmaChannel?.dispose()
        gemmaChannel = GemmaChannel(applicationContext).also { channel ->
            channel.register(flutterEngine)
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        gemmaChannel?.dispose()
        gemmaChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
