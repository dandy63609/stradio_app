import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stradio_app/l10n/stradio_strings.dart';
import 'package:stradio_app/main.dart';
import 'package:stradio_app/models/experiment_models.dart';
import 'package:stradio_app/models/sound_pack.dart';
import 'package:stradio_app/screens/stradio/active_run_screen.dart';
import 'package:stradio_app/services/audio_engine_service.dart';
import 'package:stradio_app/services/audio_focus_service.dart';
import 'package:stradio_app/services/error_reporter.dart';
import 'package:stradio_app/services/foreground_notification_service.dart';
import 'package:stradio_app/services/posthog_service.dart';
import 'package:stradio_app/services/preferences_service.dart';
import 'package:stradio_app/services/recording_repository.dart';
import 'package:stradio_app/services/recording_service.dart';
import 'package:stradio_app/services/run_clock.dart';
import 'package:stradio_app/theme/stradio_theme.dart';
import 'package:stradio_app/widgets/glass_action_track.dart';

class _MemoryStore implements RecordingStore {
  final List<SavedRecording> saved = [];
  ActiveSessionSnapshot? cache;

  @override
  Future<List<SavedRecording>> list() async => saved;

  @override
  Future<void> save(SavedRecording recording) async => saved.add(recording);

  @override
  Future<String> nextId(DateTime date) async => 'REC_${saved.length}';

  @override
  Future<void> clearAll() async => saved.clear();

  @override
  Future<void> saveActiveSessionCache(ActiveSessionSnapshot snapshot) async =>
      cache = snapshot;

  @override
  Future<ActiveSessionSnapshot?> loadActiveSessionCache() async => cache;

  @override
  Future<void> clearActiveSessionCache() async => cache = null;
}

/// Behaves like the real player: loading a song takes time, and `stop` can
/// only stop a song that has already started.
class _SlowLoop implements AudioLoopBackend {
  static final Set<String> playing = {};
  static int _count = 0;

  String? _handle;
  bool paused = false;

  @override
  Future<void> startLoop(
    String assetPath, {
    double volume = 1.0,
    double playbackRate = 1.0,
  }) async {
    await stop();
    await Future<void>.delayed(const Duration(milliseconds: 150));
    _handle = '${assetPath.split('/').last}#${_count++}';
    paused = false;
    playing.add(_handle!);
  }

  @override
  Future<void> stop() async {
    playing.remove(_handle);
    _handle = null;
  }

  @override
  Future<void> pause() async => paused = true;

  @override
  Future<void> resume() async => paused = false;

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> fadeVolume(double volume, Duration duration) async {}

  @override
  Future<void> setPlaybackRate(double rate) async {}

  @override
  Future<void> dispose() => stop();
}

class _FakeFocus implements AudioFocusBackend {
  void Function(AudioFocusEvent event)? send;
  AudioFocusResult answer = AudioFocusResult.granted;
  int requests = 0;
  int shares = 0;

  @override
  void setListener(void Function(AudioFocusEvent event)? listener) =>
      send = listener;

  @override
  Future<AudioFocusResult> request({bool brief = false}) async {
    requests++;
    return answer;
  }

  @override
  Future<void> share() async => shares++;

  @override
  Future<void> abandon() async {}
}

/// Never finishes loading, like a sensor or phone that hangs.
class _StuckSfx extends NoopStepSfxBackend {
  final Completer<void> finish = Completer<void>();

  @override
  Future<void> preload(List<String> assetPaths) => finish.future;
}

RecordingService _sensor() => RecordingService(
  source: (_) =>
      Stream.value(AccelerometerEvent(0.0, 0.0, 9.81, DateTime.now())),
  userSource: (_) => const Stream.empty(),
);

PostHogTelemetryService _telemetry() =>
    PostHogTelemetryService(apiKey: '', transport: (_, _) async => 200);

ActiveSessionSnapshot _unfinishedRun() => ActiveSessionSnapshot(
  recordingId: 'REC_CUT_OFF',
  createdAt: DateTime(2026, 12, 24, 7),
  config: const ExperimentConfig(
    participantId: 'Runner',
    activity: Activity.jogging,
    phonePlacement: PhonePlacement.pocket,
    placementDetail: 'Pocket',
    trialNumber: 1,
  ),
  targetBpm: 160,
  activeDurationSeconds: 300,
  liveStepCount: 780,
);

