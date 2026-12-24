import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../algorithms/step_detector.dart';
import '../../evaluation/run_metrics_calculator.dart';
import '../../l10n/stradio_strings.dart';
import '../../models/experiment_models.dart';
import '../../models/sound_pack.dart';
import '../../services/audio_engine_service.dart';
import '../../services/foreground_notification_service.dart';
import '../../services/posthog_service.dart';
import '../../services/preferences_service.dart';
import '../../services/recording_repository.dart';
import '../../services/recording_service.dart';
import '../../services/run_clock.dart';
import '../../theme/stradio_theme.dart';
import '../../widgets/glass_action_track.dart';
import '../../widgets/glass_surface.dart';
import '../../widgets/sensor_calibration_sheet.dart';
import '../../widgets/sonic_ribbon_painter.dart';
import '../../widgets/stradio_loading.dart';
import 'post_run_summary_screen.dart';
import 'run_recovery.dart';

enum _RunStreamState { connecting, running, paused, sensorError }

/// What is still loading between swipe to start and the first second.
enum _LoadingStep { sensor, sound }

enum _LeaveChoice { keepRunning, finish, discard }

/// Surface 2: Active Run Instrument (`docs/DESIGN.md` & `docs/EXPERIENCE.md`).
///
/// Combines the real-time 100 Hz A1 step-detection pipeline, decoupled 2-layer
/// [StradioAudioEngine], Pocket Mode [ForegroundNotificationService], and
/// crash-recovery session cache behind the Daylight Instrument UI:
/// - Dual-tone stacked header (`Stride` / `Rhythm`) + sensor calibration button
/// - 256px Circular Acoustic Dial
/// - 2 borderless tabular metrics (`Steps`, `Cadence`) directly on Warm Ivory
/// - [GlassSurface] metric bar + [GlassActionTrack] dock with 6-pack hot-swap,
///   Midnight pause/resume pill, and `Hold 1.5s to end` progress ring.
class ActiveRunScreen extends StatefulWidget {
  const ActiveRunScreen({
    super.key,
    this.store,
    this.recordingService,
    this.postHogService,
    this.foregroundService,
    this.audioEngine,
    this.initialSoundPackId = SoundPackId.breakbeatFvnky,
    this.initialLabSettings = const StradioLabSettings(),
    this.userHeightCm,
    this.language = AppLanguage.en,
    this.autoStart = false,
  });

  final RecordingStore? store;
  final RecordingService? recordingService;
  final PostHogTelemetryService? postHogService;
  final ForegroundNotificationService? foregroundService;
  final StradioAudioEngine? audioEngine;
  final SoundPackId initialSoundPackId;
  final StradioLabSettings initialLabSettings;
  final double? userHeightCm;
  final AppLanguage language;
  final bool autoStart;

  @override
  State<ActiveRunScreen> createState() => _ActiveRunScreenState();
}

