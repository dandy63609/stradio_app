import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/stradio_strings.dart';
import '../../models/experiment_models.dart';
import '../../models/sound_pack.dart';
import '../../services/audio_engine_service.dart';
import '../../services/foreground_notification_service.dart';
import '../../services/posthog_service.dart';
import '../../services/preferences_service.dart';
import '../../services/recording_repository.dart';
import '../../services/recording_service.dart';
import '../../theme/stradio_theme.dart';
import '../../widgets/daylight_settings_sheet.dart';
import '../../widgets/earphones_recommendation_modal.dart';
import '../../widgets/glass_action_track.dart';
import '../../widgets/glass_surface.dart';
import '../../widgets/motion/motion.dart';
import '../../widgets/motion/reveal_route.dart';
import '../../widgets/motion/rolling_number.dart';
import '../../widgets/target_calibration_sheet.dart';
import '../../widgets/stradio_loading.dart';
import 'active_run_screen.dart';
import 'run_recovery.dart';

/// Surface 1: Pre-Run Ignition (`Phase 5` — Artsy ICM B&W Hero + 2-Column Bento Glass Deck).
///
/// - Full-bleed editorial ICM monochrome runner backdrop (`assets/images/runner_bw_artsy_icm.jpg`).
/// - Preserves existing floating top header (`Stradio` halo pill + Settings & Run Target buttons).
/// - Dark smoked glass `100 HZ IMU • STRIDE AUDIO` pill above a translucent frosted glass tray
///   housing the 2-column Bento cards (`Sound` + `Cadence`), live sensor status caption, and the
///   smoked glass [SwipeToConfirm] `Swipe to start` track (swipe-only).
class PreRunIgnitionScreen extends StatefulWidget {
  const PreRunIgnitionScreen({
    super.key,
    this.store,
    this.recordingService,
    this.postHogService,
    this.foregroundService,
    this.audioEngine,
    this.initialProfile,
    this.initialSoundPackId,
    this.showFirstLaunchModal,
    this.showIntro = false,
  });

  final RecordingStore? store;
  final RecordingService? recordingService;
  final PostHogTelemetryService? postHogService;
  final ForegroundNotificationService? foregroundService;
  final StradioAudioEngine? audioEngine;
  final StradioUserProfile? initialProfile;
  final SoundPackId? initialSoundPackId;

  /// Overrides persisted `has_seen_audio_recommendation` when provided (useful for tests).
  final bool? showFirstLaunchModal;

  /// Plays the opening animation above this screen while it gets ready.
  final bool showIntro;

  @override
  State<PreRunIgnitionScreen> createState() => _PreRunIgnitionScreenState();
}

