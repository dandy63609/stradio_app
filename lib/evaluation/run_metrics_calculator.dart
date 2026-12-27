import 'dart:collection';
import 'dart:math' as math;

import '../models/experiment_models.dart';

/// Sensor health diagnostics computed from actual recorded [SensorSample]s.
class SensorHealthReport {
  const SensorHealthReport({
    required this.sampleCount,
    required this.requestedRateHz,
    required this.effectiveRateHz,
    required this.sampleDrops,
    required this.latestTimestampNs,
  });

  final int sampleCount;
  final double requestedRateHz;
  final double effectiveRateHz;
  final int sampleDrops;
  final int latestTimestampNs;

  bool get isHealthy => sampleDrops == 0 && sampleCount > 0;
}

/// One equal part of a run, usually a kilometre.
class RunSplit {
  const RunSplit({
    required this.endKm,
    required this.lengthKm,
    required this.seconds,
    required this.steps,
    this.quarterPaces = const [],
  });

  /// Distance from the start of the run to the end of this part.
  final double endKm;
  final double lengthKm;
  final double seconds;
  final int steps;

  /// Seconds per kilometre in each quarter of this part.
  final List<double> quarterPaces;

  double get secondsPerKm => lengthKm > 0 ? seconds / lengthKm : 0;

  double get cadenceSpm =>
      seconds > 0 ? (steps * 60 / seconds).clamp(0.0, 260.0) : 0;
}

/// Complete user-facing and research metrics for an active or completed run.
class RunSummaryMetrics {
  const RunSummaryMetrics({
    required this.totalSteps,
    required this.activeDurationSeconds,
    required this.liveCadenceSpm,
    required this.averageCadenceSpm,
    required this.distanceKm,
    required this.speedKmh,
    required this.targetBpm,
    required this.rhythmScorePercent,
    required this.cadenceBucketsSpm,
    this.splits = const [],
  });

  final int totalSteps;
  final double activeDurationSeconds;
  final double liveCadenceSpm;
  final double averageCadenceSpm;
  final double distanceKm;
  final double speedKmh;
  final int targetBpm;
  final double rhythmScorePercent;

  /// Time-bucketed cadence series (in SPM) for the Post-Run consistency chart.
  final List<double> cadenceBucketsSpm;

  /// The run in equal parts. Empty when not every step is known, for example
  /// after recovering a run.
  final List<RunSplit> splits;

  String get formattedDuration {
    final totalSecs = activeDurationSeconds.round();
    final mins = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }
}

/// Accumulates distance one confirmed step at a time, sizing each stride from
/// the cadence at that moment so walking and running segments both count
/// correctly within the same run.
///
/// Shared by the live screen and the post-run summary so both always agree.
class StepDistanceEstimator {
  StepDistanceEstimator({
    required this.fallbackActivity,
    this.heightCm,
    this.calibration = StrideCalibration.none,
  });

  static const int _cadenceWindowNs = 5000000000;

  /// A longer gap means the runner stopped or paused, so cadence starts over.
  static const int _maxStepGapNs = 2000000000;

  /// Stride used only while cadence is unknown (first step after a stop).
  final Activity fallbackActivity;
  final double? heightCm;
  final StrideCalibration calibration;

  final _recentStepsNs = ListQueue<int>();
  double _walkedMeters = 0.0;
  double _ranMeters = 0.0;

  double get distanceKm => (_walkedMeters + _ranMeters) / 1000.0;

  void addStep(DetectionEvent step) {
    final ts = step.peakTimestampNs;
    if (_recentStepsNs.isNotEmpty) {
      final gapNs = ts - _recentStepsNs.last;
      if (gapNs <= 0 || gapNs > _maxStepGapNs) _recentStepsNs.clear();
    }
    _recentStepsNs.addLast(ts);
    while (_recentStepsNs.first < ts - _cadenceWindowNs) {
      _recentStepsNs.removeFirst();
    }

    double? cadenceSpm;
    if (_recentStepsNs.length >= 2) {
      final spanSeconds = (ts - _recentStepsNs.first) / 1e9;
      cadenceSpm = (_recentStepsNs.length - 1) * 60.0 / spanSeconds;
    }
    final meters = RunMetricsCalculator.strideLengthMeters(
      fallbackActivity,
      heightCm: heightCm,
      cadenceSpm: cadenceSpm,
      calibration: calibration,
    );
    final spm = cadenceSpm ?? RunMetricsCalculator._usualSpm(fallbackActivity);
    if (spm >= RunMetricsCalculator._runningSpm) {
      _ranMeters += meters;
    } else {
      _walkedMeters += meters;
    }
  }
}