class _ActiveRunScreenState extends State<ActiveRunScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const Duration _holdToEndDuration = Duration(milliseconds: 1500);
  static const int _healthRingCapacity = 300;

  late final RecordingStore _store;
  late final RecordingService _recordingService;
  late final PostHogTelemetryService _postHogService;
  late final ForegroundNotificationService _foregroundService;
  late final StradioAudioEngine _audioEngine;
  late final bool _ownsAudioEngine;
  late StradioLabSettings _labSettings;
  late double _strideSensitivity;
  late bool _isDeveloperMode;

  late final AnimationController _ribbonController;
  late final AnimationController _continuousWaveController;
  late final AnimationController _holdController;

  bool get _isTestBinding =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  _RunStreamState _streamState = _RunStreamState.connecting;
  String _recordingId = 'REC_LIVE_001';
  String? _sensorErrorText;
  String? _holdHintText;
  bool _stepPulseActive = false;
  double _pulseStartEnergy = 0.0;
  bool _hasStartedRun = false;
  bool _isFinishing = false;
  bool _isAskingToLeave = false;
  Future<void>? _cacheFlush;
  _LoadingStep? _loadingStep;
  ModalRoute<Object?>? _route;
  int _lastHapticBucket = -1;

  late Map<AlgorithmVariant, StepDetector> _detectors;
  late Map<AlgorithmVariant, List<DetectionEvent>> _liveDetections;
  late StepDistanceEstimator _distanceEstimator;
  final List<SensorSample> _activeSamples = [];
  final ListQueue<SensorSample> _recentHealthSamples =
      ListQueue<SensorSample>();
  SensorSample? _latestSample;

  final RunClock _runClock = RunClock();
  Timer? _stepPulseTimer;
  Timer? _holdHintTimer;
  double _activeDurationSeconds = 0.0;
  int _readingsSinceTick = 0;
  int _sleptSeconds = 0;

  AlgorithmVariant get _primaryVariant => AlgorithmVariant.a1MidpointRaw;
  List<DetectionEvent> get _primaryDetections =>
      _liveDetections[_primaryVariant] ?? const [];
  AlgorithmParameters get _detectorParams =>
      AlgorithmParameters.forSensitivity(_strideSensitivity);

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? FileRecordingStore();
    _recordingService = widget.recordingService ?? RecordingService();
    _postHogService = widget.postHogService ?? PostHogTelemetryService();
    _foregroundService =
        widget.foregroundService ?? ForegroundNotificationService.forPlatform();
    _ownsAudioEngine = widget.audioEngine == null;
    _audioEngine =
        widget.audioEngine ??
        StradioAudioEngine(initialPack: widget.initialSoundPackId);
    _labSettings = widget.initialLabSettings;
    _strideSensitivity = StradioPreferencesService.loadStrideSensitivity();
    _isDeveloperMode =
        StradioPreferencesService.loadUserProfile().developerModeEnabled ||
        _labSettings.developerOverlayEnabled;

    if (widget.audioEngine != null &&
        _audioEngine.activePackId != widget.initialSoundPackId) {
      unawaited(_audioEngine.switchPack(widget.initialSoundPackId));
    }
    unawaited(_audioEngine.preloadActivePack());

    _ribbonController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _continuousWaveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
    _holdController = AnimationController(
      vsync: this,
      duration: _holdToEndDuration,
      reverseDuration: const Duration(milliseconds: 280),
    )..addListener(_onHoldTick);

    _loadingStep = widget.autoStart ? _LoadingStep.sensor : null;
    _audioEngine.musicInterruptedNotifier.addListener(_onMusicInterruption);
    WidgetsBinding.instance.addObserver(this);
    _foregroundService.addActionListener(_handleNotificationAction);
    _resetDetectors();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeSession();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The phone may close the app any time after it leaves the screen.
    if (state == AppLifecycleState.paused && _hasStartedRun) {
      unawaited(_flushActiveSessionCache());
    }
    if (state == AppLifecycleState.resumed) _tellAboutSleep();
  }

  /// Steps in this time are unknown, so the runner should not have to guess.
  void _tellAboutSleep() {
    final state = WidgetsBinding.instance.lifecycleState;
    if (_sleptSeconds == 0 || state != AppLifecycleState.resumed) return;
    final note = StradioStrings.of(widget.language).sleptNote(_sleptSeconds);
    _sleptSeconds = 0;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const Key('slept_note'),
        content: Text(note),
        duration: const Duration(seconds: 8),
        behavior: SnackBarBehavior.floating,
        // Keeps the buttons below free.
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 160),
      ),
    );
  }

  void _onMusicInterruption() {
    if (!mounted) return;
    setState(() {});
    _syncForegroundNotification(
      isRunning: _streamState == _RunStreamState.running,
    );
  }

  void _resetDetectors() {
    final params = _detectorParams;
    final activeVariants = _isDeveloperMode
        ? AlgorithmVariant.values
        : [_primaryVariant];
    _detectors = {
      for (final variant in activeVariants)
        variant: StepDetector(
          algorithm: variant.thresholdAlgorithm,
          parameters: params,
          useLinearAcceleration: variant.usesLinearAcceleration,
        ),
    };
    _liveDetections = {
      for (final variant in AlgorithmVariant.values) variant: [],
    };
    _distanceEstimator = StepDistanceEstimator(
      fallbackActivity: _labSettings.activity,
      heightCm: widget.userHeightCm,
    );
  }

  void _applyCalibrationSensitivity(double sensitivity) {
    final clamped = sensitivity.clamp(0.8, 2.4);
    if ((clamped - _strideSensitivity).abs() < 0.005) return;
    _strideSensitivity = clamped;
    unawaited(StradioPreferencesService.saveStrideSensitivity(clamped));
    final params = _detectorParams;
    final activeVariants = _isDeveloperMode
        ? AlgorithmVariant.values
        : [_primaryVariant];
    _detectors = {
      for (final variant in activeVariants)
        variant: StepDetector(
          algorithm: variant.thresholdAlgorithm,
          parameters: params,
          useLinearAcceleration: variant.usesLinearAcceleration,
        ),
    };
  }

  void _syncRibbonAnimation() {
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context) ||
        _streamState != _RunStreamState.running) {
      _ribbonController.stop();
      _continuousWaveController.stop();
    }
  }

  Future<void> _initializeSession() async {
    if (!mounted) return;
    await offerRunRecovery(
      context,
      store: _store,
      postHogService: _postHogService,
      parameters: _detectorParams,
      soundPackId: _audioEngine.activePackId,
      language: widget.language,
      userHeightCm: widget.userHeightCm,
    );
    if (!mounted) return;

    await _startSensorStream();
    if (!mounted) return;
    if (widget.autoStart && _streamState != _RunStreamState.sensorError) {
      setState(() => _loadingStep = _LoadingStep.sound);
      try {
        // Music that takes too long joins in later instead of holding the run.
        await _audioEngine.startSession().timeout(const Duration(seconds: 4));
      } on Object catch (error) {
        debugPrint('Starting without waiting for music: $error');
      }
      if (!mounted) return;
      await _startRunning();
    }
    if (mounted) setState(() => _loadingStep = null);
  }

  Future<void> _startSensorStream() async {
    setState(() {
      _streamState = _RunStreamState.connecting;
      _sensorErrorText = null;
    });

    try {
      _recordingId = await _store.nextId(DateTime.now());
      final available = await _recordingService.isAccelerometerAvailable(
        timeout: const Duration(seconds: 2),
      );
      if (!mounted) return;

      if (!available) {
        setState(() {
          _streamState = _RunStreamState.sensorError;
          _sensorErrorText = 'Motion sensor unavailable. Check permissions or use simulated steps.';
        });
        _syncRibbonAnimation();
        return;
      }

      if (_recordingService.isRecording) {
        await _recordingService.stop();
      }
      _recordingService.start(
        _recordingId,
        samplingRateHz: 100.0,
        retainSamples: _isDeveloperMode,
        includeLinearStream: _isDeveloperMode,
        onSample: _handleIncomingSample,
        onError: (err) {
          if (!mounted) return;
          setState(() {
            _streamState = _RunStreamState.sensorError;
            _sensorErrorText = 'Accelerometer error: $err';
          });
          _syncRibbonAnimation();
        },
      );

      if (!mounted) return;
      setState(() {
        _streamState = _RunStreamState.paused;
        _sensorErrorText = null;
      });
      _syncRibbonAnimation();
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _streamState = _RunStreamState.sensorError;
        _sensorErrorText = 'Could not start motion sensor: $error';
      });
      _syncRibbonAnimation();
    }
  }

  void _startElapsedTicker() {
    _runClock.start((secondsPassed) {
      final readings = _readingsSinceTick;
      _readingsSinceTick = 0;
      if (!mounted || _streamState != _RunStreamState.running) return;
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          RunClock.wasAsleep(
            secondsPassed: secondsPassed,
            readings: readings,
          )) {
        _sleptSeconds += secondsPassed;
        _tellAboutSleep();
        return;
      }
      final before = _activeDurationSeconds ~/ 10;
      setState(() => _activeDurationSeconds += secondsPassed);
      _audioEngine.updateCadence(_currentLiveCadenceSpm());
      _syncForegroundNotification(isRunning: true);
      if (_activeDurationSeconds ~/ 10 > before) {
        unawaited(_flushActiveSessionCache());
      }
    });
  }

  double _currentLiveCadenceSpm() {
    if (_primaryDetections.length < 2) return 0.0;
    final nowNs =
        _latestSample?.timestampNs ??
        DateTime.now().microsecondsSinceEpoch * 1000;
    return RunMetricsCalculator.rollingCadenceSpm(
      detections: _primaryDetections,
      currentTimestampNs: nowNs,
    );
  }

  Future<void> _flushActiveSessionCache() async {
    if (_cacheFlush != null || _isFinishing) return;
    if (_activeSamples.isEmpty && _primaryDetections.isEmpty) return;
    final flush = _writeSessionCache();
    _cacheFlush = flush;
    await flush;
    _cacheFlush = null;
  }

  /// Waits for a write in progress first. Otherwise it could land afterwards
  /// and offer to recover a run that is already saved or discarded.
  Future<void> _clearSessionCache() async {
    await _cacheFlush;
    await _store.clearActiveSessionCache();
  }

  Future<void> _writeSessionCache() async {
    try {
      final cachedDetections =
          (_isDeveloperMode || _primaryDetections.length <= 60)
          ? List.of(_primaryDetections)
          : _primaryDetections.sublist(_primaryDetections.length - 60);
      final snapshot = ActiveSessionSnapshot(
        recordingId: _recordingId,
        createdAt: DateTime.now(),
        config: _labSettings.toExperimentConfig(),
        samples: _isDeveloperMode ? List.of(_activeSamples) : const [],
        liveStepCount: _primaryDetections.length,
        detections: cachedDetections,
        activeDurationSeconds: _activeDurationSeconds,
        targetBpm: _labSettings.targetBpm,
      );
      await _store.saveActiveSessionCache(snapshot);
    } on Object catch (error) {
      debugPrint('Could not back up the run: $error');
    }
  }

  void _handleIncomingSample(SensorSample sample) {
    if (!mounted || _streamState != _RunStreamState.running) return;

    _readingsSinceTick++;
    if (_recentHealthSamples.length >= _healthRingCapacity) {
      _recentHealthSamples.removeFirst();
    }
    _recentHealthSamples.addLast(sample);
    if (_isDeveloperMode) {
      _activeSamples.add(sample);
    }
    _latestSample = sample;

    DetectorOutput? primaryOut;
    for (final entry in _detectors.entries) {
      final out = entry.value.addSample(sample);
      if (out.step != null) {
        _liveDetections[entry.key]!.add(out.step!);
      }
      if (entry.key == _primaryVariant) {
        primaryOut = out;
      }
    }

    final primaryStep = primaryOut?.step;
    if (primaryStep != null) {
      _distanceEstimator.addStep(primaryStep);
      final liveSpm = _currentLiveCadenceSpm();
      unawaited(_audioEngine.onStepDetected(cadenceSpm: liveSpm));
      _triggerStepRefractionPulse();
      _syncForegroundNotification(isRunning: true);
      setState(() {});
    }
  }

  /// Smooth attack (~150ms) + release (~850ms) envelope starting from the
  /// previous energy level so consecutive steps blend fluidly without snapping.
  double _computeWaveEnergy() {
    if (!_stepPulseActive) return 0.0;
    final t = _ribbonController.value.clamp(0.0, 1.0);
    const attackEnd = 0.15;
    if (t < attackEnd) {
      final up = Curves.easeOutCubic.transform(t / attackEnd);
      return _pulseStartEnergy + (1.0 - _pulseStartEnergy) * up;
    }
    final down = (t - attackEnd) / (1.0 - attackEnd);
    return (1.0 - Curves.easeInOutSine.transform(down)).clamp(0.0, 1.0);
  }

  void _triggerStepRefractionPulse() {
    _pulseStartEnergy = _computeWaveEnergy();
    _stepPulseActive = true;
    if (mounted && !MediaQuery.disableAnimationsOf(context)) {
      _ribbonController.forward(from: 0.0);
      // The wave only moves while steps arrive, so a standing runner costs no
      // frames at all.
      if (!_isTestBinding && !_continuousWaveController.isAnimating) {
        _continuousWaveController.repeat();
      }
    }
    _stepPulseTimer?.cancel();
    _stepPulseTimer = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) {
        setState(() {
          _stepPulseActive = false;
          _continuousWaveController.stop();
          _pulseStartEnergy = 0.0;
        });
      }
    });
  }

  /// Explicit fallback for emulator/testing when hardware accelerometer is unavailable.
  void _simulateSingleStride() {
    final baseTs = _latestSample == null
        ? DateTime.now().microsecondsSinceEpoch * 1000
        : _latestSample!.timestampNs + 350000000;

    const rawAzWave = [
      9.5,
      9.5,
      9.5,
      9.5,
      9.5,
      9.5,
      14.2,
      16.8,
      13.8,
      9.1,
      9.1,
      9.1,
      9.1,
      9.1,
      9.1,
    ];
    const linearUzWave = [
      0.1,
      0.1,
      0.1,
      0.1,
      0.1,
      0.1,
      3.5,
      6.8,
      3.2,
      0.1,
      0.1,
      0.1,
      0.1,
      0.1,
      0.1,
    ];

    final prevState = _streamState;
    _streamState = _RunStreamState.running;
    if (!_audioEngine.isSessionActive) {
      unawaited(_audioEngine.startSession());
    }

    final baseIdx = _latestSample?.sampleIndex ?? -1;
    for (var i = 0; i < rawAzWave.length; i++) {
      _handleIncomingSample(
        SensorSample(
          recordingId: _recordingId,
          sampleIndex: baseIdx + 1 + i,
          timestampNs: baseTs + i * 25000000,
          axMps2: 0.3,
          ayMps2: 1.2,
          azMps2: rawAzWave[i],
          uxMps2: 0.1,
          uyMps2: 0.3,
          uzMps2: linearUzWave[i],
        ),
      );
    }

    if (_activeDurationSeconds < 1.0) {
      _activeDurationSeconds = 1.0;
    }
    if (prevState == _RunStreamState.sensorError) {
      _streamState = _RunStreamState.sensorError;
    }
    setState(() {});
  }

  Future<void> _startRunning() async {
    if (!_recordingService.isRecording &&
        _streamState != _RunStreamState.sensorError) {
      await _startSensorStream();
    }
    final isFirstStart = !_hasStartedRun;
    _hasStartedRun = true;
    setState(() {
      _streamState = _RunStreamState.running;
      _sensorErrorText = null;
    });
    _syncRibbonAnimation();
    _startElapsedTicker();

    if (!_audioEngine.isSessionActive) {
      unawaited(_audioEngine.startSession());
    } else if (_audioEngine.isPaused) {
      unawaited(_audioEngine.resumeSession());
    }

    unawaited(_foregroundService.requestNotificationPermission());
    unawaited(
      _foregroundService.startWorkoutService(
        steps: _primaryDetections.length,
        targetSteps: _labSettings.targetSteps,
        activeDurationSeconds: _activeDurationSeconds,
        targetBpm: _labSettings.targetBpm,
        algorithmName: _labSettings.primaryAlgorithm.displayName,
        isRunning: true,
        soundPackTitle: _audioEngine.activePack.title,
        isMusicOn: !_audioEngine.isMusicInterrupted,
      ),
    );

    if (isFirstStart) {
      unawaited(
        _postHogService.captureRunStarted(
          recordingId: _recordingId,
          config: _labSettings.toExperimentConfig(),
          targetBpm: _labSettings.targetBpm,
          soundPackCode: _audioEngine.activePack.code,
        ),
      );
    } else {
      unawaited(
        _postHogService.captureRunResumed(
          recordingId: _recordingId,
          participantId: _labSettings.participantId,
          elapsedSeconds: _activeDurationSeconds,
          currentSteps: _primaryDetections.length,
        ),
      );
    }
  }

  Future<void> _pauseRunning() async {
    _runClock.stop();
    unawaited(_flushActiveSessionCache());
    setState(() => _streamState = _RunStreamState.paused);
    _syncRibbonAnimation();
    unawaited(_audioEngine.pauseSession());
    _syncForegroundNotification(isRunning: false);
    unawaited(
      _postHogService.captureRunPaused(
        recordingId: _recordingId,
        participantId: _labSettings.participantId,
        elapsedSeconds: _activeDurationSeconds,
        currentSteps: _primaryDetections.length,
      ),
    );
  }

  Future<void> _togglePauseResume() async {
    if (_isFinishing || _loadingStep != null) return;
    HapticFeedback.selectionClick();
    if (_streamState == _RunStreamState.running) {
      await _pauseRunning();
    } else {
      await _startRunning();
    }
  }

  void _syncForegroundNotification({required bool isRunning}) {
    if (!_foregroundService.isServiceActive) return;
    unawaited(
      _foregroundService.updateWorkoutService(
        steps: _primaryDetections.length,
        targetSteps: _labSettings.targetSteps,
        activeDurationSeconds: _activeDurationSeconds,
        targetBpm: _labSettings.targetBpm,
        algorithmName: _labSettings.primaryAlgorithm.displayName,
        isRunning: isRunning,
        soundPackTitle: _audioEngine.activePack.title,
        isMusicOn: !_audioEngine.isMusicInterrupted,
      ),
    );
  }

  void _handleNotificationAction(String actionId) {
    if (!mounted) return;
    if (actionId == 'pause_resume') {
      unawaited(_togglePauseResume());
    } else if (actionId == 'finish') {
      unawaited(_finishRun());
    } else if (actionId == 'music_off') {
      _audioEngine.pauseMusic();
    } else if (actionId == 'music_on') {
      unawaited(_audioEngine.resumeMusic());
    }
  }

  void _onHoldTick() {
    if (!mounted) return;
    final bucket = (_holdController.value * 5).floor();
    if (bucket > _lastHapticBucket && _holdController.isAnimating) {
      _lastHapticBucket = bucket;
      HapticFeedback.lightImpact();
    }
    if (_holdController.isCompleted && !_isFinishing) {
      HapticFeedback.heavyImpact();
      unawaited(_finishRun());
    }
  }

  void _onHoldStart() {
    if (_isFinishing) return;
    _lastHapticBucket = -1;
    _holdController.forward(from: 0.0);
  }

  void _onHoldCancelOrShortTap() {
    if (_isFinishing) return;
    final wasShort = _holdController.value < 0.95;
    _holdController.reverse();
    if (wasShort) {
      final s = StradioStrings.of(widget.language);
      setState(() => _holdHintText = s.holdToEndHint);
      _holdHintTimer?.cancel();
      _holdHintTimer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _holdHintText = null);
      });
    }
  }

  void _stopEverything() {
    _isFinishing = true;
    _runClock.stop();
    _ribbonController.stop();
    _continuousWaveController.stop();
    unawaited(_recordingService.stop());
    unawaited(_audioEngine.stopSession());
    unawaited(_foregroundService.stopWorkoutService());
  }

  /// Closes a dialog or sheet that is still open above the run.
  void _closeOverlays() {
    final route = _route;
    if (route == null || route.isCurrent || !route.isActive) return;
    Navigator.of(context).popUntil((r) => r == route);
  }

  Future<void> _confirmLeave() async {
    if (_isAskingToLeave || _isFinishing) return;
    _isAskingToLeave = true;
    final choice = await _showLeaveDialog();
    _isAskingToLeave = false;
    if (!mounted || _isFinishing) return;
    switch (choice) {
      case _LeaveChoice.finish:
        await _finishRun();
      case _LeaveChoice.discard:
        await _discardRun();
      case _LeaveChoice.keepRunning || null:
        break;
    }
  }

  Future<_LeaveChoice?> _showLeaveDialog() {
    final s = StradioStrings.of(widget.language);
    return showDialog<_LeaveChoice>(
      context: context,
      builder: (dialogContext) {
        void choose(_LeaveChoice choice) =>
            Navigator.of(dialogContext).pop(choice);
        return AlertDialog(
          key: const Key('leave_run_dialog'),
          backgroundColor: StradioColors.surfaceCard,
          title: Text(s.leaveRunTitle, style: StradioTypography.headingSmall()),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.leaveRunBody, style: StradioTypography.body()),
                const SizedBox(height: 20),
                FilledButton(
                  key: const Key('leave_run_keep_button'),
                  onPressed: () => choose(_LeaveChoice.keepRunning),
                  child: Text(s.keepRunningAction),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  key: const Key('leave_run_finish_button'),
                  onPressed: () => choose(_LeaveChoice.finish),
                  child: Text(s.finishAndSaveAction),
                ),
                const SizedBox(height: 4),
                TextButton(
                  key: const Key('leave_run_discard_button'),
                  style: TextButton.styleFrom(
                    foregroundColor: StradioColors.textAccentDeep,
                  ),
                  onPressed: () => choose(_LeaveChoice.discard),
                  child: Text(s.discardRunAction),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _discardRun() async {
    _stopEverything();
    await _clearSessionCache();
    if (!mounted) return;
    final navigator = Navigator.of(context);
    if (navigator.canPop()) navigator.pop();
  }

  Future<void> _finishRun() async {
    if (_isFinishing) return;
    _stopEverything();
    _closeOverlays();

    final hasRaw = _isDeveloperMode && _activeSamples.isNotEmpty;
    final samplesCopy = hasRaw
        ? List<SensorSample>.of(_activeSamples)
        : const <SensorSample>[];
    final healthSamples = hasRaw
        ? samplesCopy
        : List<SensorSample>.of(_recentHealthSamples);
    final replay = await replayAllFour(samplesCopy, _detectorParams);
    final recording = SavedRecording(
      recordingId: _recordingId,
      createdAt: DateTime.now(),
      config: _labSettings.toExperimentConfig().copyWithParameters(
        _detectorParams,
      ),
      samples: samplesCopy,
      liveStepCount: _primaryDetections.length,
      replayDetections: hasRaw
          ? {
              ThresholdAlgorithm.adaptiveMidpoint:
                  replay[AlgorithmVariant.a1MidpointRaw] ?? const [],
              ThresholdAlgorithm.meanStd:
                  replay[AlgorithmVariant.b1MeanSdRaw] ?? const [],
            }
          : const {},
      replayVariantDetections: replay,
      summaryDurationSeconds: _activeDurationSeconds,
      targetBpm: _labSettings.targetBpm,
      includeRawSamples: hasRaw,
    );
    final metrics = RunMetricsCalculator.computeSummary(
      detections: _primaryDetections,
      samples: samplesCopy,
      activity: _labSettings.activity,
      activeDurationSeconds: _activeDurationSeconds,
      targetBpm: _labSettings.targetBpm,
      heightCm: widget.userHeightCm,
      overrideStepCount: _primaryDetections.length,
    );
    final health = RunMetricsCalculator.analyzeSensorHealth(
      samples: healthSamples,
    );

    // Persist locally and emit run_completed immediately on finish (FR-6.1) so
    // exporting a story and closing the app never loses the run or telemetry.
    var savedOk = false;
    try {
      await _store.save(recording.toSummaryOnly());
      await _clearSessionCache();
      savedOk = true;
    } on Object catch (error) {
      debugPrint(
        'Auto-save on finish failed (will allow retry on summary): $error',
      );
    }
    unawaited(
      _postHogService.captureWorkoutAndBenchmarks(
        recording: recording,
        metrics: metrics,
        health: health,
        soundPackCode: _audioEngine.activePack.code,
      ),
    );

    if (!mounted) return;
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PostRunSummaryScreen(
          recording: recording,
          metrics: metrics,
          sensorHealth: health,
          store: _store,
          postHogService: _postHogService,
          soundPackId: _audioEngine.activePackId,
          language: widget.language,
          alreadySaved: savedOk,
        ),
      ),
    );

    if (!mounted) return;
    if ((savedOk || completed == true) && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    // If save failed and user backed out without retrying, return ready to resume.
    _isFinishing = false;
    _holdController.reset();
    await _startSensorStream();
  }

  Future<void> _showSoundPackPickerSheet() async {
    final s = StradioStrings.of(widget.language);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: double.infinity),
      builder: (sheetContext) {
        final bottomPadding = MediaQuery.paddingOf(sheetContext).bottom;
        return Container(
          key: const Key('sound_pack_picker_sheet'),
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomPadding),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                StradioColors.surfaceCard.withValues(alpha: 0.98),
                StradioColors.warmIvory.withValues(alpha: 0.96),
              ],
            ),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.95),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: StradioColors.midnight.withValues(alpha: 0.14),
                blurRadius: 24,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: StradioColors.borderSubtle,
                      borderRadius: BorderRadius.circular(StradioRadii.full),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  s.soundPackSheetTitle,
                  style: StradioTypography.headingSmall(fontSize: 18),
                ),
                const SizedBox(height: 4),
                Text(
                  s.soundPackSheetSubtitle,
                  style: StradioTypography.body(fontSize: 13),
                ),
                const SizedBox(height: 12),
                for (final pack in StradioSoundPack.catalog) ...[
                  Material(
                    color: _audioEngine.activePackId == pack.id
                        ? StradioColors.glowCoralSoft
                        : StradioColors.warmIvory.withValues(alpha: 0.68),
                    borderRadius: BorderRadius.circular(StradioRadii.lg),
                    child: InkWell(
                      key: Key('sound_pack_option_${pack.code}'),
                      borderRadius: BorderRadius.circular(StradioRadii.lg),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        unawaited(_audioEngine.switchPack(pack.id));
                        unawaited(
                          StradioPreferencesService.saveActiveSoundPackId(
                            pack.id,
                          ),
                        );
                        setState(() {});
                        _syncForegroundNotification(
                          isRunning: _streamState == _RunStreamState.running,
                        );
                        Navigator.of(sheetContext).pop();
                      },
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 56),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(StradioRadii.lg),
                          border: Border.all(
                            color: _audioEngine.activePackId == pack.id
                                ? StradioColors.midnight
                                : Colors.white.withValues(alpha: 0.82),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.headphones_rounded,
                              size: 18,
                              color: _audioEngine.activePackId == pack.id
                                  ? StradioColors.textAccentDeep
                                  : StradioColors.twilightPlum,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${pack.title} · ${pack.categoryLabel}',
                                    style: StradioTypography.pillBadge(),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    pack.tagline,
                                    style: StradioTypography.metricLabel(),
                                  ),
                                ],
                              ),
                            ),
                            if (_audioEngine.activePackId == pack.id)
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: StradioColors.midnight,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSensorCalibrationSheet() async {
    final pipelineState = switch (_streamState) {
      _RunStreamState.running => SensorPipelineState.active,
      _RunStreamState.paused => SensorPipelineState.ready,
      _RunStreamState.connecting => SensorPipelineState.calibrating,
      _RunStreamState.sensorError => SensorPipelineState.unavailable,
    };
    final health = RunMetricsCalculator.analyzeSensorHealth(
      samples: _isDeveloperMode
          ? _activeSamples
          : _recentHealthSamples.toList(),
      requestedRateHz: 100.0,
    );
    await SensorCalibrationSheet.show(
      context,
      state: pipelineState,
      healthReport: health,
      errorMessage: _sensorErrorText,
      initialSensitivity: _strideSensitivity,
      onApplyCalibration: _applyCalibrationSensitivity,
      language: widget.language,
      onRetrySensor: _startSensorStream,
      onSimulateStride: _simulateSingleStride,
    );
  }

  String _formatDuration(double seconds) {
    final s = seconds.round();
    final mins = (s ~/ 60).toString().padLeft(2, '0');
    final rem = (s % 60).toString().padLeft(2, '0');
    return '$mins:$rem';
  }

  String _formatSteps(int value) {
    final raw = value.toString();
    final buf = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) buf.write(',');
      buf.write(raw[i]);
    }
    return buf.toString();
  }

  String _formatPaceFromSpeedKmh(double kmh) {
    final secPerKm = (3600.0 / kmh).round().clamp(150, 1800);
    final mins = secPerKm ~/ 60;
    final rem = (secPerKm % 60).toString().padLeft(2, '0');
    return '$mins:$rem';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audioEngine.musicInterruptedNotifier.removeListener(_onMusicInterruption);
    _runClock.stop();
    _stepPulseTimer?.cancel();
    _holdHintTimer?.cancel();
    _ribbonController.dispose();
    _continuousWaveController.dispose();
    _holdController.dispose();
    _foregroundService.removeActionListener(_handleNotificationAction);
    unawaited(_foregroundService.stopWorkoutService());
    if (_ownsAudioEngine) {
      unawaited(_audioEngine.dispose());
    } else {
      unawaited(_audioEngine.stopSession());
    }
    unawaited(_recordingService.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = StradioStrings.of(widget.language);
    final isId = widget.language == AppLanguage.id;
    final steps = _primaryDetections.length;
    final liveSpm = _currentLiveCadenceSpm();
    final hasCadence = liveSpm > 0;
    final isRunning = _streamState == _RunStreamState.running;
    final isPaused = _streamState == _RunStreamState.paused;
    final isSensorError = _streamState == _RunStreamState.sensorError;
    final isMusicPaused = isRunning && _audioEngine.isMusicInterrupted;
    final allowDialSimulate = isSensorError || _isDeveloperMode;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);

    final currentDistanceKm = _distanceEstimator.distanceKm;
    final speedKmh = RunMetricsCalculator.estimateSpeedKmh(
      distanceKm: currentDistanceKm,
      activeDurationSeconds: _activeDurationSeconds,
    );
    final liveSpeedKmh = RunMetricsCalculator.estimateLiveSpeedKmh(
      liveCadenceSpm: liveSpm,
      activity: _labSettings.activity,
      heightCm: widget.userHeightCm,
      fallbackSpeedKmh: speedKmh,
    );
    final paceText = (steps > 0 && liveSpeedKmh >= 0.5)
        ? _formatPaceFromSpeedKmh(liveSpeedKmh)
        : '--:--';

    final (statusText, statusDotColor) = switch (_streamState) {
      _RunStreamState.running => (
        isMusicPaused
            ? s.musicPausedHint
            : hasCadence
            ? 'ACTIVE • ${_audioEngine.activePack.title.toUpperCase()}'
            : (isId ? 'IDLE • MULAI MELANGKAH' : 'IDLE • TAKE A STEP'),
        isMusicPaused
            ? StradioColors.statusPaused
            : hasCadence
            ? StradioColors.sonicCoral
            : StradioColors.textSecondary,
      ),
      _RunStreamState.paused => (
        s.pausedLabel.toUpperCase(),
        StradioColors.statusPaused,
      ),
      _RunStreamState.connecting => (
        s.calibratingLabel.toUpperCase(),
        StradioColors.twilightPlum,
      ),
      _RunStreamState.sensorError => (
        isId
            ? 'STANDBY • KETUK DIAL UNTUK SIMULASI'
            : 'IDLE • TAP DIAL TO SIMULATE STEP',
        StradioColors.textAccentDeep,
      ),
    };

    final liveBadgeLabel = switch (_streamState) {
      _RunStreamState.running =>
        'LIVE • ${_formatDuration(_activeDurationSeconds)}',
      _RunStreamState.paused =>
        '${s.pausedLabel} • ${_formatDuration(_activeDurationSeconds)}',
      _RunStreamState.connecting => s.calibratingLabel,
      _RunStreamState.sensorError => s.standbyLabel,
    };

    final page = Scaffold(
      backgroundColor: StradioColors.warmIvory,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Minimal Active Header (Foto 4): Stradio left | LIVE pill + compact Sound Pack & Pause right
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/images/stradio-logo.png',
                        width: 20,
                        height: 10,
                        cacheHeight: 48,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Stradio',
                        style: StradioTypography.headingSmall(fontSize: 16),
                      ),
                      const SizedBox(width: 8),

                      // Live Duration Pill (tappable -> Sensor Calibration)
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Material(
                            color: StradioColors.surfaceRecessed.withValues(
                              alpha: 0.85,
                            ),
                            borderRadius: BorderRadius.circular(
                              StradioRadii.full,
                            ),
                            child: InkWell(
                              key: const Key('active_run_sensor_button'),
                              borderRadius: BorderRadius.circular(
                                StradioRadii.full,
                              ),
                              onTap: _openSensorCalibrationSheet,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    StradioRadii.full,
                                  ),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      key: const Key('status_indicator_dot'),
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isRunning
                                            ? StradioColors.sonicCoral
                                            : isPaused
                                            ? StradioColors.statusPaused
                                            : StradioColors.textAccentDeep,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        liveBadgeLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: StradioTypography.microCap(
                                          color: StradioColors.textPrimary,
                                        ).copyWith(fontSize: 9.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),

                      // Compact Sound Pack Switcher (FR-4.2)
                      _HeaderCompactIcon(
                        buttonKey: const Key('sound_pack_selector_button'),
                        icon: Icons.headphones_rounded,
                        tooltip: 'Switch sound pack',
                        onTap: _showSoundPackPickerSheet,
                      ),
                      const SizedBox(width: 6),

                      // Compact Pause / Resume Button
                      _HeaderCompactIcon(
                        buttonKey: const Key('pause_resume_run_button'),
                        icon: isRunning
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        tooltip: isRunning ? 'Pause run' : 'Resume run',
                        onTap: _togglePauseResume,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // 2. Cadence Monolith Hero Focus (72px Sora tabular)
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          hasCadence ? '${liveSpm.round()}' : '--',
                          key: const Key('active_run_cadence_monolith'),
                          style: StradioTypography.metricHero(fontSize: 72)
                              .copyWith(letterSpacing: -3.6),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'SPM',
                          style: StradioTypography.pillBadge(
                            color: StradioColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'CADENCE MONOLITH',
                      style: StradioTypography.microCap(
                        color: StradioColors.textSecondary,
                      ).copyWith(letterSpacing: 1.4),
                    ),
                  ],
                ),

                // 3. Concentric Acoustic Compass Dial + Step-Triggered Horizontal Wave
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final dialSize = math
                          .min(
                            constraints.maxWidth - 32,
                            constraints.maxHeight - 12,
                          )
                          .clamp(150.0, 256.0);

                      return Center(
                        child: GestureDetector(
                          key: const Key('active_run_glass_lens'),
                          behavior: HitTestBehavior.opaque,
                          onTap: allowDialSimulate
                              ? _simulateSingleStride
                              : null,
                          child: SizedBox(
                            width: constraints.maxWidth,
                            height: dialSize,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Scale and glass disc: drawn once, never during the run.
                                SizedBox(
                                  width: dialSize,
                                  height: dialSize,
                                  child: const _DialScale(),
                                ),

                                // Step-Triggered Acoustic Wave (smooth attack/decay, max ~32px amplitude)
                                Positioned.fill(
                                  child: RepaintBoundary(
                                    child: AnimatedBuilder(
                                      animation: Listenable.merge([
                                        _ribbonController,
                                        _continuousWaveController,
                                      ]),
                                      builder: (_, _) {
                                        final energy = reducedMotion
                                            ? 0.0
                                            : _computeWaveEnergy();
                                        return CustomPaint(
                                          painter: SonicRibbonPainter(
                                            phase: reducedMotion
                                                ? 0.0
                                                : _continuousWaveController
                                                          .value *
                                                      math.pi *
                                                      6,
                                            amplitude: 0.025 + energy * 0.40,
                                            pulseBoost: energy * 0.35,
                                            strokeWidth: 1.45 + energy * 0.85,
                                            opacity: 0.34 + energy * 0.66,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),

                                // Turning ring + Center Strike Node
                                SizedBox(
                                  width: dialSize,
                                  height: dialSize,
                                  child: RepaintBoundary(
                                    child: AnimatedBuilder(
                                      animation: Listenable.merge([
                                        _continuousWaveController,
                                        _ribbonController,
                                      ]),
                                      builder: (_, _) {
                                        final energy = reducedMotion
                                            ? 0.0
                                            : _computeWaveEnergy();
                                        return CustomPaint(
                                          painter: _CompassMonolithDialPainter(
                                            orbitAngle: reducedMotion
                                                ? 0.0
                                                : _continuousWaveController
                                                          .value *
                                                      math.pi *
                                                      2,
                                            energy: energy,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),

                                // Cardinal Degree Labels (0° / N, 90°, 180° / S, 270°)
                                SizedBox(
                                  width: dialSize,
                                  height: dialSize,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Positioned(
                                        top: 0,
                                        child: Text(
                                          '0° / N',
                                          style: StradioTypography.metricLabel()
                                              .copyWith(fontSize: 9.5),
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 0,
                                        child: Text(
                                          '180° / S',
                                          style: StradioTypography.metricLabel()
                                              .copyWith(fontSize: 9.5),
                                        ),
                                      ),
                                      Positioned(
                                        left: 0,
                                        // Keeps the wave from crossing the text.
                                        child: ColoredBox(
                                          color: StradioColors.warmIvory,
                                          child: Text(
                                            '270°',
                                            style:
                                                StradioTypography.metricLabel()
                                                    .copyWith(fontSize: 9.5),
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 0,
                                        // Keeps the wave from crossing the text.
                                        child: ColoredBox(
                                          color: StradioColors.warmIvory,
                                          child: Text(
                                            '90°',
                                            style:
                                                StradioTypography.metricLabel()
                                                    .copyWith(fontSize: 9.5),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // 4. Center Status Pill (tappable to simulate ONLY when sensor unavailable / Dev Mode)
                Center(
                  child: GlassSurface.inset(
                    borderRadius: BorderRadius.circular(StradioRadii.full),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        key: isSensorError
                            ? const Key('simulate_stride_banner_button')
                            : const Key('active_run_status_pill'),
                        borderRadius: BorderRadius.circular(StradioRadii.full),
                        onTap: isMusicPaused
                            ? _audioEngine.resumeMusic
                            : allowDialSimulate
                            ? _simulateSingleStride
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: statusDotColor,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                statusText,
                                style: StradioTypography.microCap(
                                  color: StradioColors.textSecondary,
                                ).copyWith(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 5. Frosted 3-Metric Running Bar (Distance · Pace · Steps)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GlassSurface(
                    borderRadius: BorderRadius.circular(24),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _MonolithMetricItem(
                            label: s.distanceLabel.toUpperCase(),
                            value: currentDistanceKm.toStringAsFixed(2),
                            unit: 'km',
                          ),
                        ),
                        _MetricDivider(),
                        Expanded(
                          child: _MonolithMetricItem(
                            valueKey: const Key('active_run_pace_value'),
                            label: s.paceLabel.toUpperCase(),
                            value: paceText,
                            unit: '/km',
                          ),
                        ),
                        _MetricDivider(),
                        Expanded(
                          child: _MonolithMetricItem(
                            valueKey: const Key('active_run_step_count'),
                            label: s.stepsLabel.toUpperCase(),
                            value: _formatSteps(steps),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 6. "Hold to finish (1.5s)" glass track
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
                  child: Semantics(
                    button: true,
                    label: 'Hold 1.5 seconds to finish run',
                    child: Listener(
                      key: const Key('hold_to_end_run_button'),
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (_) => _onHoldStart(),
                      onPointerUp: (_) => _onHoldCancelOrShortTap(),
                      onPointerCancel: (_) => _onHoldCancelOrShortTap(),
                      child: GlassActionTrack(
                        key: const Key('active_run_bottom_dock'),
                        progress: _holdController,
                        icon: Icons.crop_square_rounded,
                        brightThumb: true,
                        trailingHint: '1.5s',
                        labelBuilder: (progress) => _isFinishing
                            ? (isId ? 'Menyimpan...' : 'Finishing...')
                            : (progress > 0.05
                                  ? (isId ? 'Tahan...' : 'Keep holding...')
                                  : (_holdHintText ??
                                        (isId
                                            ? 'Tahan untuk selesai'
                                            : 'Hold to finish'))),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return PopScope(
      canPop: !_hasStartedRun || _isFinishing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmLeave());
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          page,
          Positioned.fill(
            child: IgnorePointer(
              ignoring: _loadingStep == null,
              child: AnimatedSwitcher(
                duration: Duration.zero,
                reverseDuration: const Duration(milliseconds: 280),
                layoutBuilder: (current, previous) => Stack(
                  fit: StackFit.expand,
                  children: [...previous, ?current],
                ),
                child: _loadingStep == null
                    ? const SizedBox.shrink()
                    : RunLoadingView(
                        key: const Key('run_loading_view'),
                        title: s.runLoadingTitle,
                        detail: _loadingStep == _LoadingStep.sensor
                            ? s.runLoadingSensor
                            : s.runLoadingSound,
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCompactIcon extends StatelessWidget {
  const _HeaderCompactIcon({
    required this.buttonKey,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final Key buttonKey;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: StradioColors.surfaceCard.withValues(alpha: 0.88),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.90)),
        ),
        child: InkWell(
          key: buttonKey,
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(icon, size: 18, color: StradioColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

class _MonolithMetricItem extends StatelessWidget {
  const _MonolithMetricItem({
    this.valueKey,
    required this.label,
    required this.value,
    this.unit,
  });

  final Key? valueKey;
  final String label;
  final String value;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: StradioTypography.microCap(color: StradioColors.textSecondary)
              .copyWith(fontSize: 9.5),
        ),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                key: valueKey,
                style: StradioTypography.headingSmall(fontSize: 24),
              ),
              if (unit != null) ...[
                const SizedBox(width: 2),
                Text(
                  unit!,
                  style: StradioTypography.metricLabel().copyWith(
                    fontSize: 10.5,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Hairline between two metrics that fades out at both ends.
class _MetricDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final line = StradioColors.midnight.withValues(alpha: 0.20);
    final none = StradioColors.midnight.withValues(alpha: 0);
    return Container(
      width: 1,
      height: 40,
      margin: const EdgeInsets.symmetric(horizontal: 5.5),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [none, line, line, none],
          stops: const [0, 0.25, 0.75, 1],
        ),
      ),
    );
  }
}

/// Keeps the still parts of the dial as one stored picture, so the moving
/// wave and ring do not cause them to be drawn again on every frame.
class _DialScale extends StatefulWidget {
  const _DialScale();

  @override
  State<_DialScale> createState() => _DialScaleState();
}

class _DialScaleState extends State<_DialScale> {
  final SnapshotController _picture = SnapshotController(
    allowSnapshotting: true,
  );

  @override
  void dispose() {
    _picture.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: SnapshotWidget(
      controller: _picture,
      mode: SnapshotMode.permissive,
      child: const CustomPaint(
        painter: _DialScalePainter(),
        child: SizedBox.expand(),
      ),
    ),
  );
}

/// The still parts of the compass dial: scale marks and the glass disc.
class _DialScalePainter extends CustomPainter {
  const _DialScalePainter();

  /// Radius of the outer ring, as a share of the dial size.
  static const double reach = 0.41;

  /// Radius of the glass disc, as a share of the outer ring.
  static const double inner = 0.54;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outerR = size.shortestSide * reach;
    final innerR = outerR * inner;
    const ink = StradioColors.midnight;

    for (var i = 0; i < 120; i++) {
      final angle = i * math.pi / 60;
      final direction = Offset(math.sin(angle), -math.cos(angle));
      final quarter = i % 30 == 0;
      final major = i % 10 == 0;
      canvas.drawLine(
        center + direction * (outerR - 5),
        center + direction * (outerR - (quarter ? 15 : (major ? 12 : 9))),
        Paint()
          ..strokeCap = StrokeCap.round
          ..strokeWidth = quarter ? 1.8 : (major ? 1.3 : 0.9)
          ..color = quarter
              ? StradioColors.sonicCoral
              : ink.withValues(alpha: major ? 0.50 : 0.24),
      );
    }
    canvas.drawCircle(
      center,
      outerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = ink.withValues(alpha: 0.20),
    );

    // Glass disc in the middle.
    final disc = Rect.fromCircle(center: center, radius: innerR);
    canvas
      ..drawCircle(
        center + const Offset(0, 6),
        innerR,
        Paint()
          ..color = StradioColors.twilightPlum.withValues(alpha: 0.13)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      )
      ..drawCircle(
        center,
        innerR,
        Paint()
          ..shader = const RadialGradient(
            center: Alignment(-0.35, -0.55),
            radius: 1.1,
            colors: [Color(0xFFFFFFFF), Color(0xFFFAF6F1), Color(0xFFEFE8EE)],
            stops: [0, 0.55, 1],
          ).createShader(disc),
      )
      ..drawCircle(
        center,
        innerR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..color = ink.withValues(alpha: 0.18),
      )
      ..drawCircle(
        center,
        innerR - 1.4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white,
      );
    final cross = Paint()
      ..strokeWidth = 0.8
      ..color = ink.withValues(alpha: 0.12);
    for (final direction in const [
      Offset(1, 0),
      Offset(-1, 0),
      Offset(0, 1),
      Offset(0, -1),
    ]) {
      canvas.drawLine(
        center + direction * (innerR + 4),
        center + direction * (outerR - 20),
        cross,
      );
    }
  }

  @override
  bool shouldRepaint(_DialScalePainter oldDelegate) => false;
}

/// Moving parts of the dial: turning ring + center Sonic Coral strike node & shockwave (Foto 4).
class _CompassMonolithDialPainter extends CustomPainter {
  const _CompassMonolithDialPainter({
    required this.orbitAngle,
    required this.energy,
  });

  final double orbitAngle;
  final double energy;

  static double _ringRadius = 0;
  static Path _ring = Path();

  static Path _dashRing(double radius) {
    if (radius == _ringRadius) return _ring;
    const dashCount = 48;
    const sweep = math.pi * 2 / dashCount;
    final rect = Rect.fromCircle(center: Offset.zero, radius: radius);
    final ring = Path();
    for (var i = 0; i < dashCount; i++) {
      ring.addArc(rect, i * sweep, sweep * 0.45);
    }
    _ringRadius = radius;
    return _ring = ring;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.shortestSide * _DialScalePainter.reach;
    final midR = outerR * 0.74;
    final innerR = outerR * _DialScalePainter.inner;

    // Middle dashed ring rotating slowly: one stored path, only turned.
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(orbitAngle)
      ..drawPath(
        _dashRing(midR),
        Paint()
          ..color = StradioColors.midnight.withValues(alpha: 0.20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      )
      ..restore();

    // Subtle coral core halo ring (expands on step shockwave)
    final shockR = innerR * 0.56 + (1.0 - energy) * (energy > 0 ? 22.0 : 0.0);
    canvas.drawCircle(
      center,
      shockR,
      Paint()
        ..color = StradioColors.sonicCoral.withValues(
          alpha: energy > 0 ? (0.45 * energy) : 0.24,
        )
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Central Sonic Coral strike node (scales 1.0 -> 1.55 on confirmed step)
    final dotR = 5.0 * (1.0 + energy * 0.55);
    canvas.drawCircle(
      center,
      dotR + 5.0,
      Paint()
        ..color = StradioColors.sonicCoral.withValues(
          alpha: 0.22 + energy * 0.28,
        ),
    );
    canvas.drawCircle(center, dotR, Paint()..color = StradioColors.sonicCoral);
  }

  @override
  bool shouldRepaint(covariant _CompassMonolithDialPainter oldDelegate) =>
      oldDelegate.orbitAngle != orbitAngle || oldDelegate.energy != energy;
}
