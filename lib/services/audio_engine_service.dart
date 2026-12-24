import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../models/sound_pack.dart';
import 'audio_focus_service.dart';

/// Clock function returning monotonic-ish epoch milliseconds (injectable for tests).
typedef AudioClock = int Function();

/// Layer 1 contract: continuous looping background track playback.
abstract class AudioLoopBackend {
  Future<void> startLoop(
    String assetPath, {
    double volume = 1.0,
    double playbackRate = 1.0,
  });

  Future<void> setVolume(double volume);

  Future<void> fadeVolume(double volume, Duration duration);

  Future<void> setPlaybackRate(double rate);

  Future<void> pause();

  Future<void> resume();

  Future<void> stop();

  Future<void> dispose();
}

/// Layer 2 contract: ultra-low-latency one-shot step SFX playback.
abstract class StepSfxBackend {
  Future<void> preload(List<String> assetPaths);

  Future<void> play(String assetPath, {double rate = 1.0, double volume = 1.0});

  Future<void> dispose();
}

/// Shared single-flight initializer for the global native SoLoud C++ mixer.
class _SoLoudRuntime {
  static Future<void>? _initFuture;

  static Future<SoLoud> ensureInitialized() async {
    final soloud = SoLoud.instance;
    if (soloud.isInitialized) return soloud;
    _initFuture ??= soloud.init().catchError((Object error) {
      _initFuture = null;
      throw error;
    });
    await _initFuture;
    return soloud;
  }

  /// SoLoud normally turns the sound output off shortly after the last sound.
  /// An iPhone with a locked screen would then put the app to sleep and stop
  /// counting steps, so during a run the output stays on between footsteps.
  /// Android has a foreground service for this.
  static void keepOutputOn(bool on) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      SoLoud.instance.setAudioDeviceIdleTimeout(
        on ? null : const Duration(milliseconds: 500),
      );
      if (on && SoLoud.instance.isInitialized) unawaited(_startOutput());
    } on Object catch (error) {
      debugPrint('Sound output setting failed: $error');
    }
  }

  /// iOS stops the output during a call. SoLoud does not always notice the end.
  static Future<void> _startOutput() async {
    try {
      await SoLoud.instance.startAudioDevice();
    } on Object catch (error) {
      debugPrint('Sound output did not start: $error');
    }
  }
}

/// Production Layer 1 backend powered by `flutter_soloud` (single C++ audio mixer,
/// gapless `.ogg`/`.mp3` looping, native audio-thread `fadeVolume`, and Voice Group sync).
class SoLoudLoopBackend implements AudioLoopBackend {
  SoLoudLoopBackend();

  AudioSource? _source;
  String? _loadedAssetPath;
  SoundHandle? _handle;
  bool _isStarted = false;

  Future<AudioSource> _ensureLoaded(SoLoud soloud, String assetPath) async {
    if (_source != null && _loadedAssetPath == assetPath) {
      return _source!;
    }
    await _releaseSource(soloud);
    // Stream long loops from disk. LoadMode.memory unpacks the whole song into
    // RAM (about 87 MB for both LARI_NGACIR stems) and stalls slower phones.
    final loaded = await soloud.loadAsset(assetPath, mode: LoadMode.disk);
    _source = loaded;
    _loadedAssetPath = assetPath;
    return loaded;
  }

  Future<void> _releaseSource(SoLoud soloud) async {
    final handle = _handle;
    _handle = null;
    _isStarted = false;
    if (handle != null && soloud.isInitialized) {
      try {
        await soloud.stop(handle);
      } on Object catch (error) {
        debugPrint('SoLoudLoopBackend.stop error: $error');
      }
    }
    final source = _source;
    _source = null;
    _loadedAssetPath = null;
    if (source != null && soloud.isInitialized) {
      try {
        await soloud.disposeSource(source);
      } on Object catch (error) {
        debugPrint('SoLoudLoopBackend.disposeSource error: $error');
      }
    }
  }

  /// Starts two [SoLoudLoopBackend] stems on the exact same sample clock using a
  /// native SoLoud Voice Group (`FR-3.4` LARI_NGACIR dual-stem synchronization).
  static Future<void> startSyncedPair({
    required SoLoudLoopBackend primary,
    required SoLoudLoopBackend secondary,
    required String primaryAsset,
    required String secondaryAsset,
    required double primaryVolume,
    required double secondaryVolume,
  }) async {
    try {
      final soloud = await _SoLoudRuntime.ensureInitialized();
      await Future.wait([primary.stop(), secondary.stop()]);
      final sources = await Future.wait([
        primary._ensureLoaded(soloud, primaryAsset),
        secondary._ensureLoaded(soloud, secondaryAsset),
      ]);

      final h1 = soloud.play(
        sources[0],
        volume: primaryVolume.clamp(0.0, 1.0),
        paused: true,
        looping: true,
      );
      final h2 = soloud.play(
        sources[1],
        volume: secondaryVolume.clamp(0.0, 1.0),
        paused: true,
        looping: true,
      );

      final group = soloud.createVoiceGroup();
      try {
        soloud.addVoicesToGroup(group, [h1, h2]);
        soloud.setPause(group, false);
      } finally {
        soloud.destroyVoiceGroup(group);
      }

      primary._handle = h1;
      primary._isStarted = true;
      secondary._handle = h2;
      secondary._isStarted = true;
    } on Object catch (error) {
      debugPrint('SoLoudLoopBackend.startSyncedPair error: $error');
    }
  }