/// Computes real-time and post-run athletic metrics directly from sensor samples
/// and confirmed step detections (R-17 & R-38: zero fabricated numbers).
class RunMetricsCalculator {
  const RunMetricsCalculator._();

  /// Average step length in metres at a cadence, for a height of 170 cm.
  ///
  /// Walking up to 140: 76 adults on a treadmill, mean height 171 cm
  /// (CADENCE-Adults, PMC6337834). Running from 150: between novice runners
  /// (1.00 m at 162, PMC7607923) and experienced ones outdoors (1.10 m at 165,
  /// "Individual optimal step frequency during outdoor running").
  static const _strideTable = [
    (spm: 45.0, meters: 0.30),
    (spm: 68.0, meters: 0.40),
    (spm: 84.0, meters: 0.48),
    (spm: 96.0, meters: 0.56),
    (spm: 106.0, meters: 0.63),
    (spm: 114.0, meters: 0.71),
    (spm: 121.0, meters: 0.77),
    (spm: 129.0, meters: 0.83),
    (spm: 140.0, meters: 0.86),
    (spm: 150.0, meters: 0.94),
    (spm: 162.0, meters: 1.03),
    (spm: 170.0, meters: 1.10),
    (spm: 180.0, meters: 1.18),
    (spm: 195.0, meters: 1.30),
  ];

  /// Cadence assumed while it is still unknown.
  static double _usualSpm(Activity activity) => switch (activity) {
    Activity.walking => 114.0,
    Activity.jogging => 160.0,
  };

  /// Steps at least this fast count as running.
  static const double _runningSpm = 140;

  static double _averageStride(double spm) {
    if (spm <= _strideTable.first.spm) return _strideTable.first.meters;
    for (var i = 1; i < _strideTable.length; i++) {
      final low = _strideTable[i - 1];
      final high = _strideTable[i];
      if (spm > high.spm) continue;
      final part = (spm - low.spm) / (high.spm - low.spm);
      return low.meters + part * (high.meters - low.meters);
    }
    return _strideTable.last.meters;
  }

  /// Length of one step in metres, from cadence and the runner's own
  /// [calibration], or their height while that is unknown.
  static double strideLengthMeters(
    Activity activity, {
    double? heightCm,
    double? cadenceSpm,
    StrideCalibration calibration = StrideCalibration.none,
  }) {
    final spm = cadenceSpm != null && cadenceSpm > 0
        ? cadenceSpm
        : _usualSpm(activity);
    final own = spm >= _runningSpm ? calibration.run : calibration.walk;
    return _averageStride(spm) * (own ?? (heightCm ?? 170) / 170);
  }

  /// Estimates real-time instantaneous speed (km/h) from live rolling [liveCadenceSpm]
  /// so initial stationary seconds do not distort active walking/running pace.
  static double estimateLiveSpeedKmh({
    required double liveCadenceSpm,
    required Activity activity,
    double? heightCm,
    StrideCalibration calibration = StrideCalibration.none,
    double fallbackSpeedKmh = 0.0,
  }) {
    if (liveCadenceSpm > 0) {
      final strideM = strideLengthMeters(
        activity,
        heightCm: heightCm,
        cadenceSpm: liveCadenceSpm,
        calibration: calibration,
      );
      final raw = (liveCadenceSpm * strideM * 60.0) / 1000.0;
      return raw.isFinite ? math.min(raw, 35.0) : fallbackSpeedKmh;
    }
    return fallbackSpeedKmh;
  }

