import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../evaluation/run_metrics_calculator.dart';
import '../../l10n/stradio_strings.dart';
import '../../models/sound_pack.dart';
import '../../screens/stradio/share_studio_screen.dart';
import '../../theme/stradio_theme.dart';
import '../motion/busy_label.dart';
import '../motion/edge_light.dart';
import '../motion/motion.dart';
import 'rhythm_card_scenes.dart';
import 'share_card_view.dart';
import 'share_export.dart';
import 'share_template_models.dart';

/// Streamlined Share Run Rhythm Bottom Sheet (`Card 12` / `UX-REVISION-HANDOFF.md`).
///
/// Renders:
/// - Header (`Share Run Rhythm` + `CARD` badge + Close button)
/// - 3 template chips (`Pace Wave`, `Split Dial`, `Full Stride`)
/// - Centered horizontal carousel with dot indicators
/// - 2 full-width action pills: `Share Rhythm Card` (PNG + caption) & `Instagram story export 9:16`
class ShareRunRhythmSheet extends StatefulWidget {
  const ShareRunRhythmSheet({
    super.key,
    required this.metrics,
    required this.soundPack,
    this.completedAt,
    this.language = AppLanguage.en,
    this.onShareFile,
  });

  final RunSummaryMetrics metrics;
  final StradioSoundPack soundPack;
  final DateTime? completedAt;
  final AppLanguage language;
  final Future<void> Function(String filePath, String caption)? onShareFile;

  static Future<void> show(
    BuildContext context, {
    required RunSummaryMetrics metrics,
    required StradioSoundPack soundPack,
    DateTime? completedAt,
    AppLanguage language = AppLanguage.en,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      // Light veil in place of the preview's live blur, which is slow on phones.
      barrierColor: StradioColors.warmIvory.withValues(alpha: 0.74),
      constraints: const BoxConstraints(maxWidth: double.infinity),
      builder: (_) => ShareRunRhythmSheet(
        metrics: metrics,
        soundPack: soundPack,
        completedAt: completedAt,
        language: language,
      ),
    );
  }

  @override
  State<ShareRunRhythmSheet> createState() => _ShareRunRhythmSheetState();
}

class _ShareRunRhythmSheetState extends State<ShareRunRhythmSheet> {
  static const _templates = StickerTemplateId.values;

  static const double _sidePadding = 20;
  static const double _cardGap = 12;

  PageController? _pageController;
  double _pageFraction = 0;

  late final ShareCardData _data = ShareCardData(
    metrics: widget.metrics,
    soundPack: widget.soundPack,
    completedAt: widget.completedAt ?? DateTime.now(),
    language: widget.language,
  );

  int _activeIndex = 0;
  bool _busy = false;
  String? _statusMessage;
  bool _statusIsError = false;

  StickerTemplateId get _activeTemplate => _templates[_activeIndex];

