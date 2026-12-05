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
import '../../widgets/target_calibration_sheet.dart';
import 'active_run_screen.dart';

/// Surface 1: Pre-Run Ignition (`Phase 5` — Artsy ICM B&W Hero + 2-Column Bento Glass Deck).
///
/// - Full-bleed editorial ICM monochrome runner backdrop (`assets/images/runner_bw_artsy_icm.jpg`).
/// - Preserves existing floating top header (`Stradio` halo pill + Settings & Run Target buttons).
/// - Dark smoked glass `100 HZ IMU • STRIDE AUDIO` pill above a translucent frosted glass tray
///   housing the 2-column Bento cards (`Sound` + `Cadence`), live sensor status caption, and the
///   existing Smoked Obsidian glassmorphism `Swipe to start` pill (swipe-only, no right orange dot).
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

  @override
  State<PreRunIgnitionScreen> createState() => _PreRunIgnitionScreenState();
}

class _PreRunIgnitionScreenState extends State<PreRunIgnitionScreen>
    with TickerProviderStateMixin {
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
  late bool _adaptiveTempoScaling;
  double _swipeProgress = 0.0;
  bool _isPackDeckExpanded = false;
  bool _launching = false;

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
    _adaptiveTempoScaling =
        StradioPreferencesService.loadAdaptiveTempoScaling();

    _ownsAudioEngine = widget.audioEngine == null;
    _audioEngine =
        widget.audioEngine ??
        StradioAudioEngine(initialPack: _selectedPackId);
    _audioEngine.setAdaptiveTempoScaling(_adaptiveTempoScaling);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _maybeShowEarphonesModal();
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

  Future<void> _maybeShowEarphonesModal() async {
    final shouldShow = widget.showFirstLaunchModal ?? true;
    if (!shouldShow || !mounted) return;

    await EarphonesRecommendationModal.show(
      context,
      language: _profile.language,
      onDismissed: () {
        unawaited(StradioPreferencesService.setHasSeenAudioRecommendation(true));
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
      initialAdaptiveTempoScaling: _adaptiveTempoScaling,
      activePack: activePack,
      language: _profile.language,
      onAdaptiveTempoScalingChanged: (enabled) {
        _adaptiveTempoScaling = enabled;
        _audioEngine.setAdaptiveTempoScaling(enabled);
      },
      onApply: (paceSec, distanceKm) {
        if (!mounted) return;
        setState(() {
          _targetPaceSec = paceSec;
          _targetDistanceKm = distanceKm;
        });
      },
    );
  }

  Future<void> _startRun() async {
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
      MaterialPageRoute<void>(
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

    if (mounted) {
      setState(() {
        _swipeProgress = 0.0;
        _launching = false;
      });
    } else {
      _launching = false;
    }
  }

  String _shortModeSubtitle(StradioSoundPack pack) => switch (pack.backgroundMode) {
    BackgroundLayerMode.joggingZoneOnly => 'Kick on step • 130+ SPM',
    BackgroundLayerMode.dualStemBarAligned => 'Dual-stem • 140 BPM',
    BackgroundLayerMode.continuousTempoScaled => 'Tempo-scaled • 132 BPM',
    BackgroundLayerMode.silent => 'Step SFX • All paces',
  };

  @override
  Widget build(BuildContext context) {
    final s = StradioStrings.of(_profile.language);
    final isId = _profile.language == AppLanguage.id;
    final activePack = StradioSoundPack.byId(_selectedPackId);
    final targetSpm = StradioSoundPack.estimateCadenceFromPace(
      _targetPaceSec,
    ).round();
    final syncIntegrity = activePack.computeSyncIntegrity(
      targetPaceSecondsPerKm: _targetPaceSec,
    );
    final media = MediaQuery.of(context);
    final topInset = media.padding.top;
    final bottomInset = media.padding.bottom;

    return Scaffold(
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
                  errorBuilder: (_, _, _) => const ColoredBox(
                    color: StradioColors.warmIvory,
                  ),
                ),
              ),

              // Subtle top & bottom Warm Ivory atmospheric wash for legibility
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: const [0.0, 0.22, 0.72, 1.0],
                        colors: [
                          StradioColors.warmIvory.withValues(alpha: 0.28),
                          Colors.transparent,
                          StradioColors.warmIvory.withValues(alpha: 0.16),
                          StradioColors.warmIvory.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // 2. Floating Top Header (unchanged Stradio pill + Settings & Run Target buttons)
              Positioned(
                top: topInset + 10,
                left: 20,
                right: 20,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(StradioRadii.full),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
                          decoration: BoxDecoration(
                            color: StradioColors.surfaceCard.withValues(
                              alpha: 0.82,
                            ),
                            borderRadius: BorderRadius.circular(
                              StradioRadii.full,
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.90),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'assets/images/stradio-logo.png',
                                width: 20,
                                height: 20,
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
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _FrostedCircleIconButton(
                          buttonKey: const Key('pre_run_settings_button'),
                          icon: Icons.graphic_eq_rounded,
                          tooltip: s.settingsTitle,
                          onTap: _openSettings,
                        ),
                        const SizedBox(width: 8),
                        _FrostedCircleIconButton(
                          buttonKey: const Key('pre_run_sensor_button'),
                          icon: Icons.tune_rounded,
                          tooltip: s.targetCalibrationTitle,
                          onTap: _openTargetCalibration,
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 3. Lower Anchored Smoked IMU Pill + Translucent Bento Liquid Glass Deck
              Positioned(
                left: 16,
                right: 16,
                bottom: 16 + bottomInset,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Dark Smoked Glass "100 HZ IMU • STRIDE AUDIO" Pill
                    ClipRRect(
                      borderRadius: BorderRadius.circular(StradioRadii.full),
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: StradioColors.midnight.withValues(
                              alpha: 0.74,
                            ),
                            borderRadius: BorderRadius.circular(
                              StradioRadii.full,
                            ),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.24),
                            ),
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
                              Text(
                                '100 HZ IMU • STRIDE AUDIO',
                                style: StradioTypography.microCap(
                                  color: StradioColors.textOnDark,
                                ).copyWith(fontSize: 9.5, letterSpacing: 0.8),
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
  }

  Widget _buildBentoGlassDeck({
    required StradioSoundPack activePack,
    required int targetSpm,
    required double syncIntegrity,
    required bool isId,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(30),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: 0.56),
                StradioColors.warmIvory.withValues(alpha: 0.44),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.82),
              width: 1.25,
            ),
          ),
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
                          color: StradioColors.surfaceCard.withValues(
                            alpha: 0.92,
                          ),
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
                                              style:
                                                  StradioTypography.pillBadge(),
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
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.62),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ),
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
                                Container(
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
                                    '6 Packs',
                                    style: StradioTypography.microCap(
                                      color: StradioColors.textAccentDeep,
                                    ).copyWith(fontSize: 8.5),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              activePack.title.toUpperCase(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: StradioTypography.headingSmall(
                                fontSize: 13.5,
                              ).copyWith(height: 1.15),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _shortModeSubtitle(activePack),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: StradioTypography.metricLabel().copyWith(
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 8),

                            // 9-Bar Colorful Equalizer Preview
                            ValueListenableBuilder<double>(
                              valueListenable:
                                  _audioEngine.previewProgressNotifier,
                              builder: (_, progress, _) => _BentoEqPreview(
                                active: _audioEngine.isPreviewing,
                                progress: progress,
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Audition + Expand Dropdown Combined Obsidian Capsule
                            ValueListenableBuilder<bool>(
                              valueListenable:
                                  _audioEngine.isPreviewingNotifier,
                              builder: (_, previewing, _) => Container(
                                height: 32,
                                decoration: BoxDecoration(
                                  color: previewing
                                      ? StradioColors.sonicCoral
                                      : StradioColors.midnight,
                                  borderRadius: BorderRadius.circular(
                                    StradioRadii.full,
                                  ),
                                ),
                                child: Row(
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
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                previewing
                                                    ? Icons.stop_rounded
                                                    : Icons.equalizer_rounded,
                                                size: 13,
                                                color: previewing
                                                    ? StradioColors.textOnDark
                                                    : StradioColors.sonicCoral,
                                              ),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  previewing
                                                      ? 'Stop'
                                                      : (isId
                                                            ? 'Dengar'
                                                            : 'Audition'),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style:
                                                      StradioTypography.microCap(
                                                        color: StradioColors
                                                            .textOnDark,
                                                      ).copyWith(fontSize: 9.5),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 1,
                                      height: 16,
                                      color: Colors.white.withValues(
                                        alpha: 0.18,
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
                                          horizontal: 8,
                                          vertical: 6,
                                        ),
                                        child: Icon(
                                          _isPackDeckExpanded
                                              ? Icons.keyboard_arrow_up_rounded
                                              : Icons
                                                    .keyboard_arrow_down_rounded,
                                          size: 16,
                                          color: StradioColors.textOnDark,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // 10s Audio Preview Progress Line Bar
                            ValueListenableBuilder<bool>(
                              valueListenable:
                                  _audioEngine.isPreviewingNotifier,
                              builder: (_, previewing, _) {
                                if (!previewing) return const SizedBox.shrink();
                                return ValueListenableBuilder<double>(
                                  valueListenable:
                                      _audioEngine.previewProgressNotifier,
                                  builder: (_, progress, _) => Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: ClipRRect(
                                      key: const Key(
                                        'pre_run_preview_progress_bar',
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        StradioRadii.full,
                                      ),
                                      child: LinearProgressIndicator(
                                        value: progress.clamp(0.0, 1.0),
                                        minHeight: 3,
                                        backgroundColor:
                                            StradioColors.borderSubtle,
                                        valueColor:
                                            const AlwaysStoppedAnimation<Color>(
                                              StradioColors.sonicCoral,
                                            ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Right Bento Card: Cadence (tappable -> Run & Rhythm Target)
                    Expanded(
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(22),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(22),
                          onTap: _openTargetCalibration,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.88),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        isId ? 'Kadens' : 'Cadence',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: StradioTypography.metricLabel(
                                          color: StradioColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: StradioColors.glowVioletSoft,
                                        borderRadius: BorderRadius.circular(
                                          StradioRadii.full,
                                        ),
                                      ),
                                      child: Text(
                                        '${syncIntegrity.round()}% Lock',
                                        style: StradioTypography.microCap(
                                          color: StradioColors.twilightPlum,
                                        ).copyWith(fontSize: 8.5),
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
                                      Text(
                                        '$targetSpm',
                                        style: StradioTypography.metricHero(
                                          fontSize: 34,
                                        ),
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
                                      child: Text(
                                        'Pace sync',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: StradioTypography.metricLabel()
                                            .copyWith(fontSize: 10),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        '${StradioSoundPack.formatPace(_targetPaceSec)} /km',
                                        style: StradioTypography.pillBadge(
                                          color: StradioColors.textPrimary,
                                        ).copyWith(fontSize: 11.5),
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
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // Sensor Active Status Line
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: StradioColors.sonicCoral,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isId
                          ? 'Sensor gerak 100 Hz aktif dan tersinkron.'
                          : '100 Hz motion sensor active and synced.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StradioTypography.metricLabel(
                        color: StradioColors.textSecondary,
                      ).copyWith(fontSize: 10.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Existing Smoked Obsidian Glassmorphism "Swipe to start" Pill (unchanged, no orange dot)
              _SwipeToStartPill(
                progress: _swipeProgress,
                label: isId ? 'Geser untuk mulai' : 'Swipe to start',
                onDragDelta: (deltaFraction) {
                  setState(() {
                    _swipeProgress = (_swipeProgress + deltaFraction).clamp(
                      0.0,
                      1.0,
                    );
                  });
                },
                onDragEnd: () {
                  if (_swipeProgress >= 0.58) {
                    setState(() => _swipeProgress = 1.0);
                    unawaited(_startRun());
                  } else {
                    setState(() => _swipeProgress = 0.0);
                  }
                },
                onDragCancel: () => setState(() => _swipeProgress = 0.0),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BentoEqPreview extends StatelessWidget {
  const _BentoEqPreview({required this.active, required this.progress});

  final bool active;
  final double progress;

  @override
  Widget build(BuildContext context) {
    const heights = [10.0, 15.0, 13.0, 20.0, 16.0, 14.0, 18.0, 14.0, 11.0];
    const colors = [
      StradioColors.borderSubtle,
      StradioColors.twilightPlum,
      StradioColors.rhythmViolet,
      StradioColors.sonicCoral,
      StradioColors.sonicCoral,
      StradioColors.rhythmViolet,
      StradioColors.twilightPlum,
      StradioColors.sonicCoral,
      StradioColors.borderSubtle,
    ];
    return SizedBox(
      height: 22,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < heights.length; i++)
            Container(
              width: 5,
              height: active
                  ? (heights[i] *
                            (0.65 +
                                0.35 *
                                    math.sin(progress * math.pi * 16 + i * 0.9)))
                        .clamp(6.0, 22.0)
                  : heights[i],
              decoration: BoxDecoration(
                color: colors[i].withValues(
                  alpha: i == 0 || i == 8 ? 0.85 : 0.90,
                ),
                borderRadius: BorderRadius.circular(StradioRadii.full),
              ),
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
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [
          StradioColors.twilightPlum,
          StradioColors.sonicCoral,
          StradioColors.rhythmViolet,
        ],
      ).createShader(Offset.zero & size)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(path, paint);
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
      child: ClipOval(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: StradioColors.surfaceCard.withValues(alpha: 0.84),
            shape: CircleBorder(
              side: BorderSide(color: Colors.white.withValues(alpha: 0.92)),
            ),
            child: InkWell(
              key: buttonKey,
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: SizedBox(
                width: 42,
                height: 42,
                child: Icon(icon, size: 19, color: StradioColors.textPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 56dp Smoked Obsidian Glassmorphism swipe-only ignition capsule (unchanged, no orange dot).
class _SwipeToStartPill extends StatelessWidget {
  const _SwipeToStartPill({
    required this.progress,
    required this.label,
    required this.onDragDelta,
    required this.onDragEnd,
    required this.onDragCancel,
  });

  final double progress;
  final String label;
  final ValueChanged<double> onDragDelta;
  final VoidCallback onDragEnd;
  final VoidCallback onDragCancel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const height = 56.0;
        const knobSize = 44.0;
        const inset = 6.0;
        final travel = math.max(1.0, constraints.maxWidth - knobSize - inset * 2);

        return GestureDetector(
          key: const Key('swipe_to_start_pill'),
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) =>
              onDragDelta(details.delta.dx / travel),
          onHorizontalDragEnd: (_) => onDragEnd(),
          onHorizontalDragCancel: onDragCancel,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(StradioRadii.full),
              boxShadow: [
                BoxShadow(
                  color: StradioColors.midnight.withValues(alpha: 0.24),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(StradioRadii.full),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(StradioRadii.full),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF2B2B3A).withValues(alpha: 0.84),
                        const Color(0xFF191923).withValues(alpha: 0.92),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.26),
                      width: 1.25,
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Subtle top glass specular catchlight highlight
                      Positioned(
                        top: 1,
                        left: 24,
                        right: 24,
                        child: IgnorePointer(
                          child: Container(
                            height: 1.5,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withValues(alpha: 0.0),
                                  Colors.white.withValues(alpha: 0.34),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Subtle coral sweep as runner drags slider
                      Positioned.fill(
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: progress.clamp(0.0, 1.0),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: StradioColors.sonicCoral.withValues(
                                alpha: 0.28,
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Centered Label
                      Text(
                        label,
                        style: StradioTypography.buttonLabel(
                          color: StradioColors.textOnDark.withValues(
                            alpha: (1.0 - progress * 0.5).clamp(0.4, 1.0),
                          ),
                        ),
                      ),

                      // Left Draggable Alabaster Slider Knob
                      Positioned(
                        left: inset + travel * progress,
                        child: Container(
                          width: knobSize,
                          height: knobSize,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: StradioColors.surfaceCard,
                          ),
                          child: const Icon(
                            Icons.chevron_right_rounded,
                            size: 22,
                            color: StradioColors.midnight,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