  @override
  Future<void> startLoop(
    String assetPath, {
    double volume = 1.0,
    double playbackRate = 1.0,
  }) async {
    try {
      final soloud = await _SoLoudRuntime.ensureInitialized();
      await stop();
      final source = await _ensureLoaded(soloud, assetPath);
      _handle = soloud.play(
        source,
        volume: volume.clamp(0.0, 1.0),
        looping: true,
        scale: playbackRate,
      );
      _isStarted = true;
    } on Object catch (error) {
      debugPrint('SoLoudLoopBackend.startLoop error ($assetPath): $error');
    }
  }

  @override
  Future<void> setVolume(double volume) async {
    final handle = _handle;
    if (handle == null || !_isStarted || !SoLoud.instance.isInitialized) return;
    try {
      SoLoud.instance.setVolume(handle, volume.clamp(0.0, 1.0));
    } on Object catch (error) {
      debugPrint('SoLoudLoopBackend.setVolume error: $error');
    }
  }

  @override
  Future<void> fadeVolume(double volume, Duration duration) async {
    final handle = _handle;
    if (handle == null || !_isStarted || !SoLoud.instance.isInitialized) return;
    try {
      final clamped = volume.clamp(0.0, 1.0);
      if (duration <= Duration.zero) {
        SoLoud.instance.setVolume(handle, clamped);
      } else {
        SoLoud.instance.fadeVolume(handle, clamped, duration);
      }
    } on Object catch (error) {
      debugPrint('SoLoudLoopBackend.fadeVolume error: $error');
    }
  }

  @override
  Future<void> setPlaybackRate(double rate) async {
    final handle = _handle;
    if (handle == null || !_isStarted || !SoLoud.instance.isInitialized) return;
    try {
      SoLoud.instance.setRelativePlaySpeed(handle, rate);
    } on Object catch (error) {
      debugPrint('SoLoudLoopBackend.setPlaybackRate error: $error');
    }
  }

  @override
  Future<void> pause() async {
    final handle = _handle;
    if (handle == null || !_isStarted || !SoLoud.instance.isInitialized) return;
    try {
      SoLoud.instance.setPause(handle, true);
    } on Object catch (error) {
      debugPrint('SoLoudLoopBackend.pause error: $error');
    }
  }

  @override
  Future<void> resume() async {
    final handle = _handle;
    if (handle == null || !_isStarted || !SoLoud.instance.isInitialized) return;
    try {
      SoLoud.instance.setPause(handle, false);
    } on Object catch (error) {
      debugPrint('SoLoudLoopBackend.resume error: $error');
    }
  }

  @override
  Future<void> stop() async {
    final handle = _handle;
    _handle = null;
    _isStarted = false;
    if (handle == null || !SoLoud.instance.isInitialized) return;
    try {
      await SoLoud.instance.stop(handle);
    } on Object catch (error) {
      debugPrint('SoLoudLoopBackend.stop error: $error');
    }
  }

  @override
  Future<void> dispose() async {
    if (!SoLoud.instance.isInitialized) {
      _handle = null;
      _source = null;
      _loadedAssetPath = null;
      _isStarted = false;
      return;
    }
    await _releaseSource(SoLoud.instance);
  }
}

/// Production Layer 2 backend powered by `flutter_soloud` (preloaded in-memory PCM
/// triggered via synchronous Dart FFI with native polyphony and pitch scaling).
class SoLoudSfxBackend implements StepSfxBackend {
  SoLoudSfxBackend();

  final Map<String, Future<AudioSource>> _sources = {};

  /// Loads each asset once, even when two callers ask at the same time.
  Future<AudioSource> _ensureLoaded(SoLoud soloud, String assetPath) =>
      _sources[assetPath] ??= soloud
          .loadAsset(assetPath, mode: LoadMode.memory)
          .onError((Object error, StackTrace stackTrace) {
            // Forget the failure so the next step can try again.
            _sources.remove(assetPath);
            Error.throwWithStackTrace(error, stackTrace);
          });

