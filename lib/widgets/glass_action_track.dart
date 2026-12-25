import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../theme/stradio_theme.dart';

/// 56dp obsidian track with a clear glass thumb and a frosted trail that
/// stretches behind it. Shared by `Swipe to start` and `Hold to finish`.
///
/// Only the trail, thumb and label repaint while [progress] changes; the
/// track underneath stays still, which keeps the motion smooth.
class GlassActionTrack extends StatelessWidget {
  const GlassActionTrack({
    super.key,
    required this.progress,
    required this.labelBuilder,
    required this.icon,
    this.brightThumb = false,
    this.trailingHint,
    this.labelStyle = _labelStyle,
  });

  static const double height = 56;
  static const double thumbSize = 44;
  static const double inset = 6;

  static const TextStyle _labelStyle = TextStyle(
    fontFamily: 'Sora',
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.14,
  );

  static final BoxDecoration _trackDecoration = BoxDecoration(
    borderRadius: BorderRadius.circular(height / 2),
    gradient: const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: [0, 0.55, 1],
      colors: [Color(0xFF302E45), Color(0xFF191923), Color(0xFF211D35)],
    ),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF17122B).withValues(alpha: 0.42),
        blurRadius: 24,
        spreadRadius: -6,
        offset: const Offset(0, 12),
      ),
    ],
  );

  /// Distance the thumb covers between progress 0 and 1.
  static double travelFor(double width) =>
      math.max(1.0, width - thumbSize - inset * 2);

  final Animation<double> progress;
  final String Function(double progress) labelBuilder;
  final IconData icon;

  /// White thumb with a coral icon (`Hold to finish`) instead of clear glass.
  final bool brightThumb;
  final String? trailingHint;

  /// The colour is set by the track.
  final TextStyle labelStyle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: _trackDecoration,
        child: CustomPaint(
          painter: const SmokedGlassLight(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final travel = travelFor(constraints.maxWidth);
              final thumb = _GlassThumb(icon: icon, bright: brightThumb);
              return RepaintBoundary(
                child: AnimatedBuilder(
                  animation: progress,
                  child: thumb,
                  builder: (context, child) {
                    final p = progress.value.clamp(0.0, 1.0);
                    final thumbLeft = inset + travel * p;
                    // Gone before the thumb reaches the middle of the text.
                    final textAlpha = (1.0 - p * 2.4).clamp(0.0, 1.0);
                    return CustomPaint(
                      painter: _GlassTrailPainter(thumbLeft: thumbLeft),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: thumbSize + inset * 2,
                            ),
                            child: Text(
                              labelBuilder(p),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: labelStyle.copyWith(
                                color: StradioColors.textOnDark.withValues(
                                  alpha: textAlpha,
                                ),
                              ),
                            ),
                          ),
                          if (trailingHint != null)
                            Positioned(
                              right: 18,
                              child: Text(
                                trailingHint!,
                                style: StradioTypography.metricLabel(
                                  color: StradioColors.textOnDark.withValues(
                                    alpha: 0.7 * textAlpha,
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            left: thumbLeft,
                            top: inset,
                            child: child!,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Swipe-only confirmation. A tap does nothing; letting go early springs the
/// thumb back; passing [_confirmThreshold] or flicking right confirms.
class SwipeToConfirm extends StatefulWidget {
  const SwipeToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
  });

  final String label;

  /// The track stays filled until this completes, then resets.
  final Future<void> Function() onConfirmed;

  @override
  State<SwipeToConfirm> createState() => _SwipeToConfirmState();
}

class _SwipeToConfirmState extends State<SwipeToConfirm>
    with SingleTickerProviderStateMixin {
  static const double _confirmThreshold = 0.58;
  static const double _flickVelocity = 900;
  static const double _flickMinProgress = 0.25;
  static final SpringDescription _returnSpring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 260);

  late final AnimationController _progress = AnimationController(vsync: this);
  bool _confirming = false;

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  void _onDragUpdate(DragUpdateDetails details, double travel) {
    if (_confirming) return;
    final wasPast = _progress.value >= _confirmThreshold;
    _progress.value += details.delta.dx / travel;
    if (!wasPast && _progress.value >= _confirmThreshold) {
      HapticFeedback.selectionClick();
    }
  }

  void _onDragEnd(double velocity, double travel) {
    if (_confirming) return;
    final flicked =
        velocity > _flickVelocity && _progress.value >= _flickMinProgress;
    if (_progress.value >= _confirmThreshold || flicked) {
      unawaited(_confirm());
    } else {
      _springBack(velocity / travel);
    }
  }

  void _springBack(double velocity) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = 0;
      return;
    }
    _progress.animateWith(
      SpringSimulation(_returnSpring, _progress.value, 0, velocity),
    );
  }

  Future<void> _confirm() async {
    _confirming = true;
    try {
      if (MediaQuery.disableAnimationsOf(context)) {
        _progress.value = 1;
      } else {
        await _progress
            .animateTo(
              1,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
            )
            .orCancel;
      }
      await widget.onConfirmed();
    } on TickerCanceled {
      return; // Disposed mid-animation.
    } finally {
      _confirming = false;
    }
    if (mounted) _springBack(0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final travel = GlassActionTrack.travelFor(constraints.maxWidth);
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (details) => _onDragUpdate(details, travel),
          onHorizontalDragEnd: (details) =>
              _onDragEnd(details.primaryVelocity ?? 0, travel),
          onHorizontalDragCancel: () => _onDragEnd(0, travel),
          child: GlassActionTrack(
            progress: _progress,
            labelBuilder: (_) => widget.label,
            icon: Icons.arrow_forward_rounded,
          ),
        );
      },
    );
  }
}

/// Light on dark smoked glass with fully round ends: a sharp rim, a soft sheen
/// from above and a faint violet reflection along the bottom.
class SmokedGlassLight extends CustomPainter {
  const SmokedGlassLight();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.height / 2),
    );
    canvas
      ..drawRRect(
        shape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: [0, 0.46, 0.62, 1],
            colors: [
              Color(0x21FFFFFF),
              Color(0x05FFFFFF),
              Color(0x00A995DB),
              Color(0x24A995DB),
            ],
          ).createShader(rect),
      )
      ..drawRRect(
        shape.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0, 0.35, 0.7, 1],
            colors: [
              Color(0xB3FFFFFF),
              Color(0x4DFFFFFF),
              Color(0x1FFFFFFF),
              Color(0x80C9BCEB),
            ],
          ).createShader(rect),
      );
  }

  @override
  bool shouldRepaint(SmokedGlassLight old) => false;
}