  /// Default target tempo BPM for reactive rhythm matching.
  static int defaultTargetBpm(Activity activity) => switch (activity) {
    Activity.walking => 118,
    Activity.jogging => 165,
  };

  /// Distance in kilometers from confirmed step count, activity, and optional [heightCm].
  static double estimateDistanceKm({
    required int steps,
    required Activity activity,
    double? heightCm,
    StrideCalibration calibration = StrideCalibration.none,
  }) {
    if (steps <= 0) return 0.0;
    final stride = strideLengthMeters(
      activity,
      heightCm: heightCm,
      calibration: calibration,
    );
    return steps * stride / 1000.0;
  }

  /// Distance in kilometers for a whole run, sizing each stride from the cadence
  /// around it (see [StepDistanceEstimator]).
  ///
  /// When [totalSteps] exceeds [detections] (a recovered session keeps only its
  /// latest steps), the missing steps use the average stride of the known ones.
  static double estimateRunDistanceKm({
    required List<DetectionEvent> detections,
    required int totalSteps,
    required Activity activity,
    double? heightCm,
    StrideCalibration calibration = StrideCalibration.none,
  }) {
    if (totalSteps <= 0) return 0.0;
    if (detections.isEmpty) {
      return estimateDistanceKm(
        steps: totalSteps,
        activity: activity,
        heightCm: heightCm,
        calibration: calibration,
      );
    }
    final estimator = StepDistanceEstimator(
      fallbackActivity: activity,
      heightCm: heightCm,
      calibration: calibration,
    );
    detections.forEach(estimator.addStep);
    return estimator.distanceKm * totalSteps / detections.length;
  }

  /// Learns the runner's own step length from the distance a run really had.
  /// Returns null when [actualKm] cannot belong to these steps.
  ///
  /// The smaller part of a mixed run (under a fifth) keeps what was known.
  static StrideCalibration? calibrate({
    required List<DetectionEvent> detections,
    required int totalSteps,
    required double actualKm,
    required Activity activity,
    double? heightCm,
    StrideCalibration calibration = StrideCalibration.none,
  }) {
    if (detections.isEmpty || totalSteps <= 0 || actualKm <= 0) return null;
    final estimator = StepDistanceEstimator(
      fallbackActivity: activity,
      heightCm: heightCm,
      calibration: calibration,
    );
    detections.forEach(estimator.addStep);
    final actual = actualKm * 1000 * detections.length / totalSteps;
    final walked = estimator._walkedMeters;
    final ran = estimator._ranMeters;
    final total = walked + ran;
    final byHeight = (heightCm ?? 170) / 170;

    var walk = calibration.walk;
    var run = calibration.run;
    if (ran < total / 5) {
      walk = (walk ?? byHeight) * (actual - ran) / walked;
    } else if (walked < total / 5) {
      run = (run ?? byHeight) * (actual - walked) / ran;
    } else {
      walk = (walk ?? byHeight) * actual / total;
      run = (run ?? byHeight) * actual / total;
    }
    for (final own in [walk, run]) {
      if (own != null && (own < 0.5 || own > 1.8)) return null;
    }
    return StrideCalibration(walk: walk, run: run);
  }

  /// Speed in km/h from distance (km) and active elapsed duration (seconds).
  static double estimateSpeedKmh({
    required double distanceKm,
    required double activeDurationSeconds,
  }) {
    if (distanceKm <= 0 || activeDurationSeconds <= 0) return 0.0;
    final hours = activeDurationSeconds / 3600.0;
    final raw = distanceKm / hours;
    return raw.isFinite ? math.min(raw, 35.0) : 0.0;
  }

  /// Session-wide average cadence in steps per minute (SPM).
  static double averageCadenceSpm({
    required int totalSteps,
    required double activeDurationSeconds,
  }) {
    if (totalSteps <= 0 || activeDurationSeconds <= 0) return 0.0;
    final minutes = activeDurationSeconds / 60.0;
    final spm = totalSteps / minutes;
    return spm.isFinite ? math.min(spm, 260.0) : 0.0;
  }

