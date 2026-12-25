/// Test drive on an emulated Android phone, started by
/// `.github/workflows/android.yml`.
///
/// Runs the real app with the phone's real motion sensor and notification.
/// `android_footsteps.py` moves the phone. Every step is written to
/// `smoke.log`, which `android_smoke.sh` reads. Not part of the released app.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart'
    show Finder, LiveWidgetController, find;
import 'package:path_provider/path_provider.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:stradio_app/l10n/stradio_strings.dart';
import 'package:stradio_app/main.dart';
import 'package:stradio_app/services/foreground_notification_service.dart';
import 'package:stradio_app/services/phone_settings.dart';
import 'package:stradio_app/services/preferences_service.dart';
import 'package:stradio_app/services/recording_repository.dart';

late final File _log;

void _write(String line) => _log.writeAsStringSync(
  '${DateTime.now().toIso8601String()} $line\n',
  mode: FileMode.append,
  flush: true,
);

// What the motion sensor reported since the last line in the log.
int _readings = 0;
double _lowest = double.infinity;
double _highest = double.negativeInfinity;
// All movements of the phone since the start of the run.
int _pushes = 0;
bool _pushing = false;
DateTime _lastPush = DateTime(0);

void _watchSensor() {
  accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen((
    event,
  ) {
    _readings++;
    if (event.z < _lowest) _lowest = event.z;
    if (event.z > _highest) _highest = event.z;
    // A busy emulator hands over some movements too late and too close to each
    // other. No runner takes two steps that fast.
    if (!_pushing &&
        event.z > 14 &&
        event.timestamp.difference(_lastPush).inMilliseconds >= 300) {
      _pushes++;
      _lastPush = event.timestamp;
    }
    _pushing = event.z > (_pushing ? 11.5 : 14);
  });
}

/// The app's own notification, plus a note of the step count.
class _WatchedNotification extends FlutterForegroundNotificationService {
  int _lastSecond = -1;
  bool _lastRunning = true;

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
    final second = activeDurationSeconds.floor();
    if (second != _lastSecond || isRunning != _lastRunning) {
      _lastSecond = second;
      _lastRunning = isRunning;
      _write(
        'RUN $second s, $steps steps, ${isRunning ? 'running' : 'paused'}, '
        '${WidgetsBinding.instance.lifecycleState?.name}, '
        'music ${isMusicOn ? 'on' : 'off'}, $_readings readings '
        '${_lowest.toStringAsFixed(1)} to ${_highest.toStringAsFixed(1)}, '
        '$_pushes pushes',
      );
      _readings = 0;
      _lowest = double.infinity;
      _highest = double.negativeInfinity;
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

final _app = LiveWidgetController(WidgetsBinding.instance);

Finder _key(String key) => find.byKey(Key(key));

bool _isShown(Finder finder) => finder.evaluate().isNotEmpty;

Future<void> _wait(int seconds) => Future.delayed(Duration(seconds: seconds));

Future<void> _until(String what, bool Function() isTrue, {int s = 90}) async {
  for (var i = 0; i < s; i++) {
    if (isTrue()) return;
    await _wait(1);
  }
  final screen = find.byType(Text).evaluate().map((e) => e.widget as Text);
  _write('SCREEN ${screen.map((t) => t.data).join(' | ')}');
  throw StateError('Waited too long for: $what');
}

/// Leaves time for a picture.
Future<void> _show(String name) async {
  _write('SHOW $name');
  await _wait(8);
}

Future<void> _tap(String key) async {
  await _until(key, () => _isShown(_key(key)));
  await _app.ensureVisible(_key(key));
  await _wait(1);
  await _app.tap(_key(key));
  await _wait(3);
}

Future<void> _startRun() async {
  await _until('home', () => _isShown(_key('swipe_to_start_pill')));
  await _wait(4);
  await _show('home');
  final width = _app.getSize(_key('swipe_to_start_pill')).width;
  await _app.timedDrag(
    _key('swipe_to_start_pill'),
    Offset(width, 0),
    const Duration(milliseconds: 600),
  );
  await _until('run', () => _isShown(_key('hold_to_end_run_button')));
  _watchSensor();
}

Future<void> _saveReport() async {
  await _tap('export_ig_story_button');
  await _tap('share_rhythm_open_studio_button');
  await _tap('share_save_gallery_button');
  final watch = Stopwatch()..start();
  await _until(
    'the saved message',
    () => AppLanguage.values.any(
      (l) => _isShown(find.text(StradioStrings.of(l).savedToGalleryMessage)),
    ),
  );
  _write('CHECK report saved (${3 + watch.elapsed.inSeconds} s after the tap)');
  await _show('save');
}

/// First start: a whole run with interruptions, driven by the script.
Future<void> _wholeRun() async {
  await _startRun();
  await _wait(12);
  await _show('run');
  final back = Completer<void>();
  final listener = AppLifecycleListener(
    onHide: () => _write('LIFECYCLE hidden'),
    onShow: () => _write('LIFECYCLE shown'),
  );
  final finish = File('${_log.parent.path}/finish');
  Timer.periodic(const Duration(seconds: 1), (timer) {
    if (!finish.existsSync()) return;
    timer.cancel();
    back.complete();
  });
  _write('SHOW situations');
  await back.future.timeout(const Duration(minutes: 15));
  listener.dispose();
  await _wait(1);
  await _show('note ${_isShown(_key('slept_note')) ? 'yes' : 'no'}');
  await _wait(4);
  final hold = await _app.startGesture(
    _app.getCenter(_key('hold_to_end_run_button')),
  );
  await _wait(3);
  await hold.up();
  await _until('summary', () => _isShown(_key('export_ig_story_button')));
  await _show('summary');
  await _saveReport();
}

/// Second start: a run that the runner swipes away.
Future<void> _cutOffRun() async {
  await _startRun();
  await _wait(25);
  await _show('swipeaway');
  await _wait(120);
}

/// Third start, after an update: that run can still be saved.
Future<void> _recoverRun() async {
  final saved = await FileRecordingStore().list();
  _write('CHECK runs kept after the update: ${saved.length}');
  if (saved.length != 1) throw StateError('Saved runs are missing.');
  await _until('recovery', () => _isShown(_key('recovery_review_button')));
  await _show('recovery');
  await _tap('recovery_review_button');
  await _show('recovered');
  await _tap('start_new_run_button');
  _write('CHECK battery limited: ${await PhoneSettings.limitsBackgroundUse()}');
  await _until(
    'battery tip',
    () => _isShown(_key('battery_tip_settings_button')),
    s: 15,
  );
  await _show('battery_tip');
  await _tap('battery_tip_settings_button');
  await _show('settings');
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
      foregroundNotificationService: _WatchedNotification(),
      showFirstLaunchModal: false,
    ),
  );
  await _wait(2); // The first screen has to be drawn first.
  try {
    await [_wholeRun, _cutOffRun, _recoverRun][starts]();
    _write('DONE ${starts + 1}');
  } on Object catch (error) {
    _write('ERROR $error');
  }
}
