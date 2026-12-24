package com.stradio.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var audioFocus: StradioAudioFocus? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        audioFocus =
            StradioAudioFocus(
                applicationContext,
                flutterEngine.dartExecutor.binaryMessenger,
            )
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        audioFocus?.dispose()
        audioFocus = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
