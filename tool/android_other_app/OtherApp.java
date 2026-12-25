package com.stradio.otherapp;

import android.app.Activity;
import android.content.Context;
import android.media.AudioManager;
import android.os.Bundle;
import android.util.Log;

/**
 * A tiny music app for the test drive. It takes the sound away from Stradio,
 * like Spotify would. Not part of the released app.
 */
public class OtherApp extends Activity implements AudioManager.OnAudioFocusChangeListener {
    @Override
    protected void onCreate(Bundle state) {
        super.onCreate(state);
        AudioManager audio = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
        int answer = audio.requestAudioFocus(
                this, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN);
        Log.i("OtherApp", "Sound taken over: " + (answer == AudioManager.AUDIOFOCUS_REQUEST_GRANTED));
    }

    @Override
    public void onAudioFocusChange(int change) {}
}
