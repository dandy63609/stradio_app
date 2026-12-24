import 'package:flutter_test/flutter_test.dart';
import 'package:stradio_app/evaluation/run_metrics_calculator.dart';
import 'package:stradio_app/models/experiment_models.dart';

List<DetectionEvent> _stepsAt(
  double spm, {
  required int count,
  int startNs = 0,
}) {
  final intervalNs = (60e9 / spm).round();
  return [
    for (var i = 0; i < count; i++)
      DetectionEvent(
        detectionId: i,
        sampleIndex: i,
        peakTimestampNs: startNs + i * intervalNs,
        outputTimestampNs: startNs + i * intervalNs + 10000000,
        thresholdMps2: 11.0,
      ),
  ];
}

void main() {
  group('RunMetricsCalculator', () {
    test('handles empty inputs and zero durations safely', () {
      expect(
        RunMetricsCalculator.estimateDistanceKm(
          steps: 0,
          activity: Activity.walking,
        ),
        0.0,
      );
      expect(
        RunMetricsCalculator.estimateSpeedKmh(
          distanceKm: 0.5,
          activeDurationSeconds: 0,
        ),
        0.0,
      );
      expect(
        RunMetricsCalculator.averageCadenceSpm(
          totalSteps: 100,
          activeDurationSeconds: 0,
        ),
        0.0,
      );
      expect(
        RunMetricsCalculator.calculateRhythmScore(actualSpm: 0, targetBpm: 165),
        0.0,
      );
      expect(
        RunMetricsCalculator.buildCadenceBuckets(
          detections: const [],
          startTimestampNs: null,
          endTimestampNs: null,
        ),
        isEmpty,
      );
    });

    test('computes accurate distance, speed, cadence, and rhythm score', () {
      final distanceWalk = RunMetricsCalculator.estimateDistanceKm(
        steps: 100,
        activity: Activity.walking,
      );
      expect(distanceWalk, closeTo(0.074, 1e-6));

      final distanceJog = RunMetricsCalculator.estimateDistanceKm(
        steps: 1000,
        activity: Activity.jogging,
      );
      expect(distanceJog, closeTo(0.95, 1e-6));

      // 0.95 km in 300 seconds (5 minutes) -> 11.4 km/h
      final speed = RunMetricsCalculator.estimateSpeedKmh(
        distanceKm: distanceJog,
        activeDurationSeconds: 300,
      );
      expect(speed, closeTo(11.4, 1e-4));

      // 165 steps in 60 seconds -> 165 SPM -> 100% Rhythm Score against 165 BPM
      final spm = RunMetricsCalculator.averageCadenceSpm(
        totalSteps: 165,
        activeDurationSeconds: 60,
      );
      expect(spm, closeTo(165.0, 1e-4));

      final perfectRhythm = RunMetricsCalculator.calculateRhythmScore(
        actualSpm: spm,
        targetBpm: 165,
      );
      expect(perfectRhythm, closeTo(100.0, 1e-4));

      // 158.4 SPM vs 165 BPM -> 4% deviation -> 96% Rhythm Score
      final nearRhythm = RunMetricsCalculator.calculateRhythmScore(
        actualSpm: 158.4,
        targetBpm: 165,
      );
      expect(nearRhythm, closeTo(96.0, 1e-2));
    });

    test('computes rolling cadence and time-bucketed consistency series', () {
      // 20 detections spaced 500ms apart (120 SPM)
      final detections = <DetectionEvent>[
        for (var i = 0; i < 20; i++)
          DetectionEvent(
            detectionId: i,
            sampleIndex: i * 50,
            peakTimestampNs: (i + 1) * 500000000,
            outputTimestampNs: (i + 1) * 500000000 + 10000000,
            thresholdMps2: 10.5,
          ),
      ];

      final liveSpm = RunMetricsCalculator.rollingCadenceSpm(
        detections: detections,
        currentTimestampNs: 10000000000,
      );
      expect(liveSpm, closeTo(120.0, 1e-2));

      final buckets = RunMetricsCalculator.buildCadenceBuckets(
        detections: detections,
        startTimestampNs: 0,
        endTimestampNs: 10000000000,
        bucketCount: 4,
      );
      expect(buckets.length, 4);
      for (final b in buckets) {
        expect(b, greaterThan(0));
      }
    });

    test('analyzes 100 Hz sensor health and detects dropped sample intervals', () {
      // 100 samples at exact 10ms (10,000,000 ns) intervals -> 100 Hz, 0 drops
      final cleanSamples = <SensorSample>[
        for (var i = 0; i < 100; i++)
          SensorSample(
            recordingId: 'REC_TEST',
            sampleIndex: i,
            timestampNs: i * 10000000,
            axMps2: 0.1,
            ayMps2: 0.2,
            azMps2: 9.8,
          ),
      ];

      final cleanHealth = RunMetricsCalculator.analyzeSensorHealth(
        samples: cleanSamples,
        requestedRateHz: 100.0,
      );
      expect(cleanHealth.sampleCount, 100);
      expect(cleanHealth.sampleDrops, 0);
      expect(cleanHealth.effectiveRateHz, closeTo(100.0, 0.5));
      expect(cleanHealth.isHealthy, isTrue);

      // Introduce a 50ms gap (4 missed samples at 100Hz)
      final gappedSamples = <SensorSample>[
        ...cleanSamples.take(50),
        SensorSample(
          recordingId: 'REC_TEST',
          sampleIndex: 50,
          timestampNs: 49 * 10000000 + 50000000,
          axMps2: 0.1,
          ayMps2: 0.2,
          azMps2: 9.8,
        ),
      ];

      final gappedHealth = RunMetricsCalculator.analyzeSensorHealth(
        samples: gappedSamples,
        requestedRateHz: 100.0,
      );
      expect(gappedHealth.sampleDrops, greaterThanOrEqualTo(3));
      expect(gappedHealth.isHealthy, isFalse);
    });

    test('estimates realistic live walking (10-11 /km) and running pace from rolling cadence', () {
      // Normal walking at ~108 SPM (~5.5-5.8 km/h -> ~10:20-10:55 /km)
      final walkSpeed = RunMetricsCalculator.estimateLiveSpeedKmh(
        liveCadenceSpm: 108.0,
        activity: Activity.walking,
      );
      final walkSecPerKm = 3600.0 / walkSpeed;
      expect(walkSecPerKm, inInclusiveRange(600.0, 660.0));

      // Jogging at 165 SPM (~11-12.5 km/h -> ~4:48-5:27 /km)
      final runSpeed = RunMetricsCalculator.estimateLiveSpeedKmh(
        liveCadenceSpm: 165.0,
        activity: Activity.jogging,
      );
      final runSecPerKm = 3600.0 / runSpeed;
      expect(runSecPerKm, inInclusiveRange(280.0, 340.0));
    });

    test(
      'summary distance uses running strides even when activity is walking',
      () {
        final detections = _stepsAt(165, count: 1650);
        final summary = RunMetricsCalculator.computeSummary(
          detections: detections,
          samples: const [],
          activity: Activity.walking,
          activeDurationSeconds: 600,
        );
        final summarySecPerKm = 600 / summary.distanceKm;
        final livePaceSecPerKm =
            3600 /
            RunMetricsCalculator.estimateLiveSpeedKmh(
              liveCadenceSpm: 165,
              activity: Activity.walking,
            );
        expect(summarySecPerKm, closeTo(livePaceSecPerKm, 2.0));
      },
    );

    test('mixed walk/run distance sizes each segment by its own cadence', () {
      final walk = _stepsAt(108, count: 540);
      final run = _stepsAt(
        165,
        count: 825,
        startNs: walk.last.peakTimestampNs + 10000000000,
      );
      double km(List<DetectionEvent> steps) =>
          RunMetricsCalculator.estimateRunDistanceKm(
            detections: steps,
            totalSteps: steps.length,
            activity: Activity.walking,
          );
      expect(km([...walk, ...run]), closeTo(km(walk) + km(run), 1e-9));
      expect(km(run) / run.length, greaterThan(km(walk) / walk.length));
    });

    test(
      'recovered session with only recent steps scales to the full count',
      () {
        final recent = _stepsAt(165, count: 60);
        final km = RunMetricsCalculator.estimateRunDistanceKm(
          detections: recent,
          totalSteps: 600,
          activity: Activity.walking,
        );
        expect(km, closeTo(0.70, 0.02));
      },
    );

    test('rollingCadenceSpm drops to 0.0 promptly when runner stops and decays on slowdown', () {
      // 10 jogging steps spaced 375ms apart (160 SPM), ending at t = 3.75s
      final detections = <DetectionEvent>[
        for (var i = 0; i < 10; i++)
          DetectionEvent(
            detectionId: i,
            sampleIndex: i * 37,
            peakTimestampNs: (i + 1) * 375000000,
            outputTimestampNs: (i + 1) * 375000000 + 10000000,
            thresholdMps2: 11.0,
          ),
      ];
      final lastTs = detections.last.peakTimestampNs;

      // Active jogging right at last step -> ~160 SPM
      expect(
        RunMetricsCalculator.rollingCadenceSpm(
          detections: detections,
          currentTimestampNs: lastTs,
        ),
        closeTo(160.0, 1.0),
      );

      // 1.0s after last step (slowing down) -> decays below 160 SPM
      final slowingSpm = RunMetricsCalculator.rollingCadenceSpm(
        detections: detections,
        currentTimestampNs: lastTs + 1000000000,
      );
      expect(slowingSpm, lessThan(150.0));
      expect(slowingSpm, greaterThan(0.0));

      // 2.5s after last step (stopped) -> drops to 0.0 (not stuck at 160 SPM!)
      expect(
        RunMetricsCalculator.rollingCadenceSpm(
          detections: detections,
          currentTimestampNs: lastTs + 2500000000,
        ),
        0.0,
      );
    });

    group('splits', () {
      List<RunSplit> splitsOf(
        List<DetectionEvent> steps, {
        required double seconds,
        int? totalSteps,
      }) => RunMetricsCalculator.computeSplits(
        detections: steps,
        totalSteps: totalSteps ?? steps.length,
        activity: Activity.jogging,
        activeDurationSeconds: seconds,
      );

      test('a steady run gives equal kilometres that match its pace', () {
        final steps = _stepsAt(160, count: 4500);
        final seconds = steps.last.peakTimestampNs / 1e9;
        final distance = RunMetricsCalculator.estimateRunDistanceKm(
          detections: steps,
          totalSteps: steps.length,
          activity: Activity.jogging,
        );
        final splits = splitsOf(steps, seconds: seconds);

        expect(splits, hasLength(distance.floor()));
        for (final split in splits) {
          expect(split.lengthKm, 1);
          expect(split.secondsPerKm, closeTo(seconds / distance, 1));
          expect(split.cadenceSpm, closeTo(160, 1));
          expect(split.quarterPaces, hasLength(4));
          expect(
            split.quarterPaces.reduce((a, b) => a + b) / 4,
            closeTo(split.secondsPerKm, 0.01),
          );
        }
      });

      test('a pause does not make a split slower', () {
        final first = _stepsAt(160, count: 2400);
        final pauseNs = 600 * 1000000000;
        final second = _stepsAt(
          160,
          count: 2400,
          startNs: first.last.peakTimestampNs + pauseNs,
        );
        final running =
            (first.last.peakTimestampNs +
                second.last.peakTimestampNs -
                second.first.peakTimestampNs) /
            1e9;
        final splits = splitsOf([...first, ...second], seconds: running);
        final paces = splits.map((s) => s.secondsPerKm);
        for (final pace in paces) {
          expect(pace, closeTo(paces.first, 3));
        }
      });

      test('short runs get shorter splits, long runs fit on a card', () {
        final steps = _stepsAt(160, count: 400);
        final splits = splitsOf(steps, seconds: 150);
        expect(splits.first.lengthKm, 0.1);
        for (final km in [0.3, 1.0, 5.0, 10.9, 21.1, 42.2, 100.0]) {
          final rows = km ~/ RunMetricsCalculator.splitLengthKm(km);
          expect(rows, inInclusiveRange(2, 21), reason: '$km km');
        }
      });

      test('a recovered run without all its steps has no splits', () {
        final steps = _stepsAt(160, count: 60);
        expect(splitsOf(steps, seconds: 900, totalSteps: 2400), isEmpty);
        expect(splitsOf(const [], seconds: 0), isEmpty);
      });
    });
  });
}