  /// Rolling cadence (SPM) over the most recent [windowSeconds] up to
  /// [currentTimestampNs], scanning backward in O(1) window time.
  /// Decays smoothly when the runner slows down and returns `0.0` once no step
  /// has arrived for more than ~2s (preventing stale jogging SPM after stopping).
  static double rollingCadenceSpm({
    required List<DetectionEvent> detections,
    required int currentTimestampNs,
    int windowSeconds = 5,
  }) {
    if (detections.isEmpty) return 0.0;
    final windowNs = windowSeconds * 1000000000;
    final cutoffNs = currentTimestampNs - windowNs;

    var count = 0;
    int? firstTs;
    int? lastTs;
    for (var i = detections.length - 1; i >= 0; i--) {
      final ts = detections[i].peakTimestampNs;
      if (ts < cutoffNs) break;
      if (ts > currentTimestampNs) continue;
      count++;
      lastTs ??= ts;
      firstTs = ts;
    }

    if (count == 0 || lastTs == null) return 0.0;

    final silenceSinceLastSec = (currentTimestampNs - lastTs) / 1e9;
    if (count == 1) {
      if (silenceSinceLastSec > 2.0) return 0.0;
      return (1.0 / windowSeconds) * 60.0;
    }

    final spanNs = lastTs - (firstTs ?? 0);
    if (spanNs <= 0) {
      return silenceSinceLastSec > 2.0 ? 0.0 : (count / windowSeconds) * 60.0;
    }
    final intervals = count - 1;
    final avgIntervalSeconds = (spanNs / 1e9) / intervals;
    if (avgIntervalSeconds <= 0) return 0.0;

    // Runner stopped: no new step for > max(2.0s, 2.2x recent step interval).
    final stopCutoffSec = math.max(2.0, avgIntervalSeconds * 2.2);
    if (silenceSinceLastSec > stopCutoffSec) return 0.0;

    // Runner slowing down: include elapsed silence since last step so SPM decays promptly.
    final effectiveIntervalSec = silenceSinceLastSec > avgIntervalSeconds * 1.5
        ? ((currentTimestampNs - (firstTs ?? 0)) / 1e9) / count
        : avgIntervalSeconds;
    if (effectiveIntervalSec <= 0) return 0.0;
    final spm = 60.0 / effectiveIntervalSec;
    return spm.isFinite ? math.min(spm, 260.0) : 0.0;
  }

  /// Rhythm Score (0% to 100%) measuring how closely the runner's cadence
  /// matches the target soundscape tempo [targetBpm].
  static double calculateRhythmScore({
    required double actualSpm,
    required int targetBpm,
  }) {
    if (actualSpm <= 0 || targetBpm <= 0) return 0.0;
    final relativeDeviation = (actualSpm - targetBpm).abs() / targetBpm;
    final score = (1.0 - relativeDeviation) * 100.0;
    return score.clamp(0.0, 100.0);
  }

  /// When each step was taken on the run timer, in seconds from the first one.
  ///
  /// Step timestamps keep running during a pause, the run timer does not. Long
  /// gaps between steps therefore only count for the time the timer has left.
  static List<double> _timerSeconds(
    List<DetectionEvent> detections,
    double activeDurationSeconds,
  ) {
    const longGap = StepDistanceEstimator._maxStepGapNs / 1e9;
    final gaps = [
      for (var i = 1; i < detections.length; i++)
        math.max(
          0.0,
          (detections[i].peakTimestampNs - detections[i - 1].peakTimestampNs) /
              1e9,
        ),
    ];
    var moving = 0.0;
    var waiting = 0.0;
    for (final gap in gaps) {
      gap > longGap ? waiting += gap : moving += gap;
    }
    final waitingShare = waiting > 0
        ? ((activeDurationSeconds - moving) / waiting).clamp(0.0, 1.0)
        : 0.0;
    var time = 0.0;
    return [
      if (detections.isNotEmpty) 0.0,
      for (final gap in gaps) time += gap > longGap ? gap * waitingShare : gap,
    ];
  }

