import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../theme/stradio_theme.dart';
import 'posthog_service.dart';

/// Sends unexpected app errors to PostHog, only while the user allows
/// analytics. Crashes inside Android or iOS itself are not covered.
class StradioErrorReporter {
  StradioErrorReporter(this._postHog, {required this.distinctId});

  static const int _maxReportsPerLaunch = 5;

  final PostHogTelemetryService _postHog;
  final String distinctId;
  final Set<String> _seen = {};

  void install() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);
      if (!details.silent) report(details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('Unexpected error: $error\n$stack');
      report(error, stack);
      return true;
    };
    if (kReleaseMode) {
      // Keep the page calm if one part of it fails to draw.
      ErrorWidget.builder = (_) =>
          const ColoredBox(color: StradioColors.warmIvory);
    }
  }

  /// Sends each different error once, up to [_maxReportsPerLaunch].
  void report(Object error, StackTrace? stack) {
    if (!_postHog.enabled || _seen.length >= _maxReportsPerLaunch) return;
    final message = _shorten('$error', 300);
    if (!_seen.add(message)) return;
    unawaited(
      _postHog.capture(
        event: 'app_error',
        distinctId: distinctId,
        properties: {
          'error_type': '${error.runtimeType}',
          'message': message,
          'stack': _shorten('${stack ?? ''}', 1500),
        },
      ),
    );
  }

  static String _shorten(String text, int length) =>
      text.length <= length ? text : text.substring(0, length);
}
