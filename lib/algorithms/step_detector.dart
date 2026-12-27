import 'dart:collection';
import 'dart:math' as math;

import '../models/experiment_models.dart';

/// Algorithm A: T = (max(window) + min(window)) / 2
double midpointThreshold(Iterable<double> window) {
  var min = double.infinity;
  var max = double.negativeInfinity;
  for (final v in window) {
    if (v < min) min = v;
    if (v > max) max = v;
  }
  return (max + min) / 2;
}

/// Algorithm B: T = mean(window) + k · sd(window)
///
/// Uses the population standard deviation (divide by n).
double meanStdThreshold(Iterable<double> window, double k) {
  var n = 0;
  var sum = 0.0;
  for (final v in window) {
    n++;
    sum += v;
  }
  final mean = sum / n;
  var squares = 0.0;
  for (final v in window) {
    squares += (v - mean) * (v - mean);
  }
  return mean + k * math.sqrt(squares / n);
}

/// Computes `max(window) - min(window)` to detect stationary sensor noise.
double windowSpread(Iterable<double> window) {
  var min = double.infinity;
  var max = double.negativeInfinity;
  for (final v in window) {
    if (v < min) min = v;
    if (v > max) max = v;
  }
  if (min == double.infinity || max == double.negativeInfinity) return 0.0;
  return max - min;
}

/// What the detector produced for one input sample.
class DetectorOutput {
  const DetectorOutput({
    required this.sampleIndex,
    required this.timestampNs,
    required this.smoothedMps2,
    required this.thresholdMps2,
    this.isStationary = false,
    this.step,
  });

  final int sampleIndex;
  final int timestampNs;
  final double smoothedMps2;
  final double thresholdMps2;

  /// True when the rolling window's dynamic spread (`max - min`) is below the
  /// stationary noise floor (`minWindowSpreadMps2`), e.g. phone resting on a table.
  final bool isStationary;

  /// Not null when this sample confirmed a step (the peak is one sample back).
  final DetectionEvent? step;
}

class _WindowEntry {
  const _WindowEntry(this.timestampNs, this.value);
  final int timestampNs;
  final double value;
}

/// Streaming adaptive-threshold step detector supporting both Raw Accelerometer
/// (Stream A, with gravity) and User/Linear Accelerometer (Stream B, without gravity).
class StepDetector {
  StepDetector({
    required this.algorithm,
    this.parameters = const AlgorithmParameters(),
    this.useLinearAcceleration = false,
  });

  /// A step must rise at least this share of the recent movement range above
  /// the last valley. Half (the plain midpoint) loses the lighter leg when the
  /// phone sits in a trouser pocket.
  static const double _riseShare = 0.36;

  /// A top this much earlier than the recent rhythm is a second bump of the
  /// same step, unless it is nearly as strong as the steps before it.
  static const double _earlyShare = 0.6;
  static const int _earlyLimitNs = 340000000;
  static const double _strongShare = 0.75;

  /// After a longer gap the rhythm starts over.
  static const int _rhythmGapNs = 1500000000;
  static const int _rhythmSteps = 6;

  final ThresholdAlgorithm algorithm;
  final AlgorithmParameters parameters;

  /// When false (A1, B1), uses `sample.magnitudeMps2` (Raw with gravity).
  /// When true (A2, B2), uses `sample.userMagnitudeMps2` (Linear without gravity,
  /// with causal high-pass gravity removal fallback if `ux,uy,uz` were not populated).
  final bool useLinearAcceleration;

  final _rawBuffer = ListQueue<_WindowEntry>();
  var _rawSum = 0.0;
  final _window = ListQueue<_WindowEntry>();

  // Causal low-pass gravity estimate used only when useLinearAcceleration is
  // true and the sample does not carry explicit userAccelerometer coordinates.
  double? _gravityEstimateMps2;

  double? _sPrev2;
  double? _sPrev1;
  double? _tPrev1;
  int? _tsPrev1;
  int? _indexPrev1;
  bool _stationaryPrev1 = true;