class _PreRunIgnitionScreenState extends State<PreRunIgnitionScreen>
    with TickerProviderStateMixin {
  /// Time a sheet needs to leave, so new values roll in when they can be seen.
  static const Duration _sheetGone = Duration(milliseconds: 180);

  static const String _runnerBackdropAsset =
      'assets/images/runner_bw_artsy_icm.jpg';

  late final RecordingStore _store;
  late final PostHogTelemetryService _postHogService;
  late final StradioAudioEngine _audioEngine;
  late final bool _ownsAudioEngine;
  late StradioUserProfile _profile;
  late SoundPackId _selectedPackId;
  late int _targetPaceSec;
  late double _targetDistanceKm;
  bool _isPackDeckExpanded = false;
  bool _launching = false;
  late bool _introVisible = widget.showIntro;
  bool _inviteToStart = false;
  double _lastPreviewProgress = 0;
  final Completer<void> _heroReady = Completer<void>();

  @override
  void initState() {
    super.initState();
    _store = widget.store ?? FileRecordingStore();
    _profile =
        widget.initialProfile ?? StradioPreferencesService.loadUserProfile();
    _postHogService =
        widget.postHogService ??
        PostHogTelemetryService(enabled: _profile.analyticsEnabled);
    _postHogService.setEnabled(_profile.analyticsEnabled);
    _selectedPackId =
        widget.initialSoundPackId ??
        StradioPreferencesService.loadActiveSoundPackId();
    _targetPaceSec = StradioPreferencesService.loadTargetPaceSecondsPerKm();
    _targetDistanceKm = StradioPreferencesService.loadTargetDistanceKm();

    _ownsAudioEngine = widget.audioEngine == null;
    _audioEngine =
        widget.audioEngine ?? StradioAudioEngine(initialPack: _selectedPackId);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!_introVisible) {
        unawaited(_welcome());
        return;
      }
      unawaited(
        precacheImage(
          const AssetImage(_runnerBackdropAsset),
          context,
          onError: (_, _) {},
        ).whenComplete(_heroReady.complete),
      );
    });
  }

  @override
  void dispose() {
    if (_ownsAudioEngine) {
      unawaited(_audioEngine.dispose());
    } else {
      unawaited(_audioEngine.stopPreview());
    }
    super.dispose();
  }

  void _onIntroDone() {
    if (!mounted) return;
    setState(() => _introVisible = false);
    unawaited(_welcome());
  }

  /// First an unfinished run, if there is one, then the earphones tip.
  Future<void> _welcome() async {
    await offerRunRecovery(
      context,
      store: _store,
      postHogService: _postHogService,
      parameters: AlgorithmParameters.forSensitivity(
        StradioPreferencesService.loadStrideSensitivity(),
      ),
      soundPackId: _selectedPackId,
      language: _profile.language,
      userHeightCm: _profile.validHeightCm,
    );
    if (mounted) await _maybeShowEarphonesModal();
    // Last, so that nothing covers the light on the button.
    if (mounted) setState(() => _inviteToStart = true);
  }

  Future<void> _maybeShowEarphonesModal() async {
    final shouldShow = widget.showFirstLaunchModal ?? true;
    if (!shouldShow || !mounted) return;

    await EarphonesRecommendationModal.show(
      context,
      language: _profile.language,
      onDismissed: () {
        unawaited(
          StradioPreferencesService.setHasSeenAudioRecommendation(true),
        );
      },
    );
  }

  Future<void> _togglePreview() async {
    HapticFeedback.selectionClick();
    if (_audioEngine.isPreviewing) {
      await _audioEngine.stopPreview();
    } else {
      await _audioEngine.startPreview(packId: _selectedPackId);
    }
    if (mounted) setState(() {});
  }

  void _selectPack(SoundPackId id) {
    HapticFeedback.selectionClick();
    final wasPreviewing = _audioEngine.isPreviewing;
    setState(() {
      _selectedPackId = id;
      _isPackDeckExpanded = false;
    });
    unawaited(StradioPreferencesService.saveActiveSoundPackId(id));
    unawaited(_audioEngine.switchPack(id));
    if (wasPreviewing) {
      unawaited(_audioEngine.startPreview(packId: id));
    }
  }

  Future<void> _openSettings() async {
    await DaylightSettingsSheet.show(
      context,
      profile: _profile,
      onUpdateProfile: (updated) {
        setState(() => _profile = updated);
        _postHogService.setEnabled(updated.analyticsEnabled);
        unawaited(StradioPreferencesService.saveUserProfile(updated));
      },
      onShowEarphoneGuide: () {
        if (!mounted) return;
        unawaited(
          EarphonesRecommendationModal.show(
            context,
            language: _profile.language,
            onDismissed: () {
              unawaited(
                StradioPreferencesService.setHasSeenAudioRecommendation(true),
              );
            },
          ),
        );
      },
      onClearHistory: () async {
        await _store.clearAll();
      },
    );
  }

  Future<void> _openTargetCalibration() async {
    final activePack = StradioSoundPack.byId(_selectedPackId);
    await TargetCalibrationSheet.show(
      context,
      initialPaceSecondsPerKm: _targetPaceSec,
      initialDistanceKm: _targetDistanceKm,
      activePack: activePack,
      language: _profile.language,
      onApply: (paceSec, distanceKm) {
        if (!mounted) return;
        setState(() {
          _targetPaceSec = paceSec;
          _targetDistanceKm = distanceKm;
        });
      },
    );
  }

  Future<void> _startRun(Offset from) async {
    if (_launching) return;
    _launching = true;
    HapticFeedback.mediumImpact();
    await _audioEngine.stopPreview();

    final pack = StradioSoundPack.byId(_selectedPackId);
    final derivedTargetBpm = StradioSoundPack.estimateCadenceFromPace(
      _targetPaceSec,
    ).round();
    final labSettings = StradioPreferencesService.loadLabSettings().copyWith(
      participantId: _profile.effectiveNickname,
      primaryAlgorithm: ThresholdAlgorithm.adaptiveMidpoint,
      targetBpm: derivedTargetBpm,
    );

    if (!mounted) {
      _launching = false;
      return;
    }

    await Navigator.of(context).push<void>(
      RevealPageRoute<void>(
        origin: from,
        builder: (_) => ActiveRunScreen(
          store: _store,
          recordingService: widget.recordingService,
          postHogService: _postHogService,
          foregroundService: widget.foregroundService,
          audioEngine: _audioEngine,
          initialSoundPackId: pack.id,
          initialLabSettings: labSettings,
          userHeightCm: _profile.validHeightCm,
          language: _profile.language,
          autoStart: true,
        ),
      ),
    );

    _launching = false;
  }

  Widget _buildPreviewProgress() => ValueListenableBuilder<double>(
    valueListenable: _audioEngine.previewProgressNotifier,
    builder: (_, progress, _) {
      // Keeps its length while it fades out.
      if (_audioEngine.isPreviewing) _lastPreviewProgress = progress;
      return Padding(
        padding: const EdgeInsets.only(top: 3),
        child: ClipRRect(
          key: const Key('pre_run_preview_progress_bar'),
          borderRadius: BorderRadius.circular(StradioRadii.full),
          child: LinearProgressIndicator(
            value: _lastPreviewProgress.clamp(0.0, 1.0),
            minHeight: 3,
            backgroundColor: StradioColors.borderSubtle,
            valueColor: const AlwaysStoppedAnimation<Color>(
              StradioColors.sonicCoral,
            ),
          ),
        ),
      );
    },
  );

  bool get _isIndonesian => _profile.language == AppLanguage.id;

  String _shortModeSubtitle(StradioSoundPack pack) =>
      switch (pack.backgroundMode) {
        BackgroundLayerMode.joggingZoneOnly =>
          _isIndonesian ? 'Musik mulai 130 spm' : 'Music from 130 spm',
        BackgroundLayerMode.dualStemBarAligned =>
          _isIndonesian ? 'Musik, 140 bpm' : 'Music, 140 bpm',
        BackgroundLayerMode.continuous =>
          _isIndonesian ? 'Musik, 132 bpm' : 'Music, 132 bpm',
        BackgroundLayerMode.silent =>
          _isIndonesian ? 'Hanya bunyi langkah' : 'Step sounds only',
      };

  @override
  Widget build(BuildContext context) {
    final s = StradioStrings.of(_profile.language);
    final isId = _profile.language == AppLanguage.id;
    final activePack = StradioSoundPack.byId(_selectedPackId);
    final targetSpm = StradioSoundPack.estimateCadenceFromPace(_targetPaceSec)
        .round();
    final syncIntegrity = activePack.computeSyncIntegrity(
      targetPaceSecondsPerKm: _targetPaceSec,
    );
    final media = MediaQuery.of(context);
    final topInset = media.padding.top;
    final bottomInset = media.padding.bottom;

    final page = Scaffold(
      backgroundColor: StradioColors.warmIvory,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // 1. Full-Bleed Artsy ICM B&W Runner Hero Background
              Positioned.fill(
                key: const Key('pre_run_open_waveform_hero'),
                child: Image.asset(
                  _runnerBackdropAsset,
                  fit: BoxFit.cover,
                  alignment: Alignment.topCenter,
                  errorBuilder: (_, _, _) =>
                      const ColoredBox(color: StradioColors.warmIvory),
                ),
              ),

              // Coral and violet aura plus Warm Ivory wash (HTML preview card 07)
              const Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _HeroAuraPainter()),
                  ),
                ),
              ),

              // 2. Floating Top Header (unchanged Stradio pill + Settings & Run Target buttons)
              Positioned(
                top: topInset + 10,
                left: 18,
                right: 18,
                child: SizedBox(
                  height: 44,
                  child: Stack(
                    // Very narrow phones have no room for a centred name.
                    alignment: media.size.width < 360
                        ? Alignment.centerLeft
                        : Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      GlassSurface(
                        backdrop: GlassBackdrop.runnerPhoto,
                        borderRadius: BorderRadius.circular(StradioRadii.full),
                        padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // The preview's mark fills 39% of its 20px box.
                            Image.asset(
                              'assets/images/stradio-logo.png',
                              width: 20,
                              height: 8,
                              cacheHeight: 48,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.graphic_eq_rounded,
                                size: 18,
                                color: StradioColors.sonicCoral,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Text(
                              'Stradio',
                              style: StradioTypography.headingSmall(
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 0,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _FrostedCircleIconButton(
                              buttonKey: const Key('pre_run_settings_button'),
                              icon: Icons.settings_outlined,
                              tooltip: s.settingsTitle,
                              onTap: _openSettings,
                            ),
                            const SizedBox(width: 8),
                            _FrostedCircleIconButton(
                              buttonKey: const Key('pre_run_sensor_button'),
                              icon: Icons.flag_outlined,
                              tooltip: s.targetCalibrationTitle,
                              onTap: _openTargetCalibration,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 3. Lower Anchored Smoked IMU Pill + Translucent Bento Liquid Glass Deck
              Positioned(
                left: 14,
                right: 14,
                bottom: 16 + bottomInset,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // What the app does, in one line
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: StradioColors.midnight.withValues(alpha: 0.76),
                        borderRadius: BorderRadius.circular(StradioRadii.full),
                      ),
                      child: CustomPaint(
                        painter: const SmokedGlassLight(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: StradioColors.sonicCoral,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    isId
                                        ? 'Musik mengikuti langkahmu'
                                        : 'Music that follows your steps',
                                    style: StradioTypography.metricLabel(
                                      color: StradioColors.textOnDark,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Suspended Bento Liquid Glass Deck (houses Sound + Cadence + Swipe to start)
                    _buildBentoGlassDeck(
                      activePack: activePack,
                      targetSpm: targetSpm,
                      syncIntegrity: syncIntegrity,
                      isId: isId,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        page,
        if (_introVisible)
          StradioIntro(
            key: const Key('stradio_intro'),
            ready: _heroReady.future,
            onDone: _onIntroDone,
          ),
      ],
    );
  }

  Widget _buildBentoGlassDeck({
    required StradioSoundPack activePack,
    required int targetSpm,
    required double syncIntegrity,
    required bool isId,
  }) {
    return GlassSurface(
      backdrop: GlassBackdrop.runnerPhoto,
      borderRadius: BorderRadius.circular(34),
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Upward-expanding 6 Sound Pack Selector Popover
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.bottomCenter,
            child: _isPackDeckExpanded
                ? Container(
                    key: const Key('pre_run_expanded_pack_list'),
                    margin: const EdgeInsets.only(bottom: 10),
                    constraints: const BoxConstraints(maxHeight: 210),
                    decoration: BoxDecoration(
                      color: StradioColors.surfaceCard.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.90),
                      ),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(6),
                      itemCount: StradioSoundPack.catalog.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (_, index) {
                        final pack = StradioSoundPack.catalog[index];
                        final selected = pack.id == _selectedPackId;
                        return Material(
                          color: selected
                              ? StradioColors.glowCoralSoft
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            key: Key('pre_run_pack_${pack.code}'),
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _selectPack(pack.id),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pack.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: StradioTypography.pillBadge(),
                                        ),
                                        Text(
                                          pack.producerCredit != null
                                              ? '${pack.categoryLabel} · ${pack.producerCredit}'
                                              : pack.categoryLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style:
                                              StradioTypography.metricLabel(),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (selected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      size: 18,
                                      color: StradioColors.textAccentDeep,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // 2-Column Bento Cards: Left Sound Card | Right Cadence Card
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Left Bento Card: Sound
                Expanded(
                  child: GlassSurface.inset(
                    borderRadius: BorderRadius.circular(24),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                isId ? 'Suara' : 'Sound',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: StradioTypography.metricLabel(
                                  color: StradioColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: StradioColors.glowCoralSoft,
                                    borderRadius: BorderRadius.circular(
                                      StradioRadii.full,
                                    ),
                                  ),
                                  child: Text(
                                    isId ? '6 paket' : '6 packs',
                                    style: StradioTypography.microCap(
                                      color: StradioColors.textAccentDeep,
                                    ).copyWith(letterSpacing: 0),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          activePack.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: StradioTypography.headingSmall(fontSize: 15)
                              .copyWith(height: 1.15),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _shortModeSubtitle(activePack),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: StradioTypography.metricLabel().copyWith(
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),

                        // 9-Bar Colorful Equalizer Preview
                        ValueListenableBuilder<double>(
                          valueListenable: _audioEngine.previewProgressNotifier,
                          builder: (_, progress, _) => _BentoEqPreview(
                            active: _audioEngine.isPreviewing,
                            progress: progress,
                          ),
                        ),
                        const SizedBox(height: 4),

                        // Audition + Expand Dropdown Combined Obsidian Capsule
                        ValueListenableBuilder<bool>(
                          valueListenable: _audioEngine.isPreviewingNotifier,
                          // 44 high for the finger, 36 high for the eye.
                          builder: (_, previewing, _) => PressScale(
                            child: SizedBox(
                              height: 44,
                              child: Stack(
                                children: [
                                  Positioned.fill(
                                    top: 4,
                                    bottom: 4,
                                    child: CustomPaint(
                                      foregroundPainter:
                                          const SmokedGlassLight(),
                                      child: AnimatedContainer(
                                        duration: StradioMotion.swap,
                                        curve: StradioMotion.out,
                                        decoration: BoxDecoration(
                                          color: previewing
                                              ? StradioColors.textAccentDeep
                                              : StradioColors.midnight,
                                          borderRadius: BorderRadius.circular(
                                            StradioRadii.full,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned.fill(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        Expanded(
                                          child: InkWell(
                                            key: const Key(
                                              'pre_run_preview_audio_button',
                                            ),
                                            borderRadius:
                                                const BorderRadius.horizontal(
                                                  left: Radius.circular(999),
                                                ),
                                            onTap: _togglePreview,
                                            child: Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                  ),
                                              child: SwapFade(
                                                child: Row(
                                                  key: ValueKey(previewing),
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.center,
                                                  children: [
                                                    Icon(
                                                      previewing
                                                          ? Icons.stop_rounded
                                                          : Icons
                                                                .equalizer_rounded,
                                                      size: 15,
                                                      color: previewing
                                                          ? StradioColors
                                                                .textOnDark
                                                          : StradioColors
                                                                .sonicCoral,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Flexible(
                                                      child: FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        alignment:
                                                            Alignment.center,
                                                        child: Text(
                                                          previewing
                                                              ? 'Stop'
                                                              : (isId
                                                                    ? 'Dengar'
                                                                    : 'Listen'),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style:
                                                              StradioTypography.microCap(
                                                                color: StradioColors
                                                                    .textOnDark,
                                                              ).copyWith(
                                                                fontSize: 12,
                                                                letterSpacing:
                                                                    0,
                                                              ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        Center(
                                          child: Container(
                                            width: 1,
                                            height: 16,
                                            color: Colors.white.withValues(
                                              alpha: 0.18,
                                            ),
                                          ),
                                        ),
                                        InkWell(
                                          key: const Key(
                                            'pre_run_timbre_dropdown_button',
                                          ),
                                          borderRadius:
                                              const BorderRadius.horizontal(
                                                right: Radius.circular(999),
                                              ),
                                          onTap: () {
                                            HapticFeedback.selectionClick();
                                            setState(
                                              () => _isPackDeckExpanded =
                                                  !_isPackDeckExpanded,
                                            );
                                          },
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 13,
                                              vertical: 12,
                                            ),
                                            child: Icon(
                                              _isPackDeckExpanded
                                                  ? Icons
                                                        .keyboard_arrow_up_rounded
                                                  : Icons
                                                        .keyboard_arrow_down_rounded,
                                              size: 18,
                                              color: StradioColors.textOnDark,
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
                        ),

                        // 10s Audio Preview Progress Line Bar
                        ValueListenableBuilder<bool>(
                          valueListenable: _audioEngine.isPreviewingNotifier,
                          // Its room is always there, so the card stays put.
                          builder: (_, previewing, _) => SizedBox(
                            height: 6,
                            child: AnimatedSwitcher(
                              duration: StradioMotion.reduced(context)
                                  ? Duration.zero
                                  : StradioMotion.swap,
                              child: !previewing
                                  ? const SizedBox.shrink()
                                  : _buildPreviewProgress(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Right Bento Card: Cadence (tappable -> Run & Rhythm Target)
                Expanded(
                  child: PressScale(
                    scale: 0.98,
                    child: GlassSurface.inset(
                      borderRadius: BorderRadius.circular(24),
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: _openTargetCalibration,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      flex: 2,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          isId ? 'Kadensi' : 'Cadence',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: StradioTypography.metricLabel(
                                            color: StradioColors.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      flex: 3,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: StradioColors.glowVioletSoft,
                                            borderRadius: BorderRadius.circular(
                                              StradioRadii.full,
                                            ),
                                          ),
                                          child: RollingNumber(
                                            isId
                                                ? '${syncIntegrity.round()}% cocok'
                                                : '${syncIntegrity.round()}% match',
                                            delay: _sheetGone,
                                            style: StradioTypography.microCap(
                                              color: StradioColors.twilightPlum,
                                            ).copyWith(letterSpacing: 0),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      RollingNumber(
                                        '$targetSpm',
                                        delay: _sheetGone,
                                        style: StradioTypography.metricHero(
                                          fontSize: 38,
                                        ).copyWith(fontWeight: FontWeight.w700),
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'spm',
                                        style: StradioTypography.metricLabel(),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const SizedBox(
                                  height: 26,
                                  child: CustomPaint(
                                    painter: _MiniCadencePulsePainter(),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Divider(
                                  height: 1,
                                  color: StradioColors.borderSubtle,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          'Target pace',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: StradioTypography.metricLabel()
                                              .copyWith(fontSize: 11),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '${StradioSoundPack.formatPace(_targetPaceSec)} /km',
                                        style: StradioTypography.pillBadge(
                                          color: StradioColors.textPrimary,
                                        ).copyWith(fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          SwipeToConfirm(
            key: const Key('swipe_to_start_pill'),
            label: isId ? 'Geser untuk mulai' : 'Swipe to start',
            onConfirmed: _startRun,
            invite: _inviteToStart,
          ),
        ],
      ),
    );
  }
}

class _HeroAuraPainter extends CustomPainter {
  const _HeroAuraPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    void bloom(double x, double y, double reach, Color color) {
      final center = Offset(size.width * x, size.height * y);
      final far = Offset(x > 0.5 ? 0 : size.width, y > 0.5 ? 0 : size.height);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(
            center,
            (far - center).distance * reach,
            [color, color.withValues(alpha: 0)],
          ),
      );
    }

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.18, 0.78, 1],
          colors: [
            StradioColors.warmIvory.withValues(alpha: 0.45),
            StradioColors.warmIvory.withValues(alpha: 0),
            StradioColors.warmIvory.withValues(alpha: 0),
            StradioColors.warmIvory.withValues(alpha: 0.42),
          ],
        ).createShader(rect),
    );
    bloom(0.14, 0.58, 0.48, StradioColors.rhythmViolet.withValues(alpha: 0.18));
    bloom(0.82, 0.22, 0.44, StradioColors.sonicCoral.withValues(alpha: 0.16));
  }

  @override
  bool shouldRepaint(_HeroAuraPainter oldDelegate) => false;
}

class _BentoEqPreview extends StatelessWidget {
  const _BentoEqPreview({required this.active, required this.progress});

  static const Color _sand = Color(0xFFC4B8AB);

  final bool active;
  final double progress;

  @override
  Widget build(BuildContext context) {
    const heights = [10.0, 15.0, 13.0, 20.0, 16.0, 14.0, 18.0, 14.0, 11.0];
    const colors = [
      _sand,
      StradioColors.twilightPlum,
      StradioColors.rhythmViolet,
      StradioColors.sonicCoral,
      StradioColors.sonicCoral,
      StradioColors.rhythmViolet,
      StradioColors.twilightPlum,
      StradioColors.sonicCoral,
      _sand,
    ];
    return SizedBox(
      height: 22,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < heights.length; i++)
            Stack(
              alignment: Alignment.bottomCenter,
              children: [
                // Faint slot that shows how far the bar can rise.
                Container(
                  width: 6,
                  height: 22,
                  decoration: BoxDecoration(
                    color: StradioColors.midnight.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(StradioRadii.full),
                  ),
                ),
                AnimatedContainer(
                  // Follows the music at once, but settles softly.
                  duration: active || StradioMotion.reduced(context)
                      ? Duration.zero
                      : StradioMotion.unfold,
                  curve: StradioMotion.out,
                  width: 6,
                  height: active
                      ? (heights[i] *
                                (1 -
                                    0.35 *
                                        math.min(1, progress * 50) *
                                        (1 -
                                            math.sin(
                                              progress * math.pi * 16 + i * 0.9,
                                            ))))
                            .clamp(6.0, 22.0)
                      : heights[i],
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color.lerp(colors[i], Colors.white, 0.38)!,
                        colors[i],
                      ],
                    ),
                    borderRadius: BorderRadius.circular(StradioRadii.full),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MiniCadencePulsePainter extends CustomPainter {
  const _MiniCadencePulsePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final midY = size.height * 0.55;
    final pts = <Offset>[
      Offset(0, midY),
      Offset(size.width * 0.14, midY),
      Offset(size.width * 0.20, midY - 6),
      Offset(size.width * 0.25, midY + 7),
      Offset(size.width * 0.31, midY - 2),
      Offset(size.width * 0.44, midY),
      Offset(size.width * 0.50, midY - 10),
      Offset(size.width * 0.56, midY + 9),
      Offset(size.width * 0.62, midY - 4),
      Offset(size.width * 0.74, midY),
      Offset(size.width * 0.80, midY - 6),
      Offset(size.width * 0.86, midY + 5),
      Offset(size.width * 0.92, midY),
      Offset(size.width, midY),
    ];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    final bounds = Offset.zero & size;

    // Fine graph paper behind the pulse.
    final grid = Paint()
      ..color = StradioColors.midnight.withValues(alpha: 0.10)
      ..strokeWidth = 0.7;
    for (var i = 0; i <= 12; i++) {
      final x = size.width * i / 12;
      final length = i % 3 == 0 ? 5.0 : 2.5;
      canvas.drawLine(
        Offset(x, size.height - length),
        Offset(x, size.height),
        grid,
      );
    }
    for (var x = 0.0; x < size.width; x += 5) {
      canvas.drawLine(Offset(x, midY), Offset(x + 1.6, midY), grid);
    }

    // Soft colour between the pulse and its middle line.
    canvas
      ..drawPath(
        Path.from(path)..close(),
        Paint()
          ..shader = LinearGradient(
            colors: [
              StradioColors.twilightPlum.withValues(alpha: 0.10),
              StradioColors.sonicCoral.withValues(alpha: 0.30),
              StradioColors.rhythmViolet.withValues(alpha: 0.22),
            ],
          ).createShader(bounds),
      )
      ..drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            colors: [
              StradioColors.twilightPlum,
              StradioColors.sonicCoral,
              StradioColors.rhythmViolet,
            ],
          ).createShader(bounds)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      // Marker on the strongest beat.
      ..drawCircle(pts[6], 3.4, Paint()..color = Colors.white)
      ..drawCircle(pts[6], 2.1, Paint()..color = StradioColors.sonicCoral);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _FrostedCircleIconButton extends StatelessWidget {
  const _FrostedCircleIconButton({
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
      child: PressScale(
        scale: 0.94,
        child: GlassSurface(
          backdrop: GlassBackdrop.runnerPhoto,
          borderRadius: BorderRadius.circular(StradioRadii.full),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              key: buttonKey,
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(icon, size: 19, color: StradioColors.textPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
