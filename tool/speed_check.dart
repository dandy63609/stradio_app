/// Measures how much work the app gives an emulated Android phone, started by
/// `.github/workflows/speed.yml`.
///
/// Plays a run with 160 made-up steps per minute, then saves every report. An
/// emulator is slower than a phone, so only compare two versions of the app on
/// the same emulator. Not part of the released app.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart'
    show LiveWidgetController, TestVSync, find;
import 'package:sensors_plus/sensors_plus.dart';
import 'package:stradio_app/evaluation/run_metrics_calculator.dart';
import 'package:stradio_app/main.dart' show StradioApp;
import 'package:stradio_app/models/experiment_models.dart';
import 'package:stradio_app/models/sound_pack.dart';
import 'package:stradio_app/screens/stradio/active_run_screen.dart';
import 'package:stradio_app/screens/stradio/post_run_summary_screen.dart';
import 'package:stradio_app/screens/stradio/share_studio_screen.dart';
import 'package:stradio_app/services/audio_engine_service.dart';
import 'package:stradio_app/services/foreground_notification_service.dart';
import 'package:stradio_app/services/posthog_service.dart';
import 'package:stradio_app/services/preferences_service.dart';
import 'package:stradio_app/services/recording_repository.dart';
import 'package:stradio_app/services/recording_service.dart';
import 'package:stradio_app/theme/stradio_theme.dart';
import 'package:stradio_app/widgets/cadence_dial.dart';
import 'package:stradio_app/widgets/share/rhythm_card_scenes.dart';
import 'package:stradio_app/widgets/share/share_card_view.dart';
import 'package:stradio_app/widgets/share/share_export.dart';
import 'package:stradio_app/widgets/share/share_template_models.dart';
import 'package:stradio_app/widgets/share/sticker_card_scenes.dart';

// ignore: avoid_print
void _write(String line) => print('SPEED $line');

Future<void> _wait(int seconds) => Future.delayed(Duration(seconds: seconds));

/// A phone in the pocket of a runner with 160 steps per minute.
Stream<AccelerometerEvent> _jog(Duration interval) {
  return Stream.periodic(const Duration(milliseconds: 10), (_) {
    final now = DateTime.now();
    final phase = now.microsecondsSinceEpoch / 1e6 * 160 / 60 * 2 * math.pi;
    final push = math.pow(math.max(0, math.sin(phase)), 4) * 9;
    return AccelerometerEvent(0.3, 1.2, 9.6 + push, now);
  }).asBroadcastStream();
}

const _metrics = RunSummaryMetrics(
  totalSteps: 3620,
  activeDurationSeconds: 1458,
  liveCadenceSpm: 156,
  averageCadenceSpm: 156,
  distanceKm: 3.44,
  speedKmh: 8.5,
  targetBpm: 156,
  rhythmScorePercent: 94,
  cadenceBucketsSpm: [118, 124, 148, 154, 156, 160, 158, 155, 162, 156],
);

/// Processor time in seconds so far, for each thread of the app.
Map<String, double> _processorTime() {
  final threads = <String, double>{};
  for (final task in Directory('/proc/self/task').listSync()) {
    try {
      final stat = File('${task.path}/stat').readAsStringSync();
      final name = stat.substring(stat.indexOf('(') + 1, stat.lastIndexOf(')'));
      final fields = stat.substring(stat.lastIndexOf(')') + 2).split(' ');
      final ticks = int.parse(fields[11]) + int.parse(fields[12]);
      threads[name] = (threads[name] ?? 0) + ticks / 100;
    } on FileSystemException {
      // This thread has just ended.
    }
  }
  return threads;
}

String _spread(Iterable<Duration> times) {
  final ms = times.map((t) => t.inMicroseconds / 1000).toList()..sort();
  if (ms.isEmpty) return 'none';
  String at(double part) =>
      ms[((ms.length - 1) * part).round()].toStringAsFixed(2);
  return 'usual ${at(0.5)} ms, slow ${at(0.95)} ms, '
      'all ${(ms.reduce((a, b) => a + b)).round()} ms';
}

/// The least that any moving picture costs here, to compare with.
Future<void> _measureSpinner() async {
  runApp(
    const ColoredBox(
      color: StradioColors.warmIvory,
      child: Center(
        child: SizedBox.square(
          dimension: 40,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: CircularProgressIndicator(color: StradioColors.sonicCoral),
          ),
        ),
      ),
    ),
  );
  await _wait(5);
  await _measureFrames('spinner', 10);
}