  /// Cadence (SPM) in [bucketCount] equal parts of the run, pauses left out,
  /// for the Cadence Flow chart.
  static List<double> buildCadenceBuckets({
    required List<DetectionEvent> detections,
    required double activeDurationSeconds,
    int bucketCount = 8,
  }) {
    if (bucketCount <= 0 || detections.length < 2) return const [];
    final times = _timerSeconds(detections, activeDurationSeconds);
    final bucketSeconds = times.last / bucketCount;
    if (bucketSeconds <= 0) return const [];

    final counts = List<int>.filled(bucketCount, 0);
    // The first step only starts the clock.
    for (final time in times.skip(1)) {
      counts[math.min((time / bucketSeconds).floor(), bucketCount - 1)]++;
    }
    return [for (final c in counts) (c * 60 / bucketSeconds).clamp(0.0, 260.0)];
  }

  /// Length of one split: a kilometre, shorter for short runs and longer when a
  /// very long run would give more rows than fit on a card.
  static double splitLengthKm(double distanceKm) {
    if (distanceKm < 0.6) return 0.1;
    if (distanceKm < 1.5) return 0.2;
    if (distanceKm < 3) return 0.5;
    if (distanceKm < 22) return 1;
    return distanceKm < 44 ? 2 : 5;
  }

  /// Divides a run into equal parts using the same step distances as
  /// [estimateRunDistanceKm]. A last part that is not complete is left out.
  static List<RunSplit> computeSplits({
    required List<DetectionEvent> detections,
    required int totalSteps,
    required Activity activity,
    required double activeDurationSeconds,
    double? heightCm,
    StrideCalibration calibration = StrideCalibration.none,
  }) {
    if (detections.length < 2 || detections.length != totalSteps) {
      return const [];
    }
    final estimator = StepDistanceEstimator(
      fallbackActivity: activity,
      heightCm: heightCm,
      calibration: calibration,
    );
    final distances = <double>[];
    for (final step in detections) {
      estimator.addStep(step);
      distances.add(estimator.distanceKm);
    }

    final times = _timerSeconds(detections, activeDurationSeconds);

    final length = splitLengthKm(distances.last);
    // Measured in quarters, which are then joined four at a time.
    final quarter = length / 4;
    final quarters = <({double seconds, int steps})>[];
    var quarterStart = 0.0;
    var steps = 1;
    for (var i = 1; i < detections.length; i++) {
      steps++;
      final end = (quarters.length + 1) * quarter;
      if (distances[i] < end) continue;
      // The line is crossed somewhere within this step.
      final stride = distances[i] - distances[i - 1];
      final part = stride > 0 ? (end - distances[i - 1]) / stride : 1.0;
      final crossing =
          times[i - 1] + (times[i] - times[i - 1]) * part.clamp(0.0, 1.0);
      quarters.add((seconds: crossing - quarterStart, steps: steps));
      quarterStart = crossing;
      steps = 0;
    }

    return [
      for (var i = 0; i + 4 <= quarters.length; i += 4)
        RunSplit(
          endKm: (i ~/ 4 + 1) * length,
          lengthKm: length,
          seconds: quarters
              .sublist(i, i + 4)
              .fold(0, (sum, q) => sum + q.seconds),
          steps: quarters.sublist(i, i + 4).fold(0, (sum, q) => sum + q.steps),
          quarterPaces: [
            for (final q in quarters.sublist(i, i + 4)) q.seconds / quarter,
          ],
        ),
    ];
  }

