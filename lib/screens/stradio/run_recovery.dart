import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../algorithms/step_detector.dart';
import '../../evaluation/run_metrics_calculator.dart';
import '../../l10n/stradio_strings.dart';
import '../../models/experiment_models.dart';
import '../../models/sound_pack.dart';
import '../../services/phone_settings.dart';
import '../../services/posthog_service.dart';
import '../../services/preferences_service.dart';
import '../../services/recording_repository.dart';
import '../../theme/stradio_theme.dart';
import 'post_run_summary_screen.dart';

typedef _ReplayInput = ({
  List<SensorSample> samples,
  AlgorithmParameters parameters,
});

Map<AlgorithmVariant, List<DetectionEvent>> _replay(_ReplayInput input) =>
    StepDetector.replayAllFour(input.samples, input.parameters);

/// Runs all four step algorithms over [samples], in the background when long.
Future<Map<AlgorithmVariant, List<DetectionEvent>>> replayAllFour(
  List<SensorSample> samples,
  AlgorithmParameters parameters,
) async {
  if (samples.isEmpty) return const {};
  final input = (samples: samples, parameters: parameters);
  return samples.length > 500 ? compute(_replay, input) : _replay(input);
}

/// Offers to save a run that was cut off by a crash or a killed app. Does
/// nothing when there is none.
Future<void> offerRunRecovery(
  BuildContext context, {
  required RecordingStore store,
  required PostHogTelemetryService postHogService,
  required AlgorithmParameters parameters,
  required SoundPackId soundPackId,
  required AppLanguage language,
  double? userHeightCm,
}) async {
  final snapshot = await store.loadActiveSessionCache();
  if (snapshot == null ||
      (snapshot.samples.isEmpty && snapshot.liveStepCount == 0) ||
      !context.mounted) {
    return;
  }

  final review = await _askToRecover(context, snapshot, language);
  if (review != true) {
    await store.clearActiveSessionCache();
    if (context.mounted) await _offerBackgroundUse(context, language);
    return;
  }

  final hasRaw = snapshot.samples.isNotEmpty;
  final replay = await replayAllFour(snapshot.samples, parameters);
  final detections = hasRaw
      ? (replay[AlgorithmVariant.a1MidpointRaw] ?? const <DetectionEvent>[])
      : snapshot.detections;
  final stepCount = hasRaw
      ? detections.length
      : math.max(snapshot.liveStepCount, detections.length);
  final recording = SavedRecording(
    recordingId: snapshot.recordingId,
    createdAt: snapshot.createdAt,
    config: snapshot.config,
    samples: snapshot.samples,
    liveStepCount: stepCount,
    replayDetections: hasRaw
        ? {
            ThresholdAlgorithm.adaptiveMidpoint: detections,
            ThresholdAlgorithm.meanStd:
                replay[AlgorithmVariant.b1MeanSdRaw] ?? const [],
          }
        : const {},
    replayVariantDetections: replay,
    summaryDurationSeconds: snapshot.activeDurationSeconds,
    targetBpm: snapshot.targetBpm,
    includeRawSamples: hasRaw,
  );
  final metrics = RunMetricsCalculator.computeSummary(
    detections: detections,
    samples: snapshot.samples,
    activity: snapshot.config.activity,
    activeDurationSeconds: snapshot.activeDurationSeconds,
    targetBpm: snapshot.targetBpm,
    heightCm: userHeightCm,
    calibration: StradioPreferencesService.loadStrideCalibration(),
    overrideStepCount: stepCount,
  );

  if (!context.mounted) return;
  await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(
      builder: (_) => PostRunSummaryScreen(
        recording: recording,
        metrics: metrics,
        sensorHealth: RunMetricsCalculator.analyzeSensorHealth(
          samples: snapshot.samples,
        ),
        store: store,
        postHogService: postHogService,
        soundPackId: soundPackId,
        language: language,
        detections: detections,
        userHeightCm: userHeightCm,
      ),
    ),
  );
  if (context.mounted) await _offerBackgroundUse(context, language);
}

/// After a run was cut off: explains how to keep Android's battery saving away
/// from the next one. Does nothing when Stradio is already allowed to run.
Future<void> _offerBackgroundUse(
  BuildContext context,
  AppLanguage language,
) async {
  if (!await PhoneSettings.limitsBackgroundUse() || !context.mounted) return;
  final s = StradioStrings.of(language);
  final open = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: StradioColors.surfaceCard,
      title: Text(s.batteryTipTitle, style: StradioTypography.headingSmall()),
      content: Text(s.batteryTipBody, style: StradioTypography.body()),
      actions: [
        TextButton(
          key: const Key('battery_tip_later_button'),
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(s.notNowAction),
        ),
        FilledButton(
          key: const Key('battery_tip_settings_button'),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(s.openSettingsAction),
        ),
      ],
    ),
  );
  if (open == true) await PhoneSettings.open();
}

Future<bool?> _askToRecover(
  BuildContext context,
  ActiveSessionSnapshot snapshot,
  AppLanguage language,
) {
  final s = StradioStrings.of(language);
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => PopScope(
      // Going back must not throw the run away by accident.
      canPop: false,
      child: AlertDialog(
        backgroundColor: StradioColors.surfaceCard,
        title: Text(s.recoverRunTitle, style: StradioTypography.headingSmall()),
        content: Text(
          s.recoverRunBody(
            snapshot.samples.length,
            snapshot.activeDurationSeconds.round(),
            stepCount: snapshot.liveStepCount,
          ),
          style: StradioTypography.body(),
        ),
        actions: [
          TextButton(
            key: const Key('recovery_discard_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.discardAction),
          ),
          FilledButton(
            key: const Key('recovery_review_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(s.reviewAndSaveAction),
          ),
        ],
      ),
    ),
  );
}
