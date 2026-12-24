import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the phone told us about the speaker or earphones.
enum AudioFocusEvent {
  /// Another app took over for a moment, such as a phone call or an assistant.
  lostBriefly,

  /// Another app took over for good, such as a different music player.
  lost,

  /// The brief interruption is over.
  gained,

  /// iPhone only: another app keeps the sound, but this app stays awake next to
  /// it. The sound output has to be started again, without music.
  outputKept,

  /// Earphones were unplugged or Bluetooth disconnected.
  earphonesRemoved,
}

/// Answer to a request to play sound.
enum AudioFocusResult {
  granted,

  /// A call is active. [AudioFocusEvent.gained] follows when it ends.
  delayed,
  denied,
}

/// Lets the audio engine share the phone's sound output with other apps.
abstract class AudioFocusBackend {
  void setListener(void Function(AudioFocusEvent event)? listener);

  /// Asks to play. With [brief], another app's music resumes afterwards.
  Future<AudioFocusResult> request({bool brief = false});

  /// Prepares to play along with the music of another app.
  Future<void> share();

  Future<void> abandon();
}

/// Talks to `StradioAudioFocus.kt` and `StradioAudioSession.swift`.
class PlatformAudioFocus implements AudioFocusBackend {
  PlatformAudioFocus();

  static const _channel = MethodChannel('stradio/audio_focus');

  static bool get _isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  bool get _supported =>
      _isIOS || (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  @override
  void setListener(void Function(AudioFocusEvent event)? listener) {
    if (!_supported) return;
    try {
      _channel.setMethodCallHandler(
        listener == null
            ? null
            : (call) async {
                final event = AudioFocusEvent.values.asNameMap()[call.method];
                if (event != null) listener(event);
              },
      );
    } on Object catch (error) {
      debugPrint('Audio focus listener unavailable: $error');
    }
  }

  @override
  Future<AudioFocusResult> request({bool brief = false}) async {
    if (!_supported) return AudioFocusResult.granted;
    try {
      final result = await _channel.invokeMethod<String>('request', brief);
      return AudioFocusResult.values.asNameMap()[result] ??
          AudioFocusResult.granted;
    } on Object catch (error) {
      // Sound should still play if the phone cannot answer.
      debugPrint('Audio focus request failed: $error');
      return AudioFocusResult.granted;
    }
  }

  @override
  Future<void> share() async {
    // Android mixes sounds without asking.
    if (!_isIOS) return;
    try {
      await _channel.invokeMethod<void>('share');
    } on Object catch (error) {
      debugPrint('Audio session failed: $error');
    }
  }

  @override
  Future<void> abandon() async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('abandon');
    } on Object catch (error) {
      debugPrint('Audio focus release failed: $error');
    }
  }
}

/// Always allowed to play. Used by tests.
class NoopAudioFocus implements AudioFocusBackend {
  @override
  void setListener(void Function(AudioFocusEvent event)? listener) {}

  @override
  Future<AudioFocusResult> request({bool brief = false}) async =>
      AudioFocusResult.granted;

  @override
  Future<void> share() async {}

  @override
  Future<void> abandon() async {}
}