  /// Evaluates complete [RunSummaryMetrics] for live display or post-run summary.
  static RunSummaryMetrics computeSummary({
    required List<DetectionEvent> detections,
    required List<SensorSample> samples,
    required Activity activity,
    required double activeDurationSeconds,
    int? targetBpm,
    int bucketCount = 8,
    double? heightCm,
    StrideCalibration calibration = StrideCalibration.none,
    int? overrideStepCount,
    List<double>? fallbackCadenceBucketsSpm,
  }) {
    final resolvedBpm = targetBpm ?? defaultTargetBpm(activity);
    final totalSteps = overrideStepCount ?? detections.length;
    final latestTs = samples.isNotEmpty
        ? samples.last.timestampNs
        : (detections.isNotEmpty ? detections.last.outputTimestampNs : 0);
    final startTs = samples.isNotEmpty
        ? samples.first.timestampNs
        : (detections.isNotEmpty ? detections.first.peakTimestampNs : null);
    final endTs = samples.isNotEmpty
        ? samples.last.timestampNs
        : (detections.isNotEmpty ? detections.last.outputTimestampNs : null);

    final durationSec = activeDurationSeconds > 0
        ? activeDurationSeconds
        : (startTs != null && endTs != null && endTs > startTs
              ? (endTs - startTs) / 1e9
              : 0.0);

    final distanceKm = estimateRunDistanceKm(
      detections: detections,
      totalSteps: totalSteps,
      activity: activity,
      heightCm: heightCm,
      calibration: calibration,
    );
    final speedKmh = estimateSpeedKmh(
      distanceKm: distanceKm,
      activeDurationSeconds: durationSec,
    );
    final avgSpm = averageCadenceSpm(
      totalSteps: totalSteps,
      activeDurationSeconds: durationSec,
    );
    final liveSpm = latestTs > 0
        ? rollingCadenceSpm(
            detections: detections,
            currentTimestampNs: latestTs,
          )
        : avgSpm;
    final effectiveSpmForRhythm = avgSpm > 0 ? avgSpm : liveSpm;
    final rhythmScore = calculateRhythmScore(
      actualSpm: effectiveSpmForRhythm,
      targetBpm: resolvedBpm,
    );
    final computedBuckets = buildCadenceBuckets(
      detections: detections,
      activeDurationSeconds: durationSec,
      bucketCount: bucketCount,
    );
    final buckets = computedBuckets.isNotEmpty
        ? computedBuckets
        : (fallbackCadenceBucketsSpm ?? const []);

    return RunSummaryMetrics(
      totalSteps: totalSteps,
      activeDurationSeconds: durationSec,
      liveCadenceSpm: liveSpm,
      averageCadenceSpm: avgSpm,
      distanceKm: distanceKm,
      speedKmh: speedKmh,
      targetBpm: resolvedBpm,
      rhythmScorePercent: rhythmScore,
      cadenceBucketsSpm: buckets,
      splits: computeSplits(
        detections: detections,
        totalSteps: totalSteps,
        activity: activity,
        activeDurationSeconds: durationSec,
        heightCm: heightCm,
        calibration: calibration,
      ),
    );
  }

  /// Evaluates 100 Hz sensor stream health and counts dropped sample intervals.
  static SensorHealthReport analyzeSensorHealth({
    required List<SensorSample> samples,
    double requestedRateHz = 100.0,
  }) {
    if (samples.isEmpty) {
      return SensorHealthReport(
        sampleCount: 0,
        requestedRateHz: requestedRateHz,
        effectiveRateHz: 0.0,
        sampleDrops: 0,
        latestTimestampNs: 0,
      );
    }

    if (samples.length == 1) {
      return SensorHealthReport(
        sampleCount: 1,
        requestedRateHz: requestedRateHz,
        effectiveRateHz: requestedRateHz,
        sampleDrops: 0,
        latestTimestampNs: samples.last.timestampNs,
      );
    }

    final expectedPeriodNs = (1e9 / requestedRateHz).round();
    final dropThresholdNs = (expectedPeriodNs * 2.5).round();
    var drops = 0;

    for (var i = 1; i < samples.length; i++) {
      final deltaNs = samples[i].timestampNs - samples[i - 1].timestampNs;
      if (deltaNs > dropThresholdNs) {
        final missed = (deltaNs / expectedPeriodNs).round() - 1;
        if (missed > 0) drops += missed;
      }
    }

    final totalSpanNs = samples.last.timestampNs - samples.first.timestampNs;
    final effectiveRateHz = totalSpanNs > 0
        ? ((samples.length - 1) / (totalSpanNs / 1e9))
        : requestedRateHz;

    return SensorHealthReport(
      sampleCount: samples.length,
      requestedRateHz: requestedRateHz,
      effectiveRateHz: effectiveRateHz,
      sampleDrops: drops,
      latestTimestampNs: samples.last.timestampNs,
    );
  }
}
