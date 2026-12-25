/// Test drive on an iPhone simulator, started by `.github/workflows/ios.yml`.
///
/// A simulator has no motion sensor, so this runs the real app with made-up
/// footsteps: start, some time in the background, finish. Every step is written
/// to `smoke.log`, which the workflow reads. Not part of the released app.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:flutter_test/flutter_test.dart'
    show Finder, LiveWidgetController, find;
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:stradio_app/l10n/stradio_strings.dart';
import 'package:stradio_app/main.dart';
import 'package:stradio_app/services/audio_focus_service.dart';
import 'package:stradio_app/services/foreground_notification_service.dart';
import 'package:stradio_app/services/preferences_service.dart';
import 'package:stradio_app/services/recording_repository.dart';
import 'package:stradio_app/services/recording_service.dart';

late final File _log;

void _write(String line) => _log.writeAsStringSync(
  '${DateTime.now().toIso8601String()} $line\n',
  mode: FileMode.append,
  flush: true,
);

/// 160 steps per minute at 50 readings per second.
Stream<AccelerometerEvent> _footsteps(Duration _) => Stream.periodic(
  const Duration(milliseconds: 20),
  (_) {
    final now = DateTime.now();
    final phase = now.millisecondsSinceEpoch / 1000 * (160 / 60) * 2 * math.pi;
    final push = math.max(0.0, math.sin(phase));
    return AccelerometerEvent(0.3, 0.2, 9.81 + 9 * push * push, now);
  },
);

/// The app's own lock screen controls, plus a note of the step count.
class _WatchedControls extends IosWorkoutControls {
  int _lastSecond = -1;

  @override
  Future<void> updateWorkoutService({
    required int steps,
    required int targetSteps,
    required double activeDurationSeconds,
    required int targetBpm,
    required String algorithmName,
    required bool isRunning,
    String? soundPackTitle,
    bool isMusicOn = true,
  }) {
    if (activeDurationSeconds.floor() != _lastSecond) {
      _lastSecond = activeDurationSeconds.floor();
      final state = WidgetsBinding.instance.lifecycleState?.name;
      _write(
        'RUN $_lastSecond s, $steps steps, $state, '
        'voices ${SoLoud.instance.isInitialized ? SoLoud.instance.getActiveVoiceCount() : -1}, '
        'music ${isMusicOn ? 'on' : 'off'}',
      );
    }
    return super.updateWorkoutService(
      steps: steps,
      targetSteps: targetSteps,
      activeDurationSeconds: activeDurationSeconds,
      targetBpm: targetBpm,
      algorithmName: algorithmName,
      isRunning: isRunning,
      soundPackTitle: soundPackTitle,
      isMusicOn: isMusicOn,
    );
  }
}

Future<void> _wait(int seconds) => Future.delayed(Duration(seconds: seconds));

/// Leaves time for the workflow to take a picture.
Future<void> _show(String name) async {
  _write('SHOW $name');
  await _wait(6);
}

final _app = LiveWidgetController(WidgetsBinding.instance);

Finder _key(String key) => find.byKey(Key(key));

Future<void> _tap(String key) async {
  await _app.ensureVisible(_key(key));
  await _wait(1);
  await _app.tap(_key(key));
  await _wait(3);
}

Future<void> _startRun() async {
  await _wait(6);
  await _show('home');
  await _app.timedDrag(
    _key('swipe_to_start_pill'),
    const Offset(340, 0),
    const Duration(milliseconds: 500),
  );
}

Future<void> _saveReport(String Function(StradioStrings) expected) async {
  await _tap('export_ig_story_button');
  await _show('share');
  await _tap('share_rhythm_open_studio_button');
  await _tap('share_save_gallery_button');
  final texts = AppLanguage.values.map((l) => expected(StradioStrings.of(l)));
  bool isShown(String text) => find.text(text).evaluate().isNotEmpty;
  // A busy simulator needs a while to draw and encode the picture.
  final watch = Stopwatch()..start();
  while (!texts.any(isShown) && watch.elapsed.inSeconds < 60) {
    await _wait(1);
  }
  if (!texts.any(isShown)) {
    final screen = find.byType(Text).evaluate().map((e) => e.widget as Text);
    _write('SCREEN ${screen.map((t) => t.data).join(' | ')}');
    throw StateError('Not on the screen: ${texts.first}');
  }
  _write(
    'CHECK ${texts.firstWhere(isShown)} '
    '(${3 + watch.elapsed.inSeconds} s after the tap)',
  );
  await _show('save');
}

/// First start: a whole run, with other apps in between.
Future<void> _wholeRun() async {
  // The native side must answer both channels.
  final focus = PlatformAudioFocus();
  _write('CHECK audio session: ${(await focus.request()).name}');
  await focus.share();
  await focus.abandon();

  await _startRun();
  await _wait(12);
  _write('CHECK sound engine: ${SoLoud.instance.isInitialized}');
  await _show('run');

  _write('SHOW background');
  final back = Completer<void>();
  final listener = AppLifecycleListener(
    onHide: () => _write('LIFECYCLE hidden'),
    onShow: () {
      _write('LIFECYCLE shown');
      if (!back.isCompleted) back.complete();
    },
  );
  await back.future.timeout(const Duration(minutes: 5));
  listener.dispose();
  await _wait(1);
  if (_key('slept_note').evaluate().isEmpty) {
    throw StateError('The runner was not told about the sleep.');
  }
  await _show('slept');
  await _wait(3);

  final hold = await _app.startGesture(
    _app.getCenter(_key('hold_to_end_run_button')),
  );
  await _wait(3);
  await hold.up();
  await _wait(4);
  await _show('summary');
  await _saveReport((s) => s.savedToPhotosMessage);
}

/// Second start: a run that is cut off, with a dark phone and large text.
Future<void> _cutOffRun() async {
  await _startRun();
  await _wait(25);
  await _show('killme');
  await _wait(60);
}

/// Third start, after an update: the run that was cut off can be saved.
Future<void> _recoverRun() async {
  final saved = await FileRecordingStore().list();
  _write('CHECK runs kept after the update: ${saved.length}');
  if (saved.length != 1) throw StateError('Saved runs are missing.');
  await _wait(6);
  await _show('recovery');
  await _tap('recovery_review_button');
  await _show('recovered');
  await _saveReport((s) => s.photosAccessDeniedMessage);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final folder = await getApplicationDocumentsDirectory();
  _log = File('${folder.path}/smoke.log');
  final onError = FlutterError.onError;
  FlutterError.onError = (details) {
    _write('ERROR ${details.exceptionAsString()}');
    onError?.call(details);
  };
  final starts = _log.existsSync()
      ? RegExp(' START ').allMatches(_log.readAsStringSync()).length
      : 0;
  _write('START ${Platform.operatingSystemVersion}');

  await StradioPreferencesService.init();
  runApp(
    StradioApp(
      recordingService: RecordingService(
        source: _footsteps,
        userSource: (_) => const Stream.empty(),
      ),
      foregroundNotificationService: _WatchedControls(),
      showFirstLaunchModal: false,
    ),
  );
  try {
    await [_wholeRun, _cutOffRun, _recoverRun][starts]();
    _write('DONE ${starts + 1}');
  } on Object catch (error) {
    _write('ERROR $error');
  }
}