  @override
  Future<void> preload(List<String> assetPaths) async {
    if (assetPaths.isEmpty) return;
    try {
      final soloud = await _SoLoudRuntime.ensureInitialized();
      for (final path in assetPaths) {
        try {
          await _ensureLoaded(soloud, path);
        } on Object catch (error) {
          debugPrint('SoLoudSfxBackend.preload error ($path): $error');
        }
      }
    } on Object catch (error) {
      debugPrint('SoLoudSfxBackend.preload init error: $error');
    }
  }

  @override
  Future<void> play(
    String assetPath, {
    double rate = 1.0,
    double volume = 1.0,
  }) async {
    try {
      final soloud = await _SoLoudRuntime.ensureInitialized();
      final source = await _ensureLoaded(soloud, assetPath);
      soloud.play(source, volume: volume.clamp(0.0, 1.0), scale: rate);
    } on Object catch (error) {
      debugPrint('SoLoudSfxBackend.play error ($assetPath): $error');
    }
  }

  @override
  Future<void> dispose() async {
    final allSources = _sources.values.toList();
    _sources.clear();
    if (!SoLoud.instance.isInitialized) return;
    for (final source in allSources) {
      try {
        await SoLoud.instance.disposeSource(await source);
      } on Object catch (error) {
        debugPrint('SoLoudSfxBackend.dispose error: $error');
      }
    }
  }
}

/// No-op Layer 1 backend for tests or environments without audio plugins.
class NoopAudioLoopBackend implements AudioLoopBackend {
  @override
  Future<void> startLoop(
    String assetPath, {
    double volume = 1.0,
    double playbackRate = 1.0,
  }) async {}

  @override
  Future<void> setVolume(double volume) async {}

  @override
  Future<void> fadeVolume(double volume, Duration duration) async {}

  @override
  Future<void> setPlaybackRate(double rate) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

/// No-op Layer 2 backend for tests or environments without audio plugins.
class NoopStepSfxBackend implements StepSfxBackend {
  @override
  Future<void> preload(List<String> assetPaths) async {}

  @override
  Future<void> play(
    String assetPath, {
    double rate = 1.0,
    double volume = 1.0,
  }) async {}

  @override
  Future<void> dispose() async {}
}

/// Orchestrates STRADIO's decoupled 2-layer audio experience across all 6 Sound Packs
/// (`docs/PRD-MVP.md` FR-3 & FR-4).
class StradioAudioEngine {
  StradioAudioEngine({
    AudioLoopBackend? primaryLoopBackend,
    AudioLoopBackend? secondaryLoopBackend,
    StepSfxBackend? sfxBackend,
    AudioFocusBackend? focusBackend,
    SoundPackId initialPack = SoundPackId.breakbeatFvnky,
    AudioClock? clockMs,
    this.fadeDuration = const Duration(milliseconds: 800),
    this.fadeStepInterval = const Duration(milliseconds: 40),
    void Function(bool on)? keepOutputOn,
  }) : _primaryLoop = primaryLoopBackend ?? SoLoudLoopBackend(),
       _secondaryLoop = secondaryLoopBackend ?? SoLoudLoopBackend(),
       _sfx = sfxBackend ?? SoLoudSfxBackend(),
       _focus =
           focusBackend ??
           (primaryLoopBackend == null
               ? PlatformAudioFocus()
               : NoopAudioFocus()),
       _keepOutputOn =
           keepOutputOn ??
           (primaryLoopBackend == null ? _SoLoudRuntime.keepOutputOn : (_) {}),
       _activePack = StradioSoundPack.byId(initialPack),
       _clockMs = clockMs ?? (() => DateTime.now().millisecondsSinceEpoch) {
    _focus.setListener(_onFocusEvent);
  }

  /// Safe test/headless constructor that performs no platform-channel/FFI calls.
  factory StradioAudioEngine.noop({
    SoundPackId initialPack = SoundPackId.breakbeatFvnky,
    AudioClock? clockMs,
  }) => StradioAudioEngine(
    primaryLoopBackend: NoopAudioLoopBackend(),
    secondaryLoopBackend: NoopAudioLoopBackend(),
    sfxBackend: NoopStepSfxBackend(),
    initialPack: initialPack,
    clockMs: clockMs,
  );

  /// PRD-MVP FR-3.2 cadence thresholds & hysteresis lockout.
  static const double joggingEntrySpm = 130.0;
  static const double joggingExitSpm = 120.0;
  static const int joggingExitHoldMs = 3000;

  final AudioLoopBackend _primaryLoop;
  final AudioLoopBackend _secondaryLoop;
  final StepSfxBackend _sfx;
  final AudioFocusBackend _focus;
  final void Function(bool on) _keepOutputOn;
  final AudioClock _clockMs;
  final Duration fadeDuration;
  final Duration fadeStepInterval;

  StradioSoundPack _activePack;
  bool _isSessionActive = false;
  bool _isPaused = false;
  bool _inJoggingZone = false;
  int? _belowExitSinceMs;
  int _stepCounter = 0;
  double _primaryVolume = 0.0;
  double _secondaryVolume = 0.0;
  int? _dualStemStartedAtMs;
  int _lifecycleToken = 0;

