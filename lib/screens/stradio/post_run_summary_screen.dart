import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../evaluation/run_metrics_calculator.dart';
import '../../l10n/stradio_strings.dart';
import '../../models/experiment_models.dart';
import '../../models/sound_pack.dart';
import '../../services/posthog_service.dart';
import '../../services/recording_repository.dart';
import '../../theme/stradio_theme.dart';
import '../../widgets/share/cadence_summary_scene.dart';
import '../../widgets/share/share_card_canvas.dart';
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
  });

  final SavedRecording recording;
  final RunSummaryMetrics metrics;
  final SensorHealthReport sensorHealth;
  final RecordingStore store;
  final PostHogTelemetryService postHogService;
  final SoundPackId soundPackId;
  final AppLanguage language;
  final bool alreadySaved;

  @override
  State<PostRunSummaryScreen> createState() => _PostRunSummaryScreenState();
}

class _PostRunSummaryScreenState extends State<PostRunSummaryScreen>
    with SingleTickerProviderStateMixin {
  bool _saving = false;
  late bool _saved;

  late final ShareCardData _data = ShareCardData(
    metrics: widget.metrics,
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
      metrics: widget.metrics,
      soundPack: StradioSoundPack.byId(widget.soundPackId),
      completedAt: widget.recording.createdAt,
      language: widget.language,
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
            metrics: widget.metrics,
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
  });

  final Key buttonKey;
  final Rect rect;
  final String label;
  final VoidCallback? onTap;

  /// The painted button is dark, so a touch lights it up.
  final bool dark;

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
            borderRadius: BorderRadius.circular(StradioRadii.full),
            highlightColor: dark ? const Color(0x33FFFFFF) : null,
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}
