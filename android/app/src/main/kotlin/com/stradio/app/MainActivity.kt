package com.stradio.app

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import com.pravera.flutter_foreground_task.service.ForegroundService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var audioFocus: StradioAudioFocus? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        audioFocus = StradioAudioFocus(applicationContext, messenger)
        MethodChannel(messenger, "stradio/phone_settings").setMethodCallHandler { call, result ->
            when (call.method) {
                "limitsBackgroundUse" -> result.success(limitsBackgroundUse())
                "open" -> {
                    val page = Uri.fromParts("package", packageName, null)
                    startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, page))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        audioFocus?.dispose()
        audioFocus = null
        // The run lives in this screen. An update of its notification can bring the
        // service back just after Android stopped it for a swiped away app.
        stopService(Intent(this, ForegroundService::class.java))
        super.cleanUpFlutterEngine(flutterEngine)
    }

    private fun limitsBackgroundUse(): Boolean {
        val power = getSystemService(Context.POWER_SERVICE) as PowerManager
        val activities = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val isRestricted =
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && activities.isBackgroundRestricted
        return isRestricted || !power.isIgnoringBatteryOptimizations(packageName)
    }
}
