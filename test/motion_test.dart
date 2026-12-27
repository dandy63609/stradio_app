import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:stradio_app/evaluation/run_metrics_calculator.dart';
import 'package:stradio_app/l10n/stradio_strings.dart';
import 'package:stradio_app/models/experiment_models.dart';
import 'package:stradio_app/screens/stradio/post_run_summary_screen.dart';
import 'package:stradio_app/services/posthog_service.dart';
import 'package:stradio_app/services/preferences_service.dart';
import 'package:stradio_app/services/recording_repository.dart';
import 'package:stradio_app/widgets/glass_action_track.dart';
import 'package:stradio_app/widgets/motion/bending_slider.dart';
import 'package:stradio_app/widgets/motion/edge_light.dart';
import 'package:stradio_app/widgets/motion/glass_lens.dart';
import 'package:stradio_app/widgets/motion/motion.dart';
import 'package:stradio_app/widgets/motion/reveal_route.dart';
import 'package:stradio_app/widgets/motion/rolling_number.dart';
import 'package:stradio_app/widgets/share/cadence_summary_scene.dart';
import 'package:stradio_app/widgets/share/share_card_view.dart';

const _metrics = RunSummaryMetrics(
  totalSteps: 4820,
  activeDurationSeconds: 1960,
  liveCadenceSpm: 156,
  averageCadenceSpm: 156,
  distanceKm: 5.42,
  speedKmh: 9.9,
  targetBpm: 156,
  rhythmScorePercent: 98,
  cadenceBucketsSpm: [118, 132, 141, 146, 160, 164, 154, 150, 158, 145],
);

Widget _page(Widget child, {bool still = false, double textScale = 1}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(390, 844),
          disableAnimations: still,
          textScaler: TextScaler.linear(textScale),
        ),
        child: Scaffold(
          body: Center(child: SizedBox(width: 350, child: child)),
        ),
      ),
    );

/// Shows [build] with a value the test can change.
Future<void Function(T)> _pumpWith<T>(
  WidgetTester tester,
  T first,
  Widget Function(T value, void Function(T) set) build, {
  bool still = false,
  double textScale = 1,
}) async {
  var value = first;
  late StateSetter update;
  void set(T next) => update(() => value = next);
  await tester.pumpWidget(
    _page(
      StatefulBuilder(
        builder: (_, setState) {
          update = setState;
          return build(value, set);
        },
      ),
      still: still,
      textScale: textScale,
    ),
  );
  return set;
}