  /// Each start, stop or pack change raises these. Work that was still loading
  /// compares its own number afterwards and gives up if it is outdated.
  int _sessionToken = 0;
  int _previewToken = 0;
  int _switchToken = 0;

  bool _primaryLoaded = false;
  bool _secondaryLoaded = false;

  /// Loop commands run one after another. Loading a song takes a moment, and a
  /// stop sent meanwhile would otherwise find nothing to stop yet.
  Future<void> _loopQueue = Future<void>.value();
  int _loopQueueLength = 0;

  bool _resumeMusicOnGain = false;

  Timer? _barAlignTimer;
  Timer? _lifecycleFadeTimer;
  Timer? _previewProgressTimer;
  Timer? _previewStepTimer;
  bool _isPreviewing = false;
  double _previewProgress = 0.0;
  int _previewStepCounter = 0;

  final ValueNotifier<bool> isPreviewingNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<double> previewProgressNotifier = ValueNotifier<double>(
    0.0,
  );

  /// True while a call, another app or unplugged earphones keep the music off
  /// during a run. The run itself goes on.
  final ValueNotifier<bool> musicInterruptedNotifier = ValueNotifier<bool>(
    false,
  );

  bool get isMusicInterrupted => musicInterruptedNotifier.value;
  bool get _isSilenced => _isPaused || isMusicInterrupted;

  StradioSoundPack get activePack => _activePack;
  SoundPackId get activePackId => _activePack.id;
  bool get isSessionActive => _isSessionActive;
  bool get isPaused => _isPaused;
  bool get inJoggingZone => _inJoggingZone;
  bool get isPreviewing => _isPreviewing;
  double get previewProgress => _previewProgress;
  double get primaryVolume => _primaryVolume;
  double get secondaryVolume => _secondaryVolume;

  Future<void> _enqueueLoop(Future<void> Function() command) {
    final running = _loopQueueLength == 0
        ? command()
        : _loopQueue.then((_) => command());
    _loopQueueLength++;
    return _loopQueue = running
        .onError((Object error, _) => debugPrint('Audio loop error: $error'))
        .whenComplete(() => _loopQueueLength--);
  }

  Future<void> _stopLoops() => _enqueueLoop(() async {
    _primaryLoaded = false;
    _secondaryLoaded = false;
    await _primaryLoop.stop();
    await _secondaryLoop.stop();
  });

  Future<void> _pauseLoops() => _enqueueLoop(() async {
    await _primaryLoop.pause();
    await _secondaryLoop.pause();
  });

  Future<void> _resumeLoops() => _enqueueLoop(() async {
    await _primaryLoop.resume();
    await _secondaryLoop.resume();
  });

  // --- Calls, other apps and earphones ---

  void _onFocusEvent(AudioFocusEvent event) {
    if (event == AudioFocusEvent.gained ||
        event == AudioFocusEvent.outputKept) {
      if (_isSessionActive) _keepOutputOn(true);
    }
    if (event == AudioFocusEvent.outputKept) return;
    if (event == AudioFocusEvent.gained) {
      if (isMusicInterrupted && _resumeMusicOnGain) _endInterruption();
      return;
    }
    if (_isPreviewing) unawaited(stopPreview());
    if (!_isSessionActive) return;
    // After a call the music returns by itself. After unplugging earphones it
    // must not, or it would blast from the speaker.
    _interruptMusic(resumeOnGain: event == AudioFocusEvent.lostBriefly);
  }

  void _interruptMusic({required bool resumeOnGain}) {
    _resumeMusicOnGain =
        resumeOnGain && (!isMusicInterrupted || _resumeMusicOnGain);
    if (isMusicInterrupted) return;
    musicInterruptedNotifier.value = true;
    unawaited(_pauseLoops());
  }

  void _endInterruption() {
    _resumeMusicOnGain = false;
    musicInterruptedNotifier.value = false;
    if (!_isSessionActive || _isPaused) return;
    unawaited(_resumeLoops());
    _applyCurrentZoneVolumes(immediate: false);
  }

  /// Turns the sound off on the runner's request. The run goes on.
  void pauseMusic() {
    if (_isSessionActive) _interruptMusic(resumeOnGain: false);
  }

  /// Turns the music back on after an interruption, on the runner's request.
  Future<void> resumeMusic() async {
    if (!isMusicInterrupted) return;
    unawaited(_requestOutput());
    _endInterruption();
  }

  /// Packs without music only add footsteps, so they may play along with the
  /// runner's own music app.
  Future<AudioFocusResult> _requestOutput({bool brief = false}) async {
    if (_activePack.backgroundMode != BackgroundLayerMode.silent) {
      return _focus.request(brief: brief);
    }
    await _focus.share();
    return AudioFocusResult.granted;
  }