/// Only the dial with its wave.
Future<void> _measureDial() async {
  final wave = AnimationController(
    vsync: const TestVSync(),
    duration: const Duration(seconds: 9),
  );
  runApp(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: StradioColors.warmIvory,
        child: CadenceDial(
          animation: wave,
          turn: () => wave.value,
          energy: () => (wave.value * 24) % 1,
        ),
      ),
    ),
  );
  wave.repeat();
  await _wait(5);
  await _measureFrames('dial', 10);
  wave.dispose();
}

/// Counts the frames of [seconds], or those drawn until [during] is done.
Future<void> _measureFrames(
  String name,
  int seconds, {
  Future<void> Function()? during,
}) async {
  final frames = <ui.FrameTiming>[];
  void collect(List<ui.FrameTiming> more) => frames.addAll(more);
  WidgetsBinding.instance.addTimingsCallback(collect);
  final before = _processorTime();
  await (during?.call() ?? _wait(seconds));
  final after = _processorTime();
  WidgetsBinding.instance.removeTimingsCallback(collect);
  _write(
    '$name: ${frames.length} frames'
    '${during == null ? ' in $seconds s' : ''}',
  );
  _write('$name build: ${_spread(frames.map((f) => f.buildDuration))}');
  _write('$name draw: ${_spread(frames.map((f) => f.rasterDuration))}');
  final used = {
    for (final name in after.keys) name: after[name]! - (before[name] ?? 0),
  }..removeWhere((_, seconds) => seconds < 0.1);
  final text = [
    for (final MapEntry(:key, :value) in used.entries)
      '$key ${value.toStringAsFixed(1)}',
  ];
  _write('$name processor seconds: ${text.join(', ')}');
}

Future<void> _measureRun() async {
  runApp(
    MaterialApp(
      theme: StradioTheme.daylightTheme,
      home: ActiveRunScreen(
        recordingService: RecordingService(source: _jog),
        foregroundService: NoopForegroundNotificationService(),
        audioEngine: StradioAudioEngine(
          primaryLoopBackend: NoopAudioLoopBackend(),
          secondaryLoopBackend: NoopAudioLoopBackend(),
        ),
        autoStart: true,
      ),
    ),
  );
  await _wait(12);
  for (var part = 1; part <= 2; part++) {
    await _measureFrames('run $part', 20);
  }
}

/// The moments in which something moves: the summary page appears, the pace is
/// chosen, and a swipe opens the run.
Future<void> _measureMoments() async {
  final app = LiveWidgetController(WidgetsBinding.instance);
  final navigator = GlobalKey<NavigatorState>();
  runApp(
    MaterialApp(
      navigatorKey: navigator,
      theme: StradioTheme.daylightTheme,
      home: const ColoredBox(color: StradioColors.warmIvory),
    ),
  );
  await _wait(3);
  for (var i = 1; i <= 3; i++) {
    await _measureFrames(
      'summary $i',
      0,
      during: () async {
        navigator.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => PostRunSummaryScreen(
              recording: SavedRecording(
                recordingId: 'R1',
                createdAt: DateTime(2026, 12, 26, 7),
                config: const ExperimentConfig(
                  participantId: 'x',
                  activity: Activity.jogging,
                  phonePlacement: PhonePlacement.hand,
                  placementDetail: '',
                  trialNumber: 1,
                ),
                samples: const [],
                liveStepCount: _metrics.totalSteps,
                replayDetections: const {},
              ),
              metrics: _metrics,
              sensorHealth: const SensorHealthReport(
                sampleCount: 1,
                requestedRateHz: 100,
                effectiveRateHz: 100,
                sampleDrops: 0,
                latestTimestampNs: 0,
              ),
              store: FileRecordingStore(),
              postHogService: PostHogTelemetryService(enabled: false),
              alreadySaved: true,
            ),
          ),
        );
        await _wait(3);
      },
    );
    navigator.currentState!.pop();
    await _wait(2);
  }

  for (var i = 1; i <= 2; i++) {
    await FileRecordingStore().clearActiveSessionCache();
    runApp(
      StradioApp(
        key: ValueKey(i),
        recordingService: RecordingService(source: _jog),
        postHogService: PostHogTelemetryService(enabled: false),
        foregroundNotificationService: NoopForegroundNotificationService(),
        audioEngine: StradioAudioEngine.noop(),
        showFirstLaunchModal: false,
      ),
    );
    await _wait(8);
    await _measureFrames(
      'opening the target $i',
      0,
      during: () async {
        await app.tap(find.byKey(const Key('pre_run_sensor_button')));
        await _wait(8); // The glass of the sheet is prepared once at the end.
      },
    );
    final slider = find.byKey(const Key('target_pace_slider'));
    await _measureFrames(
      'pace slider $i',
      0,
      during: () async {
        for (final way in [120.0, -160.0, 90.0, -90.0, 120.0, -120.0]) {
          await app.timedDrag(
            slider,
            Offset(way, 0),
            const Duration(milliseconds: 1500),
          );
        }
      },
    );
    await _measureFrames(
      'closing the target $i',
      0,
      during: () async {
        await app.tap(find.byKey(const Key('target_calibration_close_button')));
        await _wait(8);
      },
    );
    final start = find.byKey(const Key('swipe_to_start_pill'));
    await _measureFrames(
      'swipe to start $i',
      0,
      during: () async {
        final track = app.getRect(start);
        await app.timedDragFrom(
          track.centerLeft + const Offset(28, 0),
          Offset(track.width - 40, 0),
          const Duration(milliseconds: 500),
        );
        await _wait(6); // Long enough for the first frame of a new page.
      },
    );
    await _wait(3);
    runApp(const SizedBox());
    await _wait(2);
  }
}