  /// Lowest value since the last step.
  double _valley = double.infinity;
  final _recentGapsNs = ListQueue<int>();
  final _recentRises = ListQueue<double>();

  var _armed = true;
  int? _lastStepNs;
  var _stepCount = 0;

  int get stepCount => _stepCount;

  double threshold(Iterable<double> window) =>
      algorithm == ThresholdAlgorithm.adaptiveMidpoint
      ? midpointThreshold(window)
      : meanStdThreshold(window, parameters.k);

  static T _middle<T extends num>(Iterable<T> values) =>
      (values.toList()..sort())[values.length ~/ 2];

  /// Whether a top is the second bump of the step before it (heel, then toe).
  bool _isSecondBump(double rise, int tsNs) {
    final last = _lastStepNs;
    if (last == null || _recentGapsNs.length < 4) return false;
    final earlyNs = math.min(
      _earlyLimitNs,
      _earlyShare * _middle(_recentGapsNs),
    );
    return tsNs - last < earlyNs &&
        rise < _strongShare * _middle(_recentRises);
  }

  void _rememberRhythm(double rise, int tsNs) {
    final last = _lastStepNs;
    if (last == null) return;
    final gapNs = tsNs - last;
    if (gapNs >= _rhythmGapNs) {
      _recentGapsNs.clear();
      _recentRises.clear();
      return;
    }
    _recentGapsNs.addLast(gapNs);
    _recentRises.addLast(rise);
    if (_recentGapsNs.length > _rhythmSteps) {
      _recentGapsNs.removeFirst();
      _recentRises.removeFirst();
    }
  }

  double _extractMagnitude(SensorSample sample) {
    if (!useLinearAcceleration) {
      return sample.magnitudeMps2;
    }
    if (sample.hasLinearReading) {
      return sample.userMagnitudeMps2;
    }
    // Causal gravity-removal fallback when only raw (ax, ay, az) is provided:
    // Estimate baseline gravity via causal IIR filter and isolate dynamic swing.
    final rawMag = sample.magnitudeMps2;
    final prevG = _gravityEstimateMps2;
    final g = prevG == null ? rawMag : (0.98 * prevG + 0.02 * rawMag);
    _gravityEstimateMps2 = g;
    return math.max(0.0, rawMag - g);
  }