  Future<void> _claimFocus() async {
    final result = await _requestOutput();
    if (result == AudioFocusResult.delayed && _isSessionActive) {
      _interruptMusic(resumeOnGain: true);
    }
  }

  /// Preloads step SFX for the active pack (non-blocking, failure-tolerant).
  Future<void> preloadActivePack() async {
    await _sfx.preload(_activePack.stepSfxAssets);
  }

  /// Starts a 10-second audition preview on the Pre-Run Ignition screen with
  /// live progress (`0.0..1.0`) and simulated ~160 SPM footsteps (`375ms`).
  Future<void> startPreview({
    SoundPackId? packId,
    Duration duration = const Duration(seconds: 10),
  }) async {
    if (_isSessionActive) return;
    final previousStopped = stopPreview();
    final token = ++_previewToken;
    bool outdated() => token != _previewToken || _isSessionActive;
    _lifecycleToken++;
    _cancelTimers();

    if (packId != null && _activePack.id != packId) {
      _activePack = StradioSoundPack.byId(packId);
    }

    _isPreviewing = true;
    _previewProgress = 0.0;
    _previewStepCounter = 0;
    isPreviewingNotifier.value = true;
    previewProgressNotifier.value = 0.0;

    await previousStopped;
    if (outdated()) return;
    await _sfx.preload(_activePack.stepSfxAssets);
    if (outdated()) return;
    await _requestOutput(brief: true);
    if (outdated()) return;

    // Audition Layer 1 at active jogging intensity so user hears the pack's full vibe.
    await _enqueueLoop(() async {
      if (outdated()) return;
      switch (_activePack.backgroundMode) {
        case BackgroundLayerMode.silent:
          await _playLoops();
        case BackgroundLayerMode.joggingZoneOnly:
          await _playLoops(primaryVolume: 0.90);
        case BackgroundLayerMode.dualStemBarAligned:
          await _playLoops(primaryVolume: 0.95, secondaryVolume: 0.85);
        case BackgroundLayerMode.continuous:
          await _playLoops(primaryVolume: 0.95);
      }
    });
    if (outdated()) return;

    // Trigger an immediate first footstrike SFX, then repeat every 375ms (~160 SPM).
    unawaited(_triggerPreviewStepSfx());
    _previewStepTimer = Timer.periodic(const Duration(milliseconds: 375), (_) {
      if (!_isPreviewing || _isSessionActive) return;
      unawaited(_triggerPreviewStepSfx());
    });

    final totalMs = duration.inMilliseconds.clamp(500, 60000);
    const tickMs = 50;
    var elapsedMs = 0;
    _previewProgressTimer = Timer.periodic(
      const Duration(milliseconds: tickMs),
      (timer) {
        if (!_isPreviewing || _isSessionActive) {
          timer.cancel();
          return;
        }
        elapsedMs += tickMs;
        final next = (elapsedMs / totalMs).clamp(0.0, 1.0);
        _previewProgress = next;
        previewProgressNotifier.value = next;
        if (elapsedMs >= totalMs) {
          timer.cancel();
          unawaited(stopPreview());
        }
      },
    );
  }

  /// Stops any active audition preview and resets preview progress to `0.0`.
  Future<void> stopPreview() async {
    _previewProgressTimer?.cancel();
    _previewProgressTimer = null;
    _previewStepTimer?.cancel();
    _previewStepTimer = null;
    if (!_isPreviewing) return;

    _previewToken++;
    _isPreviewing = false;
    _previewProgress = 0.0;
    isPreviewingNotifier.value = false;
    previewProgressNotifier.value = 0.0;

    if (!_isSessionActive) {
      _primaryVolume = 0.0;
      _secondaryVolume = 0.0;
      await _stopLoops();
      if (!_isSessionActive && !_isPreviewing) await _focus.abandon();
    }
  }

  Future<void> _triggerPreviewStepSfx() async {
    final assets = _activePack.stepSfxAssets;
    if (_activePack.stepSfxMode == StepSfxMode.off || assets.isEmpty) {
      return;
    }
    _previewStepCounter++;
    final (assetPath, rate) = switch (_activePack.stepSfxMode) {
      StepSfxMode.off => ('', 1.0),
      StepSfxMode.single => (assets.first, 1.0),
      StepSfxMode.alternating => (
        assets[(_previewStepCounter - 1) % assets.length],
        1.0,
      ),
      StepSfxMode.roundRobin => (
        assets[(_previewStepCounter - 1) % assets.length],
        1.0,
      ),
      StepSfxMode.microPitchAlternating => (
        assets.first,
        _previewStepCounter.isOdd ? 1.0 : _activePack.rightStepPitchRate,
      ),
    };
    if (assetPath.isNotEmpty) {
      await _sfx.play(assetPath, rate: rate, volume: 0.92);
    }
  }