Future<void> _measureReports() async {
  final data = ShareCardData(
    metrics: _metrics,
    soundPack: StradioSoundPack.catalog.first,
    completedAt: DateTime(2026, 12, 26, 7),
  );
  final scenes = {
    for (final id in StickerTemplateId.values) ...{
      '${id.name} card': (rhythmCardFile(id), 0.0),
      '${id.name} sticker': (stickerScene(id, data), 14.0),
    },
  };
  for (final MapEntry(key: name, value: (scene, margin)) in scenes.entries) {
    final times = <int>[];
    var size = 0;
    for (var i = 0; i < 3; i++) {
      final watch = Stopwatch()..start();
      final png = await renderSharePng(scene, data, margin: margin);
      times.add(watch.elapsedMilliseconds);
      size = png.length;
    }
    _write('report $name: $times ms, ${size ~/ 1024} KB');
  }
}

/// How long the steps of saving take for one picture.
Future<void> _measureSteps(ui.Image image, String name) async {
  final watch = Stopwatch()..start();
  final raw = await image.toByteData();
  _write(
    'steps $name ${image.width}x${image.height}: '
    'read ${watch.elapsedMilliseconds} ms',
  );
  watch.reset();
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  _write(
    'steps $name: read and pack ${watch.elapsedMilliseconds} ms, '
    '${png!.lengthInBytes ~/ 1024} KB',
  );
  for (final level in [1, 3, 6]) {
    watch.reset();
    final packed = ZLibCodec(level: level).encode(raw!.buffer.asUint8List());
    _write(
      'steps $name: pack at level $level ${watch.elapsedMilliseconds} ms, '
      '${packed.length ~/ 1024} KB',
    );
  }
}

Future<void> _measurePhotoGlass() async {
  final app = LiveWidgetController(WidgetsBinding.instance);
  Completer<String>? saved;
  runApp(
    MaterialApp(
      home: ShareStudioScreen(
        metrics: _metrics,
        soundPack: StradioSoundPack.catalog.first,
        initialMode: ShareExportMode.photoGlass,
        onSaveToGallery: (path) async => saved!.complete(path),
      ),
    ),
  );
  await _wait(8);
  for (final id in PhotoGlassTemplateId.values) {
    await app.tap(find.byKey(Key('share_template_${id.name}')));
    await _wait(4);
    final times = <int>[];
    late String path;
    for (var i = 0; i < 3; i++) {
      saved = Completer();
      final watch = Stopwatch()..start();
      await app.tap(find.byKey(const Key('share_save_gallery_button')));
      path = await saved.future.timeout(
        const Duration(minutes: 1),
        onTimeout: () {
          final texts = find.byType(Text).evaluate().map((e) => e.widget);
          _write('STUCK ${texts.map((t) => (t as Text).data).join(' | ')}');
          return '';
        },
      );
      if (path.isEmpty) break;
      times.add(watch.elapsedMilliseconds);
      await _wait(5); // Until the button is ready again.
    }
    if (path.isEmpty) continue;
    final bytes = await File(path).readAsBytes();
    _write('report photo ${id.name}: $times ms, ${bytes.length ~/ 1024} KB');
    final codec = await ui.instantiateImageCodec(bytes);
    final image = (await codec.getNextFrame()).image;
    await _measureSteps(image, 'photo ${id.name}');
    image.dispose();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await StradioPreferencesService.init();
    await _measureSpinner();
    await _measureDial();
    await _measureMoments();
    await _measureRun();
    runApp(const SizedBox());
    await _wait(3);
    await _measureReports();
    await _measurePhotoGlass();
    _write('DONE');
  } on Object catch (error, stack) {
    _write('ERROR $error ${'$stack'.replaceAll('\n', ' | ')}');
  }
}
