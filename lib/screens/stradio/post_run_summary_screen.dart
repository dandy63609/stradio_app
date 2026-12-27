import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../evaluation/run_metrics_calculator.dart';
import '../../l10n/stradio_strings.dart';
import '../../models/experiment_models.dart';
import '../../models/sound_pack.dart';
import '../../services/posthog_service.dart';
import '../../services/preferences_service.dart';
import '../../services/recording_repository.dart';
import '../../theme/stradio_theme.dart';
import '../../widgets/share/cadence_summary_scene.dart';
import '../../widgets/share/share_card_canvas.dart';
import '../../widgets/share/share_card_graphics.dart';
import '../../widgets/share/share_card_view.dart';
import '../../widgets/share/share_run_rhythm_sheet.dart';

/// Surface 3: Cadence Summary, drawn by [cadenceSummaryScene]. The page is
/// designed 390 wide and scales to the phone; it scrolls when the phone is
/// shorter than the design.
class PostRunSummaryScreen extends StatefulWidget {
  const PostRunSummaryScreen({
    super.key,
    required this.recording,
    required this.metrics,
    required this.sensorHealth,
    required this.store,
    required this.postHogService,
    this.soundPackId = SoundPackId.breakbeatFvnky,
    this.language = AppLanguage.en,
    this.alreadySaved = false,
    this.detections = const [],
    this.userHeightCm,
  });

  final SavedRecording recording;
  final RunSummaryMetrics metrics;
  final SensorHealthReport sensorHealth;
  final RecordingStore store;
  final PostHogTelemetryService postHogService;
  final SoundPackId soundPackId;
  final AppLanguage language;
  final bool alreadySaved;

  /// The steps behind [metrics]. Without them the distance cannot be corrected.
  final List<DetectionEvent> detections;
  final double? userHeightCm;

  @override
  State<PostRunSummaryScreen> createState() => _PostRunSummaryScreenState();
}