  /// Starts audio layers for a new running session.
  Future<void> startSession({double initialCadenceSpm = 0.0}) async {
    final previewStopped = stopPreview();
    final token = ++_sessionToken;
    _lifecycleToken++;
    _cancelTimers();
    _isSessionActive = true;
    _isPaused = false;
    _resumeMusicOnGain = false;
    musicInterruptedNotifier.value = false;
    _belowExitSinceMs = null;
    _inJoggingZone = initialCadenceSpm >= joggingEntrySpm;
    _stepCounter = 0;

    await previewStopped;
    await _sfx.preload(_activePack.stepSfxAssets);
    if (token != _sessionToken) return;
    await _claimFocus();
    if (token != _sessionToken) return;
    _keepOutputOn(true);
    await _startLayersForActivePack(token);
  }

  /// Pauses active Layer 1 loops with an 800 ms smooth fadeout (`OQ-3`) and
  /// suppresses step SFX until resumed.
  Future<void> pauseSession() async {
    if (!_isSessionActive || _isPaused) return;
    _isPaused = true;
    final token = ++_lifecycleToken;
    _cancelTimers();

    final hasAudibleLoop = _primaryVolume > 0.001 || _secondaryVolume > 0.001;
    if (fadeDuration > Duration.zero && hasAudibleLoop) {
      if (_primaryVolume > 0.001) {
        _fadePrimaryTo(0.0);
      }
      if (_secondaryVolume > 0.001) {
        _fadeSecondaryTo(0.0);
      }
      _lifecycleFadeTimer = Timer(fadeDuration, () {
        if (_lifecycleToken != token || !_isPaused) return;
        unawaited(_pauseLoops());
      });
    } else {
      await _pauseLoops();
    }
  }

  /// Resumes a paused running session without resetting step parity or pack state.
  Future<void> resumeSession() async {
    if (!_isSessionActive || !_isPaused) return;
    _isPaused = false;
    if (isMusicInterrupted) {
      _resumeMusicOnGain = false;
      musicInterruptedNotifier.value = false;
      unawaited(_requestOutput());
    }
    _lifecycleToken++;
    _cancelTimers();
    await _resumeLoops();
    if (_isSilenced || !_isSessionActive) return;
    _applyCurrentZoneVolumes(immediate: false);
  }

  /// Stops all active loops and timers at session end with an 800 ms smooth fadeout (`OQ-3`).
  Future<void> stopSession() async {
    final hadAudibleLoop = _primaryVolume > 0.001 || _secondaryVolume > 0.001;
    final token = ++_lifecycleToken;
    _sessionToken++;
    _cancelTimers();
    _keepOutputOn(false);
    _isSessionActive = false;
    _isPaused = false;
    _resumeMusicOnGain = false;
    musicInterruptedNotifier.value = false;
    _inJoggingZone = false;
    _belowExitSinceMs = null;
    _dualStemStartedAtMs = null;

    if (fadeDuration > Duration.zero && hadAudibleLoop) {
      if (_primaryVolume > 0.001) {
        _fadePrimaryTo(0.0);
      }
      if (_secondaryVolume > 0.001) {
        _fadeSecondaryTo(0.0);
      }
      _lifecycleFadeTimer = Timer(fadeDuration, () {
        if (_lifecycleToken != token || _isSessionActive || _isPreviewing) {
          return;
        }
        unawaited(_stopLoops());
        unawaited(_focus.abandon());
      });
    } else {
      _primaryVolume = 0.0;
      _secondaryVolume = 0.0;
      await _stopLoops();
      if (!_isSessionActive && !_isPreviewing) await _focus.abandon();
    }
  }

  /// Switches to another Sound Pack immediately with zero session interruption
  /// (`docs/PRD-MVP.md` FR-4.2: does not reset steps, timers, or foreground service).
  Future<void> switchPack(SoundPackId packId) async {
    if (_activePack.id == packId) return;
    final previewStopped = stopPreview();
    final request = ++_switchToken;
    _activePack = StradioSoundPack.byId(packId);
    await previewStopped;
    await _sfx.preload(_activePack.stepSfxAssets);

    // A newer pack choice or the end of the run makes this one outdated.
    if (request != _switchToken || !_isSessionActive) return;

    final token = ++_sessionToken;
    _lifecycleToken++;
    _cancelTimers();
    _dualStemStartedAtMs = null;
    _primaryVolume = 0.0;
    _secondaryVolume = 0.0;
    await _stopLoops();
    if (token != _sessionToken) return;
    if (!_isSilenced) await _claimFocus();
    if (token != _sessionToken) return;
    await _startLayersForActivePack(token);
  }

