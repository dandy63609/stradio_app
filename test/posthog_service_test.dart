import 'package:flutter_test/flutter_test.dart';
import 'package:stradio_app/evaluation/run_metrics_calculator.dart';
import 'package:stradio_app/models/experiment_models.dart';
import 'package:stradio_app/services/posthog_service.dart';

void main() {
  group('PostHogTelemetryService', () {
    test('defaults to enabled=true and omits client IP (\$ip: null), and respects opt-out', () async {
      final sentPayloads = <Map<String, Object?>>[];
      final service = PostHogTelemetryService(
        apiKey: 'phc_live_key',
        transport: (uri, payload) async {
          sentPayloads.add(payload);
          return 200;
        },
      );

      expect(service.enabled, isTrue);
      await service.captureAppOpened(
        distinctId: 'P01',
        developerOverlayEnabled: false,
      );
      expect(sentPayloads, hasLength(1));
      expect(service.deliveredCount, 1);
      final props = sentPayloads.first['properties'] as Map<String, Object?>;
      expect(props.containsKey(r'$ip'), isTrue);
      expect(props[r'$ip'], isNull);

      service.setEnabled(false);
      await service.captureAppOpened(
        distinctId: 'P01',
        developerOverlayEnabled: false,
      );
      expect(sentPayloads, hasLength(1));
      expect(service.queuedCount, 1);
    });

    test('queues events locally when API key is empty and flushes on configure', () async {
      final sentPayloads = <Map<String, Object?>>[];
      final service = PostHogTelemetryService(
        apiKey: '',
        host: 'https://us.i.posthog.com',
        enabled: true,
        transport: (uri, payload) async {
          expect(uri.toString(), 'https://us.i.posthog.com/capture/');
          sentPayloads.add(payload);
          return 200;
        },
      );

      expect(service.isConfigured, isFalse);
      await service.captureAppOpened(
        distinctId: 'P01',
        developerOverlayEnabled: false,
      );
      expect(service.queuedCount, 1);
      expect(service.deliveredCount, 0);
      expect(sentPayloads, isEmpty);

      // Configure key at runtime -> automatically flushes queued events
      await service.configure(apiKey: 'phc_test_key_123');
      expect(service.isConfigured, isTrue);
      expect(service.queuedCount, 0);
      expect(service.deliveredCount, 1);
      expect(sentPayloads.length, 1);
      expect(sentPayloads.first['api_key'], 'phc_test_key_123');
      expect(sentPayloads.first['event'], 'stradio_app_opened');
    });

    test('dispatches run_completed and 4 algorithm_benchmark_evaluated events', () async {
      final sentPayloads = <Map<String, Object?>>[];
      final service = PostHogTelemetryService(
        apiKey: 'phc_live_key',
        enabled: true,
        transport: (uri, payload) async {
          sentPayloads.add(payload);
          return 200;
        },
      );

      const config = ExperimentConfig(
        participantId: 'P02',
        activity: Activity.jogging,
        phonePlacement: PhonePlacement.pocket,
        placementDetail: 'Front-right pocket',
        trialNumber: 3,
        targetSteps: 100,
      );

      final fakeEvents = [
        for (var i = 0; i < 98; i++)
          DetectionEvent(
            detectionId: i,
            sampleIndex: i * 30,
            peakTimestampNs: i * 350000000,
            outputTimestampNs: i * 350000000 + 10000000,
            thresholdMps2: 11.2,
          ),
      ];

      final recording = SavedRecording(
        recordingId: 'REC_20261106_001',
        createdAt: DateTime.utc(2026, 11, 6),
        config: config,
        samples: const [],
        liveStepCount: 98,
        replayDetections: {
          ThresholdAlgorithm.adaptiveMidpoint: fakeEvents,
          ThresholdAlgorithm.meanStd: fakeEvents,
        },
        replayVariantDetections: {
          AlgorithmVariant.a1MidpointRaw: fakeEvents,
          AlgorithmVariant.a2MidpointLinear: fakeEvents,
          AlgorithmVariant.b1MeanSdRaw: fakeEvents,
          AlgorithmVariant.b2MeanSdLinear: fakeEvents,
        },
      );

      const metrics = RunSummaryMetrics(
        totalSteps: 98,
        activeDurationSeconds: 36.0,
        liveCadenceSpm: 163.3,
        averageCadenceSpm: 163.3,
        distanceKm: 0.093,
        speedKmh: 9.3,
        targetBpm: 165,
        rhythmScorePercent: 99.0,
        cadenceBucketsSpm: [162, 164, 163, 164],
      );

      const health = SensorHealthReport(
        sampleCount: 3600,
        requestedRateHz: 100,
        effectiveRateHz: 100,
        sampleDrops: 0,
        latestTimestampNs: 36000000000,
      );

      final records = await service.captureWorkoutAndBenchmarks(
        recording: recording,
        metrics: metrics,
        health: health,
        soundPackCode: 'BREAKBEAT_FVNKY',
      );

      // 1 run_completed + 4 algorithm_benchmark_evaluated (A1, A2, B1, B2)
      expect(records.length, 5);
      expect(sentPayloads.length, 5);
      expect(sentPayloads.first['event'], 'run_completed');
      expect(
        (sentPayloads.first['properties']
            as Map<String, Object?>)['sfx_pack_selected'],
        'BREAKBEAT_FVNKY',
      );

      final benchmarkVariants = sentPayloads
          .skip(1)
          .map((p) => (p['properties'] as Map<String, Object?>)['variant_code'])
          .toList();
      expect(benchmarkVariants, ['A1', 'A2', 'B1', 'B2']);
    });

    test('normal run without replay sends no benchmark or ground-truth data', () async {
      final sentPayloads = <Map<String, Object?>>[];
      final service = PostHogTelemetryService(
        apiKey: 'phc_live_key',
        installId: 'install-a',
        transport: (uri, payload) async {
          sentPayloads.add(payload);
          return 200;
        },
      );

      await service.captureWorkoutAndBenchmarks(
        recording: SavedRecording(
          recordingId: 'REC_20261223_001',
          createdAt: DateTime.utc(2026, 12, 23),
          config: const ExperimentConfig(
            participantId: 'Runner',
            activity: Activity.walking,
            phonePlacement: PhonePlacement.hand,
            placementDetail: 'Right hand',
            trialNumber: 1,
          ),
          samples: const [],
          liveStepCount: 1650,
          replayDetections: const {},
          includeRawSamples: false,
        ),
        metrics: const RunSummaryMetrics(
          totalSteps: 1650,
          activeDurationSeconds: 600,
          liveCadenceSpm: 165,
          averageCadenceSpm: 165,
          distanceKm: 1.94,
          speedKmh: 11.6,
          targetBpm: 165,
          rhythmScorePercent: 100,
          cadenceBucketsSpm: [165],
        ),
        health: const SensorHealthReport(
          sampleCount: 300,
          requestedRateHz: 100,
          effectiveRateHz: 100,
          sampleDrops: 0,
          latestTimestampNs: 3000000000,
        ),
      );

      expect(sentPayloads, hasLength(1));
      expect(sentPayloads.first['event'], 'run_completed');
      expect(sentPayloads.first['distinct_id'], 'install-a');
      final props = sentPayloads.first['properties'] as Map<String, Object?>;
      expect(props['distinct_id'], 'install-a');
      expect(props['total_steps'], 1650);
      expect(props.containsKey('ground_truth_steps'), isFalse);
      expect(props.containsKey('live_matches_replay'), isFalse);
    });

    test('includes sfx_pack_selected in run_started and fails silently offline', () async {
      final sentPayloads = <Map<String, Object?>>[];
      final service = PostHogTelemetryService(
        apiKey: 'phc_live_key',
        enabled: true,
        transport: (uri, payload) async {
          sentPayloads.add(payload);
          return 200;
        },
      );

      const config = ExperimentConfig(
        participantId: 'P03',
        activity: Activity.jogging,
        phonePlacement: PhonePlacement.hand,
        placementDetail: 'Right hand',
        trialNumber: 1,
        targetSteps: 100,
      );

      await service.captureRunStarted(
        recordingId: 'REC_002',
        config: config,
        targetBpm: 160,
        soundPackCode: 'LARI_NGACIR',
      );

      expect(sentPayloads, hasLength(1));
      expect(sentPayloads.first['event'], 'run_started');
      expect(
        (sentPayloads.first['properties']
            as Map<String, Object?>)['sfx_pack_selected'],
        'LARI_NGACIR',
      );

      final offlineService = PostHogTelemetryService(
        apiKey: 'phc_live_key',
        enabled: true,
        transport: (uri, payload) async => throw Exception('No internet'),
      );
      final record = await offlineService.captureRunStarted(
        recordingId: 'REC_003',
        config: config,
        targetBpm: 160,
        soundPackCode: 'SQUID',
      );
      expect(record.delivered, isFalse);
      expect(offlineService.lastError, contains('No internet'));
    });
  });
}