  /// Cards sit left aligned with the next one peeking in, as in the preview.
  PageController _controllerFor(double pageWidth, double viewportWidth) {
    final fraction = math.min(1.0, pageWidth / viewportWidth);
    final current = _pageController;
    if (current != null && (fraction - _pageFraction).abs() < 0.001) {
      return current;
    }
    if (current != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => current.dispose());
    }
    _pageFraction = fraction;
    return _pageController = PageController(
      viewportFraction: fraction,
      initialPage: _activeIndex,
    );
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _selectTemplate(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _activeIndex = index;
      _statusMessage = null;
      _statusIsError = false;
    });
    final controller = _pageController;
    if (controller != null && controller.hasClients) {
      controller.animateToPage(
        index,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String _buildCaption() {
    final s = StradioStrings.of(widget.language);
    return s.buildShareCaption(
      steps: widget.metrics.totalSteps,
      distanceKm: ShareMetricFormat.distanceKm(widget.metrics),
      duration: widget.metrics.formattedDuration,
      avgSpm: ShareMetricFormat.avgSpm(widget.metrics),
      soundPackTitle: widget.soundPack.title,
    );
  }

  Future<File> _renderActiveStickerPng() async {
    final png = await renderSharePng(rhythmCardFile(_activeTemplate), _data);
    final tempDir = await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final file = File('${tempDir.path}/stradio_card_$ts.png');
    await file.writeAsBytes(png, flush: true);
    return file;
  }

  Future<void> _handleShareRhythmCard() async {
    if (_busy) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = true;
      _statusMessage = null;
      _statusIsError = false;
    });
    try {
      final file = await _renderActiveStickerPng();
      final caption = _buildCaption();
      if (widget.onShareFile != null) {
        await widget.onShareFile!(file.path, caption);
      } else {
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile(file.path, mimeType: 'image/png')],
            text: caption,
          ),
        );
      }
      if (!mounted) return;
      final s = StradioStrings.of(widget.language);
      setState(() {
        _statusMessage = s.stickerReadyMessage;
        _statusIsError = false;
      });
    } on Object catch (error) {
      debugPrint('Share failed: $error');
      if (!mounted) return;
      setState(() {
        _statusMessage = StradioStrings.of(widget.language).shareFailedMessage;
        _statusIsError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _openStoryStudio916() {
    HapticFeedback.selectionClick();
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push<void>(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, _, _) => ShareStudioScreen(
          metrics: widget.metrics,
          soundPack: widget.soundPack,
          completedAt: widget.completedAt,
          initialMode: ShareExportMode.photoGlass,
          language: widget.language,
        ),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = StradioStrings.of(widget.language);
    final screenH = MediaQuery.sizeOf(context).height;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    final carouselHeight = (screenH * 0.42).clamp(240.0, rhythmCardHeight);

    return Container(
      key: const Key('share_run_rhythm_sheet'),
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            StradioColors.surfaceCard.withValues(alpha: 0.98),
            StradioColors.warmIvory.withValues(alpha: 0.96),
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(48)),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.95),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: StradioColors.midnight.withValues(alpha: 0.16),
            blurRadius: 26,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            _sidePadding,
            12,
            _sidePadding,
            24 + bottomPadding,
          ),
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
              const SizedBox(height: 5),

              // Header: "Share Run Rhythm" + "CARD" pill + Close button
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          s.shareRunRhythmTitle,
                          style: StradioTypography.headingSmall(fontSize: 18),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: StradioColors.surfaceRecessed.withValues(
                              alpha: 0.85,
                            ),
                            borderRadius: BorderRadius.circular(
                              StradioRadii.full,
                            ),
                          ),
                          child: Text(
                            'CARD',
                            style: StradioTypography.microCap(
                              color: StradioColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('share_rhythm_close_button'),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: s.closeLabel,
                    style: IconButton.styleFrom(
                      backgroundColor: StradioColors.surfaceRecessed.withValues(
                        alpha: 0.85,
                      ),
                      minimumSize: const Size(32, 32),
                      fixedSize: const Size(32, 32),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: StradioColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),

              // 3 Template Pills: Pace Wave · Split Dial · Full Stride
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var i = 0; i < _templates.length; i++) ...[
                      _TemplatePillChip(
                        label: _templates[i].label,
                        selected: i == _activeIndex,
                        onTap: () => _selectTemplate(i),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 9),

              // Carousel of the three report cards
              SizedBox(
                height: carouselHeight,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth =
                        rhythmCardWidth * carouselHeight / rhythmCardHeight;
                    return PageView.builder(
                      controller: _controllerFor(
                        cardWidth + _cardGap,
                        constraints.maxWidth,
                      ),
                      padEnds: false,
                      // Keeps card shadows whole at the top and bottom.
                      clipBehavior: Clip.none,
                      itemCount: _templates.length,
                      onPageChanged: (index) =>
                          setState(() => _activeIndex = index),
                      itemBuilder: (_, index) {
                        final template = _templates[index];
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: cardWidth,
                            height: carouselHeight,
                            child: FittedBox(
                              child: RepaintBoundary(
                                child: ShareCardView(
                                  scene: rhythmCardScene(template),
                                  data: _data,
                                  frosted: false,
                                  pictureScale:
                                      carouselHeight / rhythmCardHeight,
                                  semanticLabel: _buildCaption(),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // 3 Carousel Indicator Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _templates.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: i == _activeIndex ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == _activeIndex
                            ? StradioColors.midnight
                            : StradioColors.borderSubtle,
                        borderRadius: BorderRadius.circular(StradioRadii.full),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 28),

              UnfoldingSpace(
                child: _statusMessage == null
                    ? null
                    : Container(
                        key: ValueKey(_statusMessage),
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _statusIsError
                              ? StradioColors.glowCoralSoft
                              : StradioColors.surfaceCard,
                          borderRadius: BorderRadius.circular(StradioRadii.lg),
                          border: Border.all(
                            color: _statusIsError
                                ? StradioColors.sonicCoral
                                : StradioColors.borderSubtle,
                          ),
                        ),
                        child: Text(
                          _statusMessage!,
                          textAlign: TextAlign.center,
                          style: StradioTypography.metricLabel(
                            color: _statusIsError
                                ? StradioColors.textAccentDeep
                                : StradioColors.textPrimary,
                          ),
                        ),
                      ),
              ),

              // Primary Midnight Capsule Button ("Share Rhythm Card")
              PressScale(
                enabled: !_busy,
                child: EdgeLight(
                  running: _busy,
                  child: SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: FilledButton(
                      key: const Key('share_rhythm_primary_button'),
                      // Keeps its colour while busy; the handler ignores taps.
                      onPressed: _handleShareRhythmCard,
                      child: BusyLabel(
                        phase: _busy ? BusyPhase.busy : BusyPhase.idle,
                        icon: Icons.ios_share_rounded,
                        label: s.shareRhythmCardAction,
                        busyLabel: s.preparingLabel,
                        style: StradioTypography.pillBadge(
                          color: StradioColors.textOnDark,
                        ).copyWith(fontSize: 14, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Secondary Alabaster Capsule Button ("Instagram story export 9:16")
              SizedBox(
                height: 40,
                child: OutlinedButton.icon(
                  key: const Key('share_rhythm_open_studio_button'),
                  onPressed: _openStoryStudio916,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: StradioColors.surfaceCard.withValues(
                      alpha: 0.82,
                    ),
                    foregroundColor: StradioColors.textPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    side: const BorderSide(color: StradioColors.borderSubtle),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(StradioRadii.full),
                    ),
                  ),
                  icon: const Icon(
                    Icons.dataset_outlined,
                    size: 18,
                    color: StradioColors.textSecondary,
                  ),
                  label: Text(
                    widget.language == AppLanguage.id
                        ? 'Ekspor story Instagram 9:16'
                        : 'Instagram story export 9:16',
                    style: StradioTypography.pillBadge(
                      color: StradioColors.textSecondary,
                    ).copyWith(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TemplatePillChip extends StatelessWidget {
  const _TemplatePillChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = selected
        ? StradioColors.textOnDark
        : StradioColors.textSecondary;
    // The pill is small, as in the preview; the area around it is tappable too.
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
          child: Container(
            height: 26.5,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: selected
                  ? StradioColors.midnight
                  : StradioColors.surfaceCard,
              borderRadius: BorderRadius.circular(StradioRadii.full),
              border: Border.all(
                color: selected
                    ? StradioColors.midnight
                    : StradioColors.borderSubtle,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: StradioColors.sonicCoral,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: StradioTypography.metricLabel(color: ink)
                      .copyWith(fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