void main() {
  group('Run summary', () {
    Widget summary({
      RunSummaryMetrics metrics = _metrics,
      List<DetectionEvent> detections = const [],
      AppLanguage language = AppLanguage.en,
    }) => PostRunSummaryScreen(
      recording: SavedRecording(
        recordingId: 'R1',
        createdAt: DateTime(2026, 12, 26, 7, 15),
        config: const ExperimentConfig(
          participantId: 'x',
          activity: Activity.jogging,
          phonePlacement: PhonePlacement.hand,
          placementDetail: '',
          trialNumber: 1,
        ),
        samples: const [],
        liveStepCount: metrics.totalSteps,
        replayDetections: const {},
      ),
      metrics: metrics,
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
      detections: detections,
      language: language,
    );

    testWidgets('a wrong distance can be corrected and is remembered', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await StradioPreferencesService.saveStrideCalibration(
        StrideCalibration.none,
      );
      // 1,500 steps at 125 spm for 12 minutes: 6 km/h on a treadmill, 1.2 km.
      final steps = [
        for (var i = 0; i < 1500; i++)
          DetectionEvent(
            detectionId: i,
            sampleIndex: i,
            peakTimestampNs: i * 480000000,
            outputTimestampNs: i * 480000000 + 10000000,
            thresholdMps2: 11,
          ),
      ];
      final before = RunMetricsCalculator.computeSummary(
        detections: steps,
        samples: const [],
        activity: Activity.jogging,
        activeDurationSeconds: 720,
        targetBpm: 125,
      );
      expect(before.distanceKm, closeTo(1.2, 0.05));

      await tester.pumpWidget(
        MaterialApp(
          home: summary(
            metrics: before,
            detections: steps,
            language: AppLanguage.id,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> enter(String km) async {
        await tester.enterText(
          find.byKey(const Key('correct_distance_field')),
          km,
        );
        await tester.tap(find.byKey(const Key('correct_distance_save_button')));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(const Key('correct_distance_button')));
      await tester.pumpAndSettle();
      await enter('12,5');
      expect(find.textContaining('tidak cocok'), findsOneWidget);
      await enter('1,25');
      expect(find.byKey(const Key('correct_distance_dialog')), findsNothing);
      final page = tester.widget<ShareCardView>(
        find.byKey(const Key('cadence_summary_page')),
      );
      expect(page.data.distance, '1.25');
      expect(page.data.pace, '9:36');
      final own = StradioPreferencesService.loadStrideCalibration();
      expect(own.walk, isNotNull);
      expect(own.run, isNull);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await StradioPreferencesService.saveStrideCalibration(
        StrideCalibration.none,
      );
    });

    ShareCardScene scene(WidgetTester tester) => tester
        .widget<ShareCardView>(find.byKey(const Key('cadence_summary_page')))
        .scene;

    testWidgets('draws itself once and ends as the finished page', (
      tester,
    ) async {
      await tester.pumpWidget(MaterialApp(home: summary()));
      expect(scene(tester), same(cadenceSummaryStillScene));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 80));
        expect(tester.takeException(), isNull);
      }
      expect(scene(tester), same(cadenceSummaryStillScene));
      await tester.pumpAndSettle();
      expect(scene(tester), same(cadenceSummaryScene));
    });

    testWidgets('waits for the page to open', (tester) async {
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(navigatorKey: navigator, home: const SizedBox()),
      );
      navigator.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => summary()),
      );
      await tester.pumpAndSettle();
      expect(scene(tester), same(cadenceSummaryScene));
    });

    testWidgets('a tap shows everything at once', (tester) async {
      await tester.pumpWidget(MaterialApp(home: summary()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(const Offset(400, 100));
      await tester.pump();
      expect(scene(tester), same(cadenceSummaryScene));
    });

    testWidgets('buttons work while it draws itself', (tester) async {
      await tester.pumpWidget(MaterialApp(home: summary()));
      await tester.pump(const Duration(milliseconds: 100));
      final share = find.byKey(const Key('export_ig_story_button'));
      await tester.ensureVisible(share);
      await tester.tap(share);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('share_rhythm_primary_button')),
        findsOneWidget,
      );
    });

    testWidgets('stands still for less motion and for a run without steps', (
      tester,
    ) async {
      await tester.pumpWidget(_page(summary(), still: true));
      expect(scene(tester), same(cadenceSummaryScene));
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        MaterialApp(
          home: summary(
            metrics: const RunSummaryMetrics(
              totalSteps: 0,
              activeDurationSeconds: 3,
              liveCadenceSpm: 0,
              averageCadenceSpm: 0,
              distanceKm: 0,
              speedKmh: 0,
              targetBpm: 156,
              rhythmScorePercent: 0,
              cadenceBucketsSpm: [],
            ),
          ),
        ),
      );
      expect(scene(tester), same(cadenceSummaryScene));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('Digits roll to any new number, also when interrupted', (
    tester,
  ) async {
    final set = await _pumpWith<String>(
      tester,
      '153',
      (value, _) => RollingNumber(
        value,
        style: const TextStyle(fontSize: 38),
        delay: const Duration(milliseconds: 100),
      ),
    );
    for (final next in ['168', '99', '100', '--', '88% Lock', '7']) {
      set(next);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 170));
      expect(find.text(next), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text('7')).style!.color, isNull);
  });

  group('Swipe to start', () {
    late List<Offset> starts;
    setUp(() => starts = []);

    Future<void Function(bool)> pump(
      WidgetTester tester, {
      bool still = false,
    }) => _pumpWith<bool>(
      tester,
      false,
      (invite, _) => SwipeToConfirm(
        label: 'Swipe to start',
        invite: invite,
        onConfirmed: (from) async => starts.add(from),
      ),
      still: still,
    );
    final track = find.byType(SwipeToConfirm);
    // Finds the thumb by its arrow; the bright one lies on top of it.
    double thumb(WidgetTester tester) =>
        tester.getCenter(find.byIcon(Icons.arrow_forward_rounded).first).dx;

    testWidgets('a tap only lets the thumb hop', (tester) async {
      await pump(tester);
      expect(tester.getSize(find.byType(GlassActionTrack)).width, 350);
      final rest = thumb(tester);
      await tester.tap(track);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(thumb(tester), greaterThan(rest + 8));
      await tester.pumpAndSettle();
      expect(thumb(tester), closeTo(rest, 0.5));
      expect(starts, isEmpty);
    });

    testWidgets('needs 58 percent, or a flick', (tester) async {
      await pump(tester);
      const travel = 350 - 56;
      Future<void> dragTo(double part) async {
        final finger = await tester.startGesture(
          tester.getTopLeft(track) + const Offset(28, 28),
        );
        // The first 20 pixels only tell a drag from a tap.
        await finger.moveBy(const Offset(20, 0));
        await finger.moveBy(Offset(travel * part, 0));
        await tester.pump(const Duration(milliseconds: 300));
        await finger.up();
        await tester.pumpAndSettle();
      }

      await dragTo(0.40);
      expect(starts, isEmpty);
      await dragTo(0.66);
      expect(starts, hasLength(1));
      // The run screen opens out of the middle of the thumb.
      final end = tester.getTopRight(track);
      expect(
        starts.single,
        offsetMoreOrLessEquals(end + const Offset(-28, 28)),
      );
      await tester.fling(track, const Offset(110, 0), 2000);
      await tester.pumpAndSettle();
      expect(starts, hasLength(2));
    });

    testWidgets('a touch ends the opening light', (tester) async {
      final invite = await pump(tester);
      invite(true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ShaderMask), findsOneWidget);
      final finger = await tester.startGesture(tester.getCenter(track));
      await tester.pump();
      expect(find.byType(ShaderMask), findsNothing);
      await finger.cancel();
      await tester.pumpAndSettle();
      expect(starts, isEmpty);
    });

    testWidgets('works without motion', (tester) async {
      final invite = await pump(tester, still: true);
      invite(true);
      await tester.pump();
      expect(find.byType(ShaderMask), findsNothing);
      await tester.tap(track);
      await tester.pump();
      await tester.drag(track, const Offset(320, 0));
      await tester.pump();
      await tester.pumpAndSettle();
      expect(starts, hasLength(1));
    });
  });

  group('Pace slider', () {
    Future<double Function()> pump(
      WidgetTester tester, {
      bool still = false,
      double textScale = 1,
    }) async {
      var now = 360.0;
      await _pumpWith<double>(
        tester,
        now,
        (value, set) => BendingSlider(
          value: value,
          min: 210,
          max: 900,
          divisions: 138,
          tickEvery: 15,
          sweetSpot: 390,
          color: Colors.purple,
          format: (v) => '${v.round()} s',
          onChanged: (v) {
            now = v;
            set(v);
          },
        ),
        still: still,
        textScale: textScale,
      );
      return () => now;
    }

    testWidgets('reaches both ends and every step between', (tester) async {
      final value = await pump(tester);
      await tester.drag(find.byType(BendingSlider), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(value(), 210);
      await tester.timedDrag(
        find.byType(BendingSlider),
        const Offset(600, 0),
        const Duration(milliseconds: 500),
      );
      await tester.pumpAndSettle();
      expect(value(), 900);
      expect(tester.takeException(), isNull);
    });

    testWidgets('can be used with a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      final value = await pump(tester, textScale: 2);
      tester.semantics.increase(find.semantics.byValue('360 s'));
      await tester.pumpAndSettle();
      expect(value(), greaterThan(360));
      handle.dispose();
    });

    testWidgets('works without motion', (tester) async {
      final value = await pump(tester, still: true);
      await tester.tapAt(
        tester.getTopRight(find.byType(BendingSlider)) + const Offset(-20, 60),
      );
      await tester.pump();
      expect(value(), 900);
    });
  });

  testWidgets('The glass lens follows quick changes', (tester) async {
    final set = await _pumpWith<int>(
      tester,
      0,
      (selected, set) => GlassLensRow(
        selected: selected,
        children: [
          for (var i = 0; i < 3; i++)
            GlassLensChoice(
              label: 'Design $i',
              selected: selected == i,
              height: 40,
              padding: 12,
              onTap: () => set(i),
            ),
        ],
      ),
    );
    await tester.tap(find.text('Design 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    set(1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    set(0);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('The glass switch can be tapped, dragged and read out', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    var on = true;
    await _pumpWith<bool>(
      tester,
      on,
      (value, set) => Center(
        child: GlassSwitch(
          value: value,
          label: 'Statistics',
          onWord: 'On',
          offWord: 'Off',
          onChanged: (v) {
            on = v;
            set(v);
          },
        ),
      ),
    );
    final glass = find.byType(GlassSwitch);
    expect(
      tester.getSemantics(glass),
      isSemantics(label: 'Statistics', isToggled: true, hasTapAction: true),
    );
    await tester.tap(glass);
    await tester.pumpAndSettle();
    expect(on, isFalse);
    await tester.drag(glass, const Offset(60, 0));
    await tester.pumpAndSettle();
    expect(on, isTrue);
    // A small push that comes back changes nothing.
    await tester.timedDrag(
      glass,
      const Offset(-22, 0),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(on, isTrue);
    handle.dispose();
  });

  testWidgets('Messages open their own space and close it again', (
    tester,
  ) async {
    for (final still in [false, true]) {
      final set = await _pumpWith<String?>(
        tester,
        null,
        (text, _) => UnfoldingSpace(
          child: text == null
              ? null
              : SizedBox(key: ValueKey(text), height: 40, child: Text(text)),
        ),
        still: still,
      );
      double height() => tester.getSize(find.byType(UnfoldingSpace)).height;
      expect(height(), 0);
      set('Saved');
      await tester.pump();
      if (!still) {
        await tester.pump(const Duration(milliseconds: 60));
        expect(height(), inExclusiveRange(0, 40));
      }
      await tester.pumpAndSettle();
      expect(height(), 40);
      set('Could not save');
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsNothing);
      set(null);
      await tester.pumpAndSettle();
      expect(height(), 0);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('The swipe track gives way softly at its ends', (tester) async {
    await _pumpWith<bool>(
      tester,
      false,
      (_, _) => SwipeToConfirm(label: 'Swipe', onConfirmed: (_) async {}),
    );
    final arrow = find.byIcon(Icons.arrow_forward_rounded).first;
    final rest = tester.getCenter(arrow).dx;
    final finger = await tester.startGesture(tester.getCenter(arrow));
    await finger.moveBy(const Offset(-20, 0));
    await finger.moveBy(const Offset(-60, 0));
    await tester.pump();
    final pulled = rest - tester.getCenter(arrow).dx;
    expect(pulled, inExclusiveRange(4, 40));
    await finger.up();
    await tester.pumpAndSettle();
    expect(tester.getCenter(arrow).dx, closeTo(rest, 0.5));
  });

  testWidgets('A page closes into the button it came from', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const Text('Home')),
    );
    navigator.currentState!.push(
      RevealPageRoute<void>(
        origin: const Offset(300, 500),
        builder: (_) => const Text('Run'),
      ),
    );
    await tester.pumpAndSettle();
    double opacity() => tester
        .widget<Opacity>(
          find.ancestor(of: find.text('Run'), matching: find.byType(Opacity)),
        )
        .opacity;

    // With another page leaving on top, it only fades.
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text('Summary')),
    );
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(opacity(), 1);
    await tester.pumpAndSettle();
    expect(find.text('Run'), findsNothing);
  });

  testWidgets('The edge light rests when the work is done', (tester) async {
    final set = await _pumpWith<bool>(
      tester,
      true,
      (busy, _) => EdgeLight(running: busy, child: const SizedBox(height: 48)),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(tester.hasRunningAnimations, isTrue);
    set(false);
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('A page grows out of the button and stays usable', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const Text('Home')),
    );
    navigator.currentState!.push(
      RevealPageRoute<void>(
        origin: const Offset(340, 560),
        builder: (_) => GestureDetector(
          onTap: () => taps++,
          child: const ColoredBox(color: Colors.white, child: Text('Run')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    expect(taps, 1);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('Run'), findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });
}