  /// Called on every confirmed footstrike from `StepDetector` (A1).
  Future<void> onStepDetected({required double cadenceSpm}) async {
    if (!_isSessionActive || _isSilenced) return;

    _stepCounter++;
    updateCadence(cadenceSpm);

    final assets = _activePack.stepSfxAssets;
    if (_activePack.stepSfxMode == StepSfxMode.off || assets.isEmpty) {
      return;
    }

    final (assetPath, rate) = switch (_activePack.stepSfxMode) {
      StepSfxMode.off => ('', 1.0),
      StepSfxMode.single => (assets.first, 1.0),
      StepSfxMode.alternating => (
        // Odd steps (1, 3, 5...) -> left (index 0); even steps (2, 4...) -> right (index 1)
        assets[(_stepCounter - 1) % assets.length],
        1.0,
      ),
      StepSfxMode.roundRobin => (
        assets[(_stepCounter - 1) % assets.length],
        1.0,
      ),
      StepSfxMode.microPitchAlternating => (
        assets.first,
        _stepCounter.isOdd ? 1.0 : _activePack.rightStepPitchRate,
      ),
    };

    if (assetPath.isNotEmpty) {
      await _sfx.play(assetPath, rate: rate);
    }
  }

  /// Evaluates live cadence (SPM) for jogging-zone hysteresis.
  /// Call both on step events and periodically (e.g. every 1s) so hysteresis exits
  /// cleanly even if the runner slows to a complete stop.
  void updateCadence(double cadenceSpm) {
    if (!_isSessionActive || _isSilenced) return;

    if (_activePack.backgroundMode != BackgroundLayerMode.joggingZoneOnly &&
        _activePack.backgroundMode != BackgroundLayerMode.dualStemBarAligned) {
      return;
    }

    final nowMs = _clockMs();
    if (!_inJoggingZone) {
      if (cadenceSpm >= joggingEntrySpm) {
        _inJoggingZone = true;
        _belowExitSinceMs = null;
        _onEnterJoggingZone(nowMs);
      }
    } else {
      if (cadenceSpm < joggingExitSpm) {
        _belowExitSinceMs ??= nowMs;
        if (nowMs - _belowExitSinceMs! >= joggingExitHoldMs) {
          _inJoggingZone = false;
          _belowExitSinceMs = null;
          _onExitJoggingZone();
        }
      } else {
        // Above 120 SPM cancels exit countdown (hysteresis band 120..130 SPM).
        _belowExitSinceMs = null;
      }
    }
  }

  Future<void> _startDualStems({
    required String walkAsset,
    required String jogAsset,
    required double primaryVolume,
    required double secondaryVolume,
  }) async {
    final p = _primaryLoop;
    final s = _secondaryLoop;
    if (p is SoLoudLoopBackend && s is SoLoudLoopBackend) {
      await SoLoudLoopBackend.startSyncedPair(
        primary: p,
        secondary: s,
        primaryAsset: walkAsset,
        secondaryAsset: jogAsset,
        primaryVolume: primaryVolume,
        secondaryVolume: secondaryVolume,
      );
      return;
    }
    await Future.wait([
      _primaryLoop.startLoop(walkAsset, volume: primaryVolume),
      _secondaryLoop.startLoop(jogAsset, volume: secondaryVolume),
    ]);
  }

  /// Starts the active pack's loops and stops any loop it does not use. Runs
  /// inside [_enqueueLoop].
  Future<void> _playLoops({
    double? primaryVolume,
    double? secondaryVolume,
  }) async {
    final primaryAsset = primaryVolume == null
        ? null
        : _activePack.primaryLoopAsset;
    final secondaryAsset = secondaryVolume == null
        ? null
        : _activePack.secondaryLoopAsset;
    _primaryVolume = primaryAsset == null ? 0.0 : primaryVolume!;
    _secondaryVolume = secondaryAsset == null ? 0.0 : secondaryVolume!;

    if (primaryAsset == null && _primaryLoaded) await _primaryLoop.stop();
    if (secondaryAsset == null && _secondaryLoaded) await _secondaryLoop.stop();
    _primaryLoaded = primaryAsset != null;
    _secondaryLoaded = secondaryAsset != null;

    if (primaryAsset != null && secondaryAsset != null) {
      await _startDualStems(
        walkAsset: primaryAsset,
        jogAsset: secondaryAsset,
        primaryVolume: _primaryVolume,
        secondaryVolume: _secondaryVolume,
      );
    } else if (primaryAsset != null) {
      await _primaryLoop.startLoop(primaryAsset, volume: _primaryVolume);
    }
  }

  Future<void> _startLayersForActivePack(int token) => _enqueueLoop(() async {
    if (token != _sessionToken) return;
    final zoneVolume = _inJoggingZone ? 1.0 : 0.0;
    switch (_activePack.backgroundMode) {
      case BackgroundLayerMode.silent:
        await _playLoops();
      case BackgroundLayerMode.joggingZoneOnly:
        await _playLoops(primaryVolume: zoneVolume);
      case BackgroundLayerMode.dualStemBarAligned:
        _dualStemStartedAtMs = _clockMs();
        await _playLoops(primaryVolume: 1.0, secondaryVolume: zoneVolume);
      case BackgroundLayerMode.continuous:
        await _playLoops(primaryVolume: 1.0);
    }
    if (token == _sessionToken && _isSilenced) {
      await _primaryLoop.pause();
      await _secondaryLoop.pause();
    }
  });