/// `flutter test` draws every letter as a full square unless fonts are loaded,
/// which makes text far wider than on a phone. The size checks need real widths.
Future<void> _loadAppFonts() async {
  final families =
      jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
  for (final family in families.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(family['family'] as String);
    for (final font in (family['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadAppFonts();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await StradioPreferencesService.init();
    _SlowLoop.playing.clear();
  });

  group('Leaving a run', () {
    late _MemoryStore store;
    late NoopForegroundNotificationService foreground;
    late StradioAudioEngine audio;

    Future<void> startRun(WidgetTester tester) async {
      store = _MemoryStore();
      foreground = NoopForegroundNotificationService();
      audio = StradioAudioEngine.noop();
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          theme: StradioTheme.daylightTheme,
          home: const Text('HOME'),
        ),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => ActiveRunScreen(
            store: store,
            recordingService: _sensor(),
            postHogService: _telemetry(),
            foregroundService: foreground,
            audioEngine: audio,
            autoStart: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(foreground.isServiceActive, isTrue);
    }

    Future<void> goBack(WidgetTester tester) async {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }

    testWidgets('Back asks first and the run goes on', (tester) async {
      await startRun(tester);
      await goBack(tester);
      expect(find.byKey(const Key('leave_run_dialog')), findsOneWidget);
      expect(foreground.isServiceActive, isTrue);

      await tester.tap(find.byKey(const Key('leave_run_keep_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('leave_run_dialog')), findsNothing);
      expect(find.byKey(const Key('hold_to_end_run_button')), findsOneWidget);
      expect(audio.isSessionActive, isTrue);
    });

    testWidgets('Finish and save keeps the run', (tester) async {
      await startRun(tester);
      await goBack(tester);
      await tester.tap(find.byKey(const Key('leave_run_finish_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cadence_summary_page')), findsOneWidget);
      expect(store.saved, hasLength(1));
      expect(store.cache, isNull);
    });

    testWidgets('Discard leaves nothing behind', (tester) async {
      await startRun(tester);
      await goBack(tester);
      await tester.tap(find.byKey(const Key('leave_run_discard_button')));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(store.saved, isEmpty);
      expect(store.cache, isNull);
      expect(audio.isSessionActive, isFalse);
      expect(foreground.isServiceActive, isFalse);
    });

    testWidgets('Stop from the notification closes an open dialog', (
      tester,
    ) async {
      await startRun(tester);
      await goBack(tester);
      foreground.simulateNotificationAction('finish');
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('leave_run_dialog')), findsNothing);
      expect(find.byKey(const Key('cadence_summary_page')), findsOneWidget);
      await goBack(tester);
      expect(find.text('HOME'), findsOneWidget);
      expect(store.saved, hasLength(1));
    });
  });

  group('Music never gets stuck', () {
    late _FakeFocus focus;
    late _SlowLoop primary;

    StradioAudioEngine engine([
      SoundPackId pack = SoundPackId.breakbeatFvnky,
    ]) => StradioAudioEngine(
      primaryLoopBackend: primary = _SlowLoop(),
      secondaryLoopBackend: _SlowLoop(),
      sfxBackend: NoopStepSfxBackend(),
      focusBackend: focus = _FakeFocus(),
      initialPack: pack,
      fadeDuration: const Duration(milliseconds: 100),
    );

    const moment = Duration(milliseconds: 50);
    const settled = Duration(milliseconds: 1500);

    testWidgets('Audition on and off quickly', (tester) async {
      final audio = engine();
      unawaited(audio.startPreview(packId: SoundPackId.gbaSandHop));
      await tester.pump(moment);
      unawaited(audio.stopPreview());
      await tester.pump(settled);
      expect(_SlowLoop.playing, isEmpty);
      expect(audio.isPreviewing, isFalse);
      await audio.dispose();
    });

    testWidgets('Two quick pack changes keep only the last one', (
      tester,
    ) async {
      final audio = engine();
      unawaited(audio.startSession());
      await tester.pump(settled);
      unawaited(audio.switchPack(SoundPackId.gbaSandHop));
      await tester.pump(moment);
      unawaited(audio.switchPack(SoundPackId.lariNgacir));
      await tester.pump(settled);
      expect(_SlowLoop.playing, hasLength(2));
      expect(_SlowLoop.playing, everyElement(startsWith('lari_ngacir')));

      unawaited(audio.stopSession());
      await tester.pump(settled);
      expect(_SlowLoop.playing, isEmpty);
      await audio.dispose();
    });

    testWidgets('Finishing right after starting', (tester) async {
      final audio = engine(SoundPackId.gbaSandHop);
      unawaited(audio.startSession());
      await tester.pump(moment);
      unawaited(audio.stopSession());
      await tester.pump(settled);
      expect(_SlowLoop.playing, isEmpty);
      await audio.dispose();
    });

    testWidgets('Audition followed at once by a run', (tester) async {
      final audio = engine(SoundPackId.gbaSandHop);
      unawaited(audio.startPreview());
      await tester.pump(moment);
      unawaited(audio.startSession());
      await tester.pump(settled);
      expect(_SlowLoop.playing, hasLength(1));
      unawaited(audio.stopSession());
      await tester.pump(settled);
      expect(_SlowLoop.playing, isEmpty);
      await audio.dispose();
    });

    testWidgets('A new silent run right after a music run stops the music', (
      tester,
    ) async {
      final audio = engine(SoundPackId.lariNgacir);
      unawaited(audio.startSession());
      await tester.pump(settled);
      unawaited(audio.stopSession());
      unawaited(audio.switchPack(SoundPackId.squid));
      await tester.pump(moment);
      unawaited(audio.startSession());
      await tester.pump(settled);
      expect(_SlowLoop.playing, isEmpty);
      await audio.dispose();
    });

    testWidgets('A call pauses the music and it returns afterwards', (
      tester,
    ) async {
      final audio = engine(SoundPackId.gbaSandHop);
      unawaited(audio.startSession());
      await tester.pump(settled);
      focus.send!(AudioFocusEvent.lostBriefly);
      await tester.pump(moment);
      expect(primary.paused, isTrue);
      expect(audio.isSessionActive, isTrue);
      expect(audio.isMusicInterrupted, isTrue);

      focus.send!(AudioFocusEvent.gained);
      await tester.pump(moment);
      expect(primary.paused, isFalse);
      expect(audio.isMusicInterrupted, isFalse);
      await audio.dispose();
      await tester.pump(settled);
    });

    testWidgets('Unplugged earphones keep the music off until asked', (
      tester,
    ) async {
      final audio = engine(SoundPackId.gbaSandHop);
      unawaited(audio.startSession());
      await tester.pump(settled);
      focus.send!(AudioFocusEvent.earphonesRemoved);
      focus.send!(AudioFocusEvent.gained);
      await tester.pump(moment);
      expect(primary.paused, isTrue);

      await audio.resumeMusic();
      await tester.pump(moment);
      expect(primary.paused, isFalse);
      await audio.dispose();
      await tester.pump(settled);
    });

    testWidgets('Footstep-only packs leave other music apps alone', (
      tester,
    ) async {
      final audio = engine(SoundPackId.squid);
      unawaited(audio.startSession());
      await tester.pump(settled);
      expect(focus.requests, 0);
      await audio.dispose();
      await tester.pump(settled);
    });

    testWidgets('Starting during a call waits for it to end', (tester) async {
      final audio = engine(SoundPackId.gbaSandHop);
      focus.answer = AudioFocusResult.delayed;
      unawaited(audio.startSession());
      await tester.pump(settled);
      expect(primary.paused, isTrue);
      focus.send!(AudioFocusEvent.gained);
      await tester.pump(moment);
      expect(primary.paused, isFalse);
      await audio.dispose();
      await tester.pump(settled);
    });

    testWidgets('The run screen shows the pause and can end it', (
      tester,
    ) async {
      final audio = engine(SoundPackId.gbaSandHop);
      await tester.pumpWidget(
        MaterialApp(
          theme: StradioTheme.daylightTheme,
          home: ActiveRunScreen(
            store: _MemoryStore(),
            recordingService: _sensor(),
            postHogService: _telemetry(),
            foregroundService: NoopForegroundNotificationService(),
            audioEngine: audio,
            initialSoundPackId: SoundPackId.gbaSandHop,
            autoStart: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      focus.send!(AudioFocusEvent.earphonesRemoved);
      await tester.pump();
      await tester.tap(find.text('Music paused. Tap to play'));
      await tester.pump();
      expect(audio.isMusicInterrupted, isFalse);
      expect(find.text('Music paused. Tap to play'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(settled);
    });
  });

  group('Opening the app', () {
    Widget app(_MemoryStore store, {bool showIntro = true}) => StradioApp(
      store: store,
      recordingService: _sensor(),
      postHogService: _telemetry(),
      foregroundNotificationService: NoopForegroundNotificationService(),
      audioEngine: StradioAudioEngine.noop(),
      showFirstLaunchModal: true,
      showIntro: showIntro,
    );

    testWidgets('Plays the intro, then shows the earphones tip', (
      tester,
    ) async {
      await tester.pumpWidget(app(_MemoryStore()));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const Key('stradio_intro')), findsOneWidget);
      expect(
        find.byKey(const Key('earphones_recommendation_modal')),
        findsNothing,
      );
      // Never longer than about three seconds, whatever is still loading.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('stradio_intro')), findsNothing);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('earphones_recommendation_modal')),
        findsOneWidget,
      );
    });

    testWidgets('Offers to recover an unfinished run right away', (
      tester,
    ) async {
      final store = _MemoryStore()..cache = _unfinishedRun();
      await tester.pumpWidget(app(store));
      await tester.pumpAndSettle();
      expect(find.text('Recover unfinished run?'), findsOneWidget);

      // Going back must not lose it.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(store.cache, isNotNull);

      await tester.tap(find.byKey(const Key('recovery_review_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('cadence_summary_page')), findsOneWidget);
      final save = find.byKey(const Key('start_new_run_button'));
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(store.saved.single.liveStepCount, 780);
      expect(store.cache, isNull);
    });
  });

  testWidgets('A step refreshes the numbers, not the whole screen', (
    tester,
  ) async {
    final sensor = StreamController<AccelerometerEvent>.broadcast();
    addTearDown(sensor.close);
    var now = DateTime(2026, 12, 26, 7);
    void move(double push) {
      now = now.add(const Duration(milliseconds: 25));
      sensor.add(AccelerometerEvent(0.3, 1.2, 9.5 + push, now));
    }

    final alive = Timer.periodic(
      const Duration(milliseconds: 100),
      (_) => sensor.add(AccelerometerEvent(0.3, 1.2, 9.5, now)),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: StradioTheme.daylightTheme,
        home: ActiveRunScreen(
          store: _MemoryStore(),
          recordingService: RecordingService(
            source: (_) => sensor.stream,
            userSource: (_) => const Stream.empty(),
          ),
          postHogService: _telemetry(),
          foregroundService: NoopForegroundNotificationService(),
          audioEngine: StradioAudioEngine.noop(),
          autoStart: true,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    alive.cancel();
    await tester.pumpAndSettle();

    String shown(String key) => tester.widget<Text>(find.byKey(Key(key))).data!;
    final wholeScreen = tester.widget(find.byType(GlassActionTrack));
    expect(shown('active_run_step_count'), '0');

    for (var step = 0; step < 8; step++) {
      for (final push in [0.0, 0, 0, 0, 0, 0, 5, 8, 5, 0, 0, 0, 0, 0, 0]) {
        move(push.toDouble());
      }
      await tester.pump();
    }

    expect(int.parse(shown('active_run_step_count')), greaterThan(5));
    expect(int.parse(shown('active_run_cadence_monolith')), closeTo(160, 4));
    // The same widget means that nothing around the numbers was built again.
    expect(tester.widget(find.byType(GlassActionTrack)), same(wholeScreen));
    await tester.pumpWidget(const SizedBox());
    // The music fades out.
    await tester.pump(const Duration(seconds: 2));
  });

  group('Loading before a run', () {
    testWidgets('Shows until the music is ready', (tester) async {
      final sfx = _StuckSfx();
      final foreground = NoopForegroundNotificationService();
      await tester.pumpWidget(
        MaterialApp(
          theme: StradioTheme.daylightTheme,
          home: ActiveRunScreen(
            store: _MemoryStore(),
            recordingService: _sensor(),
            postHogService: _telemetry(),
            foregroundService: foreground,
            audioEngine: StradioAudioEngine(
              primaryLoopBackend: NoopAudioLoopBackend(),
              secondaryLoopBackend: NoopAudioLoopBackend(),
              sfxBackend: sfx,
            ),
            language: AppLanguage.id,
            autoStart: true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Mencari ritmemu'), findsOneWidget);
      expect(find.text('Memuat musikmu'), findsOneWidget);
      expect(foreground.isServiceActive, isFalse);

      sfx.finish.complete();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('run_loading_view')), findsNothing);
      expect(foreground.isServiceActive, isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('Music that hangs does not block the run', (tester) async {
      final foreground = NoopForegroundNotificationService();
      await tester.pumpWidget(
        MaterialApp(
          theme: StradioTheme.daylightTheme,
          home: ActiveRunScreen(
            store: _MemoryStore(),
            recordingService: _sensor(),
            postHogService: _telemetry(),
            foregroundService: foreground,
            audioEngine: StradioAudioEngine(
              primaryLoopBackend: NoopAudioLoopBackend(),
              secondaryLoopBackend: NoopAudioLoopBackend(),
              sfxBackend: _StuckSfx(),
            ),
            autoStart: true,
          ),
        ),
      );
      for (var i = 0; i < 50; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(foreground.isServiceActive, isTrue);
      expect(find.byKey(const Key('run_loading_view')), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  });

  test('Run time stays right when the phone skips timer calls', () async {
    const second = Duration(milliseconds: 40);
    final clock = RunClock(second: second);
    var counted = 0;
    var calls = 0;
    clock.start((passed) {
      counted += passed;
      calls++;
    });
    await Future<void>.delayed(const Duration(milliseconds: 100));
    // Keep the phone busy for ten "seconds" so that timer calls are missed.
    final busy = Stopwatch()..start();
    while (busy.elapsed < second * 10) {}
    await Future<void>.delayed(const Duration(milliseconds: 60));
    clock.stop();
    expect(counted, inInclusiveRange(12, 16));
    expect(calls, lessThan(counted));
  });

  test('Errors are reported once and only with permission', () async {
    final telemetry = _telemetry();
    final reporter = StradioErrorReporter(telemetry, distinctId: 'test');
    reporter
      ..report(StateError('broken'), StackTrace.current)
      ..report(StateError('broken'), StackTrace.current);
    await Future<void>.delayed(Duration.zero);
    expect(telemetry.recordedEvents.map((e) => e.event), ['app_error']);

    telemetry.setEnabled(false);
    reporter.report(StateError('another'), null);
    await Future<void>.delayed(Duration.zero);
    expect(telemetry.recordedEvents, hasLength(1));
  });

  testWidgets('Screens fit small phones, large text and split screen', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.devicePixelRatio = 1;
    for (final size in const [Size(320, 568), Size(360, 640), Size(412, 480)]) {
      for (final textScale in const [1.0, 2.0]) {
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        await tester.pumpWidget(
          StradioApp(
            key: UniqueKey(),
            store: _MemoryStore(),
            recordingService: _sensor(),
            postHogService: _telemetry(),
            foregroundNotificationService: NoopForegroundNotificationService(),
            audioEngine: StradioAudioEngine.noop(),
            showFirstLaunchModal: false,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'home $size $textScale');
        expect(
          tester
              .getRect(find.text('Stradio'))
              .overlaps(
                tester.getRect(
                  find.byKey(const Key('pre_run_settings_button')),
                ),
              ),
          isFalse,
        );

        await tester.drag(
          find.byKey(const Key('swipe_to_start_pill')),
          Offset(size.width, 0),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('hold_to_end_run_button')), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'run $size $textScale');
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      }
    }
  });

  group('Android battery saving', () {
    const channel = MethodChannel('stradio/phone_settings');
    final calls = <String>[];

    Future<void> openWithUnfinishedRun(
      WidgetTester tester, {
      required bool isLimited,
    }) async {
      calls.clear();
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockMethodCallHandler(channel, (call) async {
          calls.add(call.method);
          return call.method == 'limitsBackgroundUse' ? isLimited : null;
        });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final store = _MemoryStore()..cache = _unfinishedRun();
      await tester.pumpWidget(
        StradioApp(
          store: store,
          recordingService: _sensor(),
          postHogService: _telemetry(),
          foregroundNotificationService: NoopForegroundNotificationService(),
          audioEngine: StradioAudioEngine.noop(),
          showFirstLaunchModal: false,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('recovery_discard_button')));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'A cut-off run explains the battery setting',
      variant: TargetPlatformVariant.only(TargetPlatform.android),
      (tester) async {
        await openWithUnfinishedRun(tester, isLimited: true);
        await tester.tap(find.byKey(const Key('battery_tip_settings_button')));
        await tester.pumpAndSettle();
        expect(calls, ['limitsBackgroundUse', 'open']);
        expect(find.byType(AlertDialog), findsNothing);
      },
    );

    testWidgets(
      'No tip when Stradio may already run freely',
      variant: TargetPlatformVariant.only(TargetPlatform.android),
      (tester) async {
        await openWithUnfinishedRun(tester, isLimited: false);
        expect(find.byType(AlertDialog), findsNothing);
      },
    );

    testWidgets(
      'No tip on iPhone',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        await openWithUnfinishedRun(tester, isLimited: true);
        expect(calls, isEmpty);
        expect(find.byType(AlertDialog), findsNothing);
      },
    );
  });

  testWidgets('Text is large enough to read, buttons large enough to hit', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 740);

    void check(List<String> buttons) {
      for (final element in find.byType(RichText).evaluate()) {
        final text = element.widget as RichText;
        final size = text.text.style?.fontSize;
        // Icons are text as well, but they have a size of their own.
        if (size == null || text.text.style?.fontFamily == 'MaterialIcons') {
          continue;
        }
        expect(size, greaterThanOrEqualTo(11), reason: text.text.toPlainText());
      }
      for (final key in buttons) {
        final size = tester.getSize(find.byKey(Key(key)));
        expect(size.shortestSide, greaterThanOrEqualTo(44), reason: key);
      }
    }

    await tester.pumpWidget(
      StradioApp(
        store: _MemoryStore(),
        recordingService: _sensor(),
        postHogService: _telemetry(),
        foregroundNotificationService: NoopForegroundNotificationService(),
        audioEngine: StradioAudioEngine.noop(),
        showFirstLaunchModal: false,
      ),
    );
    await tester.pumpAndSettle();
    check([
      'pre_run_settings_button',
      'pre_run_sensor_button',
      'pre_run_preview_audio_button',
      'pre_run_timbre_dropdown_button',
      'swipe_to_start_pill',
    ]);

    await tester.tap(find.byKey(const Key('pre_run_sensor_button')));
    await tester.pumpAndSettle();
    check([
      'target_calibration_close_button',
      'target_distance_chip_5',
      'target_lock_optimal_pace_button',
      'target_calibration_apply_button',
    ]);
    await tester.tap(find.byKey(const Key('target_calibration_close_button')));
    await tester.pumpAndSettle();

    await tester.drag(
      find.byKey(const Key('swipe_to_start_pill')),
      const Offset(360, 0),
    );
    await tester.pumpAndSettle();
    check([
      'active_run_sensor_button',
      'sound_pack_selector_button',
      'pause_resume_run_button',
      'hold_to_end_run_button',
    ]);
    await tester.tap(find.byKey(const Key('active_run_sensor_button')));
    await tester.pumpAndSettle();
    check(['sensor_apply_calibrate_button', 'sensor_reset_button']);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  group('iPhone', () {
    const channel = MethodChannel('stradio/workout_controls');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    test('footstep packs share the sound, music packs take it over', () async {
      final focus = _FakeFocus();
      final output = <bool>[];
      final engine = StradioAudioEngine(
        primaryLoopBackend: NoopAudioLoopBackend(),
        secondaryLoopBackend: NoopAudioLoopBackend(),
        sfxBackend: NoopStepSfxBackend(),
        focusBackend: focus,
        fadeDuration: Duration.zero,
        initialPack: SoundPackId.values
            .map(StradioSoundPack.byId)
            .firstWhere((p) => p.backgroundMode == BackgroundLayerMode.silent)
            .id,
        keepOutputOn: output.add,
      );
      await engine.startSession();
      expect((focus.shares, focus.requests), (1, 0));

      await engine.switchPack(SoundPackId.breakbeatFvnky);
      expect((focus.shares, focus.requests), (1, 1));

      // The output stays on during a pause, or the phone would sleep.
      await engine.pauseSession();
      expect(output, [true]);
      await engine.stopSession();
      expect(output, [true, false]);
      await engine.dispose();
    });

    test(
      'sound output is started again after a call or next to Spotify',
      () async {
        final focus = _FakeFocus();
        final output = <bool>[];
        final engine = StradioAudioEngine(
          primaryLoopBackend: NoopAudioLoopBackend(),
          secondaryLoopBackend: NoopAudioLoopBackend(),
          sfxBackend: NoopStepSfxBackend(),
          focusBackend: focus,
          fadeDuration: Duration.zero,
          keepOutputOn: output.add,
        );
        focus.send!(AudioFocusEvent.outputKept);
        expect(output, isEmpty, reason: 'no run');

        await engine.startSession();
        focus.send!(AudioFocusEvent.lostBriefly);
        focus.send!(AudioFocusEvent.outputKept);
        expect(output, [true, true]);
        expect(
          engine.isMusicInterrupted,
          isTrue,
          reason: 'Spotify has the sound',
        );
        focus.send!(AudioFocusEvent.gained);
        expect(output, [true, true, true]);
        expect(engine.isMusicInterrupted, isFalse);
        await engine.dispose();
      },
    );

    test('a sleeping phone is told apart from a busy one', () {
      bool asleep(int seconds, int readings) =>
          RunClock.wasAsleep(secondsPassed: seconds, readings: readings);
      expect(asleep(240, 60), isTrue);
      expect(asleep(240, 24000), isFalse, reason: 'only the timer was late');
      expect(asleep(1, 0), isFalse);
      expect(asleep(5, 100), isFalse);
    });

    test('sound can be turned off and on while the run goes on', () async {
      final engine = StradioAudioEngine.noop();
      await engine.startSession();
      engine.pauseMusic();
      expect(engine.isMusicInterrupted, isTrue);
      expect(engine.isPaused, isFalse);
      await engine.resumeMusic();
      expect(engine.isMusicInterrupted, isFalse);
      await engine.dispose();
    });

    test(
      'lock screen buttons mute the sound, and continue a paused run',
      () async {
        final shown = <Map<Object?, Object?>>[];
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'show') shown.add(call.arguments as Map);
          return null;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

        final controls = IosWorkoutControls();
        final actions = <String>[];
        controls.addActionListener(actions.add);
        Future<void> press(String button) => messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall(button)),
          (_) {},
        );
        Future<void> update({
          double seconds = 5,
          bool isRunning = true,
          bool isMusicOn = true,
        }) => controls.updateWorkoutService(
          steps: 12,
          targetSteps: 1000,
          activeDurationSeconds: seconds,
          targetBpm: 160,
          algorithmName: 'A1',
          isRunning: isRunning,
          soundPackTitle: 'SPONGE',
          isMusicOn: isMusicOn,
        );

        await press('pause');
        expect(actions, isEmpty, reason: 'no run yet');

        await controls.startWorkoutService(
          steps: 0,
          targetSteps: 1000,
          activeDurationSeconds: 0,
          targetBpm: 160,
          algorithmName: 'A1',
          isRunning: true,
          soundPackTitle: 'SPONGE',
        );
        await update();
        await update();
        expect(shown, hasLength(2), reason: 'once per second');
        expect(shown.last, {
          'title': 'Stradio · SPONGE',
          'text': 'Running · Steps: 12',
          'elapsedSeconds': 5.0,
          'isPlaying': true,
        });

        await press('play');
        await press('pause');
        expect(actions, ['music_off'], reason: 'the run itself goes on');
        await update(isMusicOn: false);
        expect(shown.last['isPlaying'], isFalse);
        await press('toggle');
        await update(isRunning: false);
        await press('pause');
        await press('play');
        expect(actions, ['music_off', 'music_on', 'pause_resume']);

        await controls.stopWorkoutService();
        await press('play');
        expect(actions, hasLength(3));
      },
    );

    // Width, height, and the parts hidden by the camera and the home bar.
    for (final (name, size, top, bottom) in const [
      ('small Android', Size(320, 568), 24.0, 48.0),
      ('Android with buttons', Size(360, 740), 32.0, 48.0),
      ('Android with gestures', Size(412, 915), 36.0, 24.0),
      ('open folding Android', Size(673, 841), 36.0, 24.0),
      ('Android tablet on its side', Size(1280, 800), 24.0, 24.0),
      ('Android in split screen', Size(360, 460), 24.0, 48.0),
      ('Android with large text', Size(360, 740), 32.0, 48.0),
      ('SE', Size(375, 667), 20.0, 0.0),
      ('13 mini', Size(375, 812), 50.0, 34.0),
      ('17', Size(402, 874), 62.0, 34.0),
      ('Air', Size(420, 912), 68.0, 34.0),
      ('17 Pro Max', Size(440, 956), 62.0, 34.0),
      ('SE with large text', Size(375, 667), 20.0, 0.0),
      ('13 mini with large text', Size(375, 812), 50.0, 34.0),
    ]) {
      testWidgets(
        'Every screen works on $name',
        variant: TargetPlatformVariant.only(
          name.contains('Android')
              ? TargetPlatform.android
              : TargetPlatform.iOS,
        ),
        (tester) async {
          addTearDown(tester.view.reset);
          tester.view
            ..devicePixelRatio = 1
            ..physicalSize = size
            ..padding = FakeViewPadding(top: top, bottom: bottom)
            ..viewPadding = FakeViewPadding(top: top, bottom: bottom);
          if (name.endsWith('large text')) {
            addTearDown(tester.platformDispatcher.clearAllTestValues);
            tester.platformDispatcher
              ..textScaleFactorTestValue = 3
              ..platformBrightnessTestValue = Brightness.dark;
          }

          Future<void> expectReachable(String key) async {
            final finder = find.byKey(Key(key));
            await tester.ensureVisible(finder);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: key);
            final button = tester.getRect(finder);
            expect(button.top, greaterThanOrEqualTo(top), reason: key);
            expect(
              button.bottom,
              lessThanOrEqualTo(size.height - bottom),
              reason: key,
            );
          }

          Future<void> tap(String key) async {
            await expectReachable(key);
            await tester.tap(find.byKey(Key(key)));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'after $key');
          }

          await tester.pumpWidget(
            StradioApp(
              store: _MemoryStore(),
              recordingService: _sensor(),
              postHogService: _telemetry(),
              foregroundNotificationService:
                  NoopForegroundNotificationService(),
              audioEngine: StradioAudioEngine.noop(),
              showFirstLaunchModal: false,
            ),
          );
          await tester.pumpAndSettle();

          // The number keyboard has no key to close it on iPhone.
          await tap('pre_run_settings_button');
          await tap('settings_height_field');
          expect(tester.testTextInput.isVisible, isTrue);
          await tester.ensureVisible(find.text('Settings'));
          await tester.pumpAndSettle();
          await tester.tapAt(tester.getCenter(find.text('Settings')));
          await tester.pumpAndSettle();
          expect(tester.testTextInput.isVisible, isFalse);

          // A height counts without pressing Save; a slip is refused.
          Future<void> typeHeight(String text) async {
            await tap('settings_height_field');
            await tester.enterText(
              find.byKey(const Key('settings_height_field')),
              text,
            );
            await tester.pump();
            await tester.testTextInput.receiveAction(TextInputAction.done);
            await tester.pumpAndSettle();
          }

          await typeHeight('163');
          expect(
            StradioPreferencesService.loadUserProfile().validHeightCm,
            163,
          );
          await typeHeight('16');
          expect(
            find.text('Enter height between 120 and 230 cm'),
            findsOneWidget,
          );
          expect(
            StradioPreferencesService.loadUserProfile().validHeightCm,
            163,
          );
          await tap('settings_sheet_close_button');

          await expectReachable('swipe_to_start_pill');
          await tester.drag(
            find.byKey(const Key('swipe_to_start_pill')),
            Offset(size.width, 0),
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('hold_to_end_run_button')), findsOneWidget);
          await expectReachable('sound_pack_selector_button');

          // Swiping from the left edge goes back on iPhone. Not during a run.
          await tester.dragFrom(
            Offset(2, size.height / 2),
            const Offset(300, 0),
          );
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('hold_to_end_run_button')), findsOneWidget);

          await expectReachable('hold_to_end_run_button');
          final hold = await tester.startGesture(
            tester.getCenter(find.byKey(const Key('hold_to_end_run_button'))),
          );
          await tester.pump(const Duration(milliseconds: 50));
          await tester.pump(const Duration(milliseconds: 1600));
          await hold.up();
          await tester.pumpAndSettle();

          await tap('export_ig_story_button');
          await expectReachable('share_rhythm_primary_button');
          await tap('share_rhythm_open_studio_button');
          await expectReachable('share_save_gallery_button');
          await expectReachable('share_export_png_button');
          await expectReachable('backdrop_add_photo_button');
          await tap('backdrop_add_photo_button');
          await expectReachable('photo_source_camera_button');
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 2));
        },
      );
    }
  });
}
