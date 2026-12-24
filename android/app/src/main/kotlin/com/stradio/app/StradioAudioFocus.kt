package com.stradio.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Shares the phone's sound output with other apps. Tells the Dart audio engine
 * (audio_focus_service.dart) when a call or another app takes over, and when
 * earphones are unplugged.
 */
class StradioAudioFocus(
    private val context: Context,
    messenger: BinaryMessenger,
) : BroadcastReceiver(),
    MethodChannel.MethodCallHandler,
    AudioManager.OnAudioFocusChangeListener {
    private val audioManager =
        context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val channel = MethodChannel(messenger, "stradio/audio_focus")
    private var focusRequest: AudioFocusRequest? = null

    init {
        channel.setMethodCallHandler(this)
        // Only the system can send this broadcast.
        context.registerReceiver(
            this,
            IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY),
        )
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        abandon()
        context.unregisterReceiver(this)
    }

    override fun onMethodCall(
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "request" -> result.success(request(brief = call.arguments == true))
            "abandon" -> {
                abandon()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun onAudioFocusChange(focusChange: Int) {
        when (focusChange) {
            AudioManager.AUDIOFOCUS_GAIN -> send("gained")
            AudioManager.AUDIOFOCUS_LOSS -> send("lost")
            AudioManager.AUDIOFOCUS_LOSS_TRANSIENT -> send("lostBriefly")
            // For short sounds such as notifications the music keeps playing.
        }
    }

    override fun onReceive(
        context: Context?,
        intent: Intent?,
    ) {
        if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) {
            send("earphonesRemoved")
        }
    }

    private fun send(event: String) = channel.invokeMethod(event, null)

    private fun request(brief: Boolean): String {
        abandon()
        val gain =
            if (brief) {
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT
            } else {
                AudioManager.AUDIOFOCUS_GAIN
            }
        val answer =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val attributes =
                    AudioAttributes
                        .Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                        .build()
                val request =
                    AudioFocusRequest
                        .Builder(gain)
                        .setAudioAttributes(attributes)
                        // Only a full request may wait for a call to end.
                        .setAcceptsDelayedFocusGain(!brief)
                        .setOnAudioFocusChangeListener(this)
                        .build()
                focusRequest = request
                audioManager.requestAudioFocus(request)
            } else {
                @Suppress("DEPRECATION")
                audioManager.requestAudioFocus(this, AudioManager.STREAM_MUSIC, gain)
            }
        return when (answer) {
            AudioManager.AUDIOFOCUS_REQUEST_GRANTED -> "granted"
            AudioManager.AUDIOFOCUS_REQUEST_DELAYED -> "delayed"
            else -> "denied"
        }
    }

    private fun abandon() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            focusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
            focusRequest = null
        } else {
            @Suppress("DEPRECATION")
            audioManager.abandonAudioFocus(this)
        }
    }
}