class _PostRunSummaryScreenState extends State<PostRunSummaryScreen>
    with SingleTickerProviderStateMixin {
  bool _saving = false;
  late bool _saved;

  late RunSummaryMetrics _metrics = widget.metrics;
  late ShareCardData _data = _describe();

  ShareCardData _describe() => ShareCardData(
    metrics: _metrics,
    soundPack: StradioSoundPack.byId(widget.soundPackId),
    completedAt: widget.recording.createdAt,
    language: widget.language,
  );

  /// Draws the numbers once, as soon as the page is there.
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: summaryRevealTime,
  )..addStatusListener(_onReveal);
  Animation<double>? _pageOpening;

  @override
  void initState() {
    super.initState();
    _saved = widget.alreadySaved;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reveal.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context) ||
        widget.metrics.totalSteps == 0) {
      _reveal.value = 1;
      return;
    }
    if (_pageOpening != null || _reveal.isAnimating) return;
    _pageOpening = ModalRoute.of(context)?.animation;
    _pageOpening?.addListener(_whenPageIsOpen);
    _whenPageIsOpen();
  }

  void _whenPageIsOpen() {
    // Nearly there is enough; page transitions end very slowly.
    if ((_pageOpening?.value ?? 1) < 0.8 || !_reveal.isDismissed) return;
    _pageOpening?.removeListener(_whenPageIsOpen);
    _reveal.forward();
  }

  void _onReveal(AnimationStatus status) {
    if (status == AnimationStatus.completed) setState(() {});
  }

  /// A tap anywhere shows everything at once.
  void _skipReveal() {
    if (_reveal.isAnimating) _reveal.value = 1;
  }

  @override
  void dispose() {
    _pageOpening?.removeListener(_whenPageIsOpen);
    _reveal.dispose();
    super.dispose();
  }

  void _openShareSheet() {
    ShareRunRhythmSheet.show(
      context,
      metrics: _metrics,
      soundPack: StradioSoundPack.byId(widget.soundPackId),
      completedAt: widget.recording.createdAt,
      language: widget.language,
    );
  }

  /// Asks for the distance the treadmill or route showed, corrects this run
  /// and remembers the step length for the next ones.
  Future<void> _correctDistance() async {
    final activity = widget.recording.config.activity;
    final known = StradioPreferencesService.loadStrideCalibration();
    final learned = await showDialog<StrideCalibration>(
      context: context,
      builder: (_) => _DistanceDialog(
        language: widget.language,
        steps: _data.steps,
        learn: (km) => RunMetricsCalculator.calibrate(
          detections: widget.detections,
          totalSteps: _metrics.totalSteps,
          actualKm: km,
          activity: activity,
          heightCm: widget.userHeightCm,
          calibration: known,
        ),
      ),
    );
    if (learned == null) return;
    await StradioPreferencesService.saveStrideCalibration(learned);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    setState(() {
      _metrics = RunMetricsCalculator.computeSummary(
        detections: widget.detections,
        samples: widget.recording.samples,
        activity: activity,
        activeDurationSeconds: _metrics.activeDurationSeconds,
        targetBpm: _metrics.targetBpm,
        heightCm: widget.userHeightCm,
        calibration: learned,
        overrideStepCount: _metrics.totalSteps,
      );
      _data = _describe();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        content: Text(StradioStrings.of(widget.language).correctDistanceDone),
      ),
    );
  }

  Future<void> _saveAndStartNewRun() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      if (!_saved) {
        await widget.store.save(widget.recording.toSummaryOnly());
        await widget.store.clearActiveSessionCache();
        unawaited(
          widget.postHogService.captureWorkoutAndBenchmarks(
            recording: widget.recording,
            metrics: _metrics,
            health: widget.sensorHealth,
            soundPackCode: StradioSoundPack.byId(widget.soundPackId).code,
          ),
        );
        _saved = true;
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save run locally: $error')),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final s = StradioStrings.of(widget.language);
    final revealed = _reveal.isCompleted;
    final scene = revealed ? cadenceSummaryScene : cadenceSummaryStillScene;
    final width = MediaQuery.sizeOf(context).width;

    return Scaffold(
      backgroundColor: StradioColors.warmIvory,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerDown: (_) => _skipReveal(),
                child: FittedBox(
                  child: Stack(
                    children: [
                      ShareCardView(
                        key: const Key('cadence_summary_page'),
                        scene: scene,
                        data: data,
                        frosted: false,
                        pictureScale: math.min(width, 480) / scene.width,
                        semanticLabel:
                            '${s.cadenceTitle} ${data.spm} spm, '
                            '${data.distance} km, ${data.duration}, '
                            '${data.pace} /km, ${data.steps} ${s.stepsLabel}',
                      ),
                      if (!revealed)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: RepaintBoundary(
                              child: CustomPaint(
                                painter: _RevealPainter(_reveal, data),
                              ),
                            ),
                          ),
                        ),
                      if (revealed && widget.detections.length > 1) ...[
                        _TapArea(
                          buttonKey: const Key('correct_distance_button'),
                          rect: summaryDistance,
                          radius: StradioRadii.lg,
                          label: s.correctDistanceAction,
                          onTap: _correctDistance,
                        ),
                        const Positioned(
                          left: 109,
                          top: 211,
                          child: IgnorePointer(
                            child: Icon(
                              Icons.edit_rounded,
                              size: 13,
                              color: cardMuted,
                            ),
                          ),
                        ),
                      ],
                      _TapArea(
                        buttonKey: const Key('export_ig_story_button'),
                        rect: summaryShareButton,
                        label: s.exportIgStoryAction,
                        onTap: _openShareSheet,
                      ),
                      _TapArea(
                        buttonKey: const Key('start_new_run_button'),
                        rect: summaryNewRunButton,
                        dark: true,
                        label: s.startNewRunAction,
                        onTap: _saving ? null : _saveAndStartNewRun,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DistanceDialog extends StatefulWidget {
  const _DistanceDialog({
    required this.language,
    required this.steps,
    required this.learn,
  });

  final AppLanguage language;
  final String steps;

  /// Null when the distance cannot belong to this run.
  final StrideCalibration? Function(double km) learn;

  @override
  State<_DistanceDialog> createState() => _DistanceDialogState();
}

class _DistanceDialogState extends State<_DistanceDialog> {
  final _controller = TextEditingController();
  bool _wrong = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    // Indonesian keyboards type 1,25.
    final km = double.tryParse(_controller.text.trim().replaceAll(',', '.'));
    final learned = km == null ? null : widget.learn(km);
    if (learned == null) {
      setState(() => _wrong = true);
      return;
    }
    Navigator.of(context).pop(learned);
  }

  @override
  Widget build(BuildContext context) {
    final s = StradioStrings.of(widget.language);
    OutlineInputBorder outline([Color? color]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(StradioRadii.md),
      borderSide: color == null
          ? const BorderSide()
          : BorderSide(color: color, width: 1.5),
    );
    return AlertDialog(
      key: const Key('correct_distance_dialog'),
      backgroundColor: StradioColors.surfaceCard,
      scrollable: true,
      title: Text(
        s.correctDistanceTitle,
        style: StradioTypography.headingSmall(),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.correctDistanceBody, style: StradioTypography.body()),
          const SizedBox(height: 16),
          TextField(
            key: const Key('correct_distance_field'),
            controller: _controller,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[0-9.,]')),
              LengthLimitingTextInputFormatter(6),
            ],
            onChanged: (_) {
              if (_wrong) setState(() => _wrong = false);
            },
            // Keeps the keyboard open when the number has to be checked.
            onEditingComplete: _save,
            decoration: InputDecoration(
              labelText: s.correctDistanceField,
              errorText: _wrong ? s.correctDistanceError(widget.steps) : null,
              errorMaxLines: 3,
              errorStyle: const TextStyle(color: StradioColors.textAccentDeep),
              floatingLabelStyle: const TextStyle(
                color: StradioColors.textSecondary,
              ),
              border: outline(),
              errorBorder: outline(StradioColors.textAccentDeep),
              focusedErrorBorder: outline(StradioColors.textAccentDeep),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancelAction),
        ),
        FilledButton(
          key: const Key('correct_distance_save_button'),
          onPressed: _save,
          child: Text(s.saveLabel),
        ),
      ],
    );
  }
}

class _RevealPainter extends CustomPainter {
  _RevealPainter(this.reveal, this.data) : super(repaint: reveal);

  final Animation<double> reveal;
  final ShareCardData data;

  @override
  void paint(Canvas canvas, Size size) =>
      paintSummaryReveal(ShareCardCanvas(canvas), data, reveal.value);

  @override
  bool shouldRepaint(_RevealPainter old) =>
      old.reveal != reveal || old.data != data;
}

/// Invisible button over a painted control, with ripple and screen reader label.
class _TapArea extends StatelessWidget {
  const _TapArea({
    required this.buttonKey,
    required this.rect,
    required this.label,
    required this.onTap,
    this.dark = false,
    this.radius = StradioRadii.full,
  });

  final Key buttonKey;
  final Rect rect;
  final String label;
  final VoidCallback? onTap;

  /// The painted button is dark, so a touch lights it up.
  final bool dark;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Positioned.fromRect(
      rect: rect,
      child: Semantics(
        button: true,
        label: label,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: buttonKey,
            borderRadius: BorderRadius.circular(radius),
            highlightColor: dark ? const Color(0x33FFFFFF) : null,
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}