  void _onEnterJoggingZone(int nowMs) {
    if (_activePack.backgroundMode == BackgroundLayerMode.joggingZoneOnly) {
      _fadePrimaryTo(1.0);
    } else if (_activePack.backgroundMode ==
        BackgroundLayerMode.dualStemBarAligned) {
      _barAlignTimer?.cancel();
      final delayMs = _msUntilNextBar(nowMs);
      if (delayMs <= 0) {
        _fadeSecondaryTo(1.0);
      } else {
        _barAlignTimer = Timer(Duration(milliseconds: delayMs), () {
          if (_isSessionActive && !_isSilenced && _inJoggingZone) {
            _fadeSecondaryTo(1.0);
          }
        });
      }
    }
  }

  void _onExitJoggingZone() {
    _barAlignTimer?.cancel();
    if (_activePack.backgroundMode == BackgroundLayerMode.joggingZoneOnly) {
      _fadePrimaryTo(0.0);
    } else if (_activePack.backgroundMode ==
        BackgroundLayerMode.dualStemBarAligned) {
      _fadeSecondaryTo(0.0);
    }
  }

  void _applyCurrentZoneVolumes({required bool immediate}) {
    switch (_activePack.backgroundMode) {
      case BackgroundLayerMode.silent:
        return;
      case BackgroundLayerMode.joggingZoneOnly:
        final target = _inJoggingZone ? 1.0 : 0.0;
        if (immediate) {
          _primaryVolume = target;
          unawaited(_enqueueLoop(() => _primaryLoop.setVolume(target)));
        } else {
          _fadePrimaryTo(target);
        }
      case BackgroundLayerMode.dualStemBarAligned:
        final secondaryTarget = _inJoggingZone ? 1.0 : 0.0;
        if (immediate) {
          _primaryVolume = 1.0;
          _secondaryVolume = secondaryTarget;
          unawaited(_enqueueLoop(() => _primaryLoop.setVolume(1.0)));
          unawaited(
            _enqueueLoop(() => _secondaryLoop.setVolume(secondaryTarget)),
          );
        } else {
          _fadePrimaryTo(1.0);
          _fadeSecondaryTo(secondaryTarget);
        }
      case BackgroundLayerMode.continuous:
        if (immediate) {
          _primaryVolume = 1.0;
          unawaited(_enqueueLoop(() => _primaryLoop.setVolume(1.0)));
        } else {
          _fadePrimaryTo(1.0);
        }
    }
  }

  int _msUntilNextBar(int nowMs) {
    final barMs = _activePack.barDurationMs;
    final startedAt = _dualStemStartedAtMs;
    if (barMs == null || barMs <= 0 || startedAt == null) return 0;
    final elapsed = nowMs - startedAt;
    if (elapsed <= 0) return 0;
    final mod = elapsed % barMs;
    return mod == 0 ? 0 : barMs - mod;
  }

  void _fadePrimaryTo(double target) {
    _primaryVolume = target;
    if (fadeDuration <= Duration.zero) {
      unawaited(_enqueueLoop(() => _primaryLoop.setVolume(target)));
    } else {
      unawaited(
        _enqueueLoop(() => _primaryLoop.fadeVolume(target, fadeDuration)),
      );
    }
  }

  void _fadeSecondaryTo(double target) {
    _secondaryVolume = target;
    if (fadeDuration <= Duration.zero) {
      unawaited(_enqueueLoop(() => _secondaryLoop.setVolume(target)));
    } else {
      unawaited(
        _enqueueLoop(() => _secondaryLoop.fadeVolume(target, fadeDuration)),
      );
    }
  }

  void _cancelTimers() {
    _barAlignTimer?.cancel();
    _barAlignTimer = null;
    _lifecycleFadeTimer?.cancel();
    _lifecycleFadeTimer = null;
    _previewProgressTimer?.cancel();
    _previewProgressTimer = null;
    _previewStepTimer?.cancel();
    _previewStepTimer = null;
  }

  Future<void> dispose() async {
    _lifecycleToken++;
    _sessionToken++;
    _switchToken++;
    if (_isSessionActive) _keepOutputOn(false);
    _isSessionActive = false;
    _focus.setListener(null);
    await stopPreview();
    _previewToken++;
    _cancelTimers();
    await _enqueueLoop(() async {
      await _primaryLoop.dispose();
      await _secondaryLoop.dispose();
    });
    await _sfx.dispose();
    await _focus.abandon();
  }
}