  DetectorOutput addSample(SensorSample sample) {
    // 1. Causal moving average. Limited in time as well, for phones that send
    // fewer than 100 readings per second.
    final magnitude = _extractMagnitude(sample);
    _rawBuffer.addLast(_WindowEntry(sample.timestampNs, magnitude));
    _rawSum += magnitude;
    final oldestNs =
        sample.timestampNs - parameters.smoothingSamples * 10000000;
    while (_rawBuffer.length > parameters.smoothingSamples ||
        _rawBuffer.first.timestampNs < oldestNs) {
      _rawSum -= _rawBuffer.removeFirst().value;
    }
    final smoothed = _rawSum / _rawBuffer.length;

    // 2-4. Decide on the candidate at i-1 using T[i-1] (computed before s[i]
    // was in the window).
    DetectionEvent? step;
    final sPrev1 = _sPrev1;
    final sPrev2 = _sPrev2;
    final tPrev1 = _tPrev1;
    final tsPrev1 = _tsPrev1;
    if (sPrev1 != null && sPrev2 != null && tPrev1 != null && tsPrev1 != null) {
      final isMidpoint = algorithm == ThresholdAlgorithm.adaptiveMidpoint;
      final rise = sPrev1 - _valley;
      final isPeak =
          sPrev1 >= sPrev2 &&
          sPrev1 > smoothed &&
          (isMidpoint
              ? sPrev1 >= tPrev1 && !_isSecondBump(rise, tsPrev1)
              : sPrev1 > tPrev1 && _armed);
      final intervalOk =
          _lastStepNs == null ||
          tsPrev1 - _lastStepNs! >= parameters.minimumStepIntervalMs * 1000000;
      if (isPeak && !_stationaryPrev1 && intervalOk) {
        _rememberRhythm(rise, tsPrev1);
        step = DetectionEvent(
          detectionId: _stepCount,
          sampleIndex: _indexPrev1!,
          peakTimestampNs: tsPrev1,
          outputTimestampNs: sample.timestampNs,
          thresholdMps2: tPrev1,
        );
        _stepCount++;
        _lastStepNs = tsPrev1;
        _armed = false;
        _valley = double.infinity;
      }
    }
    if (smoothed < _valley) _valley = smoothed;

    // 3. Add s[i] to the window, drop old values, and compute T[i] in a single pass.
    _window.addLast(_WindowEntry(sample.timestampNs, smoothed));
    final windowStart =
        sample.timestampNs - parameters.windowDurationMs * 1000000;
    while (_window.first.timestampNs < windowStart) {
      _window.removeFirst();
    }

    var minVal = double.infinity;
    var maxVal = double.negativeInfinity;
    var sum = 0.0;
    var count = 0;
    for (final entry in _window) {
      final v = entry.value;
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
      sum += v;
      count++;
    }
    final spread = (minVal == double.infinity || maxVal == double.negativeInfinity)
        ? 0.0
        : maxVal - minVal;

    final double rawThreshold;
    if (algorithm == ThresholdAlgorithm.adaptiveMidpoint) {
      rawThreshold =
          _valley +
          math.max(parameters.minPeakProminenceMps2, _riseShare * spread);
    } else {
      final mean = sum / count;
      var squares = 0.0;
      for (final entry in _window) {
        final diff = entry.value - mean;
        squares += diff * diff;
      }
      rawThreshold = mean + parameters.k * math.sqrt(squares / count);
    }

    final isStationary = spread < parameters.minWindowSpreadMps2;
    final currentThreshold = isStationary
        ? rawThreshold + (parameters.minWindowSpreadMps2 - spread) * 0.5
        : rawThreshold;

    // 5. Mean + SD re-arms only once the signal drops below its threshold.
    if (smoothed < currentThreshold) _armed = true;

    _sPrev2 = _sPrev1;
    _sPrev1 = smoothed;
    _tPrev1 = currentThreshold;
    _tsPrev1 = sample.timestampNs;
    _indexPrev1 = sample.sampleIndex;
    _stationaryPrev1 = isStationary;

    return DetectorOutput(
      sampleIndex: sample.sampleIndex,
      timestampNs: sample.timestampNs,
      smoothedMps2: smoothed,
      thresholdMps2: currentThreshold,
      isStationary: isStationary,
      step: step,
    );
  }

  /// Offline replay: runs a fresh detector over [samples] in order.
  static List<DetectionEvent> replay(
    List<SensorSample> samples, {
    required ThresholdAlgorithm algorithm,
    AlgorithmParameters parameters = const AlgorithmParameters(),
    bool useLinearAcceleration = false,
  }) {
    final detector = StepDetector(
      algorithm: algorithm,
      parameters: parameters,
      useLinearAcceleration: useLinearAcceleration,
    );
    return [
      for (final sample in samples)
        ?detector.addSample(sample).step,
    ];
  }

  /// Runs both primary algorithms on the raw stream (A1 & B1).
  static Map<ThresholdAlgorithm, List<DetectionEvent>> replayBoth(
    List<SensorSample> samples,
    AlgorithmParameters parameters,
  ) => {
    for (final algorithm in ThresholdAlgorithm.values)
      algorithm: replay(samples, algorithm: algorithm, parameters: parameters),
  };

  /// Runs all 4 algorithm combinations simultaneously (A1, A2, B1, B2) on the
  /// exact same sample sequence (PLANNING.md §2 & §3 Fase 2).
  static Map<AlgorithmVariant, List<DetectionEvent>> replayAllFour(
    List<SensorSample> samples,
    AlgorithmParameters parameters,
  ) => {
    for (final variant in AlgorithmVariant.values)
      variant: replay(
        samples,
        algorithm: variant.thresholdAlgorithm,
        parameters: parameters,
        useLinearAcceleration: variant.usesLinearAcceleration,
      ),
  };
}
