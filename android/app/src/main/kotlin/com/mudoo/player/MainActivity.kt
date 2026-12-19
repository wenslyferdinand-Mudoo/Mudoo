package com.mudoo.player

import com.ryanheise.audioservice.AudioServiceFragmentActivity

// AudioServiceFragmentActivity extends FlutterFragmentActivity and provides the
// shared FlutterEngine ("audio_service_engine") required by the audio_service
// plugin; a plain FlutterFragmentActivity triggers a PlatformException at
// AudioService.init() ("wrong or has not provided the correct FlutterEngine").
class MainActivity : AudioServiceFragmentActivity() {
}