class _GlassThumb extends StatelessWidget {
  const _GlassThumb({required this.icon, required this.bright});

  final IconData icon;
  final bool bright;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: GlassActionTrack.thumbSize,
      child: CustomPaint(
        painter: _ThumbPainter(bright: bright),
        child: Icon(
          icon,
          size: 20,
          color: bright ? StradioColors.textAccentDeep : Colors.white,
        ),
      ),
    );
  }
}

/// A polished glass bead: lit from the top left, glowing where the light
/// leaves it at the bottom right.
class _ThumbPainter extends CustomPainter {
  const _ThumbPainter({required this.bright});

  final bool bright;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final center = rect.center;
    final radius = size.shortestSide / 2;
    canvas
      ..drawCircle(
        center,
        radius,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [0, 0.55, 1],
            colors: bright
                ? const [
                    Color(0xFFFFFFFF),
                    Color(0xFFF7F2EC),
                    Color(0xFFE6DDE6),
                  ]
                : const [
                    Color(0x99FFFFFF),
                    Color(0x3DC9C2DC),
                    Color(0x5CA995DB),
                  ],
          ).createShader(rect),
      )
      ..drawCircle(
        center,
        radius - 0.6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0, 0.4, 0.65, 1],
            colors: [
              Color(0xFFFFFFFF),
              Color(0x80FFFFFF),
              Color(0x40FFFFFF),
              Color(0xCCFFFFFF),
            ],
          ).createShader(rect),
      );
  }

  @override
  bool shouldRepaint(_ThumbPainter old) => old.bright != bright;
}

class _GlassTrailPainter extends CustomPainter {
  const _GlassTrailPainter({required this.thumbLeft});

  final double thumbLeft;

  @override
  void paint(Canvas canvas, Size size) {
    const margin = GlassActionTrack.inset - 1;
    final rect = Rect.fromLTRB(
      margin,
      margin,
      thumbLeft + GlassActionTrack.thumbSize + 1,
      size.height - margin,
    );
    final capsule = RRect.fromRectAndRadius(
      rect,
      Radius.circular(rect.height / 2),
    );
    canvas.drawRRect(
      capsule,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x14FFFFFF), Color(0x6BFFFFFF)],
        ).createShader(rect),
    );
    canvas.drawRRect(
      capsule.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x73FFFFFF), Color(0x1FFFFFFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_GlassTrailPainter old) => old.thumbLeft != thumbLeft;
}
