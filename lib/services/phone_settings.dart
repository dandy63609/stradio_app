import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Android's battery saving, which can stop a run while the screen is off.
/// Talks to `MainActivity.kt`. iPhones have no such setting.
abstract final class PhoneSettings {
  static const _channel = MethodChannel('stradio/phone_settings');

  static bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Whether the phone may stop Stradio in the background to save battery.
  static Future<bool> limitsBackgroundUse() async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('limitsBackgroundUse') ?? false;
    } on Object {
      return false;
    }
  }

  /// Opens the phone's own settings page for Stradio.
  static Future<void> open() async {
    try {
      await _channel.invokeMethod<void>('open');
    } on Object catch (error) {
      debugPrint('Phone settings did not open: $error');
    }
  }
}
