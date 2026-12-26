import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../theme/stradio_theme.dart';
import 'motion/edge_light.dart';
import 'motion/motion.dart';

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
    this.sheen,
    this.lit,
    this.speed,
    this.slack,
    this.held = false,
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

  /// Light passing once over the words, while between 0 and 1.
  final Animation<double>? sheen;

  /// Turns the glass thumb white (1). The trail then fills with light as well.
  final Animation<double>? lit;

  /// Speed of [progress] while it moves by itself; stretches the thumb a bit.
  final double Function()? speed;

  /// How far the thumb is pulled past an end, in pixels.
  final double Function()? slack;

  /// A finger is on the track: the thumb grows a little at once.
  final bool held;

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
              final Widget face = lit == null
                  ? _GlassThumb(icon: icon, bright: brightThumb)
                  : Stack(
                      children: [
                        _GlassThumb(icon: icon, bright: false),
                        FadeTransition(
                          opacity: lit!,
                          child: _GlassThumb(
                            icon: icon,
                            bright: true,
                            ink: StradioColors.midnight,
                          ),
                        ),
                      ],
                    );
              final thumb = AnimatedScale(
                scale: held ? 1.06 : 1,
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : StradioMotion.press,
                curve: StradioMotion.out,
                child: face,
              );
              return RepaintBoundary(
                child: AnimatedBuilder(
                  animation: Listenable.merge([progress, ?sheen]),
                  child: thumb,
                  builder: (context, child) {
                    final p = progress.value.clamp(0.0, 1.0);
                    // A few pixels beyond the ends, where the track gives way.
                    final thumbLeft = inset + travel * p + (slack?.call() ?? 0);
                    // Gone before the thumb reaches the middle of the text.
                    final textAlpha = (1.0 - p * 2.4).clamp(0.0, 1.0);
                    final stretch = math.min(
                      (speed?.call() ?? 0).abs() * 0.02,
                      0.12,
                    );
                    Widget words = Text(
                      labelBuilder(p),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: labelStyle.copyWith(
                        color: StradioColors.textOnDark.withValues(
                          alpha: textAlpha,
                        ),
                      ),
                    );
                    final shine = sheen?.value ?? 0;
                    if (shine > 0 && shine < 1) {
                      words = ShaderMask(
                        shaderCallback: (rect) => LinearGradient(
                          begin: Alignment(shine * 4 - 3, 0),
                          end: Alignment(shine * 4 - 1, 0),
                          colors: const [
                            Color(0xB3FFFFFF),
                            Colors.white,
                            Color(0xFFC9BCEB),
                            Color(0xB3FFFFFF),
                          ],
                        ).createShader(rect),
                        child: words,
                      );
                    }
                    return CustomPaint(
                      painter: _GlassTrailPainter(
                        thumbLeft: thumbLeft,
                        light: lit == null ? 0 : math.min(1, p * 1.3),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: thumbSize + inset * 2,
                            ),
                            child: words,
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
                            child: Transform.scale(
                              scaleX: 1 + stretch,
                              scaleY: 1 - stretch / 2,
                              child: child,
                            ),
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

/// Swipe-only confirmation. A tap only lets the thumb hop to show the way;
/// letting go early springs it back; passing [_confirmThreshold] or flicking
/// right confirms.
class SwipeToConfirm extends StatefulWidget {
  const SwipeToConfirm({
    super.key,
    required this.label,
    required this.onConfirmed,
    this.invite = false,
  });

  final String label;

  /// Gets the middle of the thumb on the screen. The track stays filled until
  /// this completes, then resets.
  final Future<void> Function(Offset thumb) onConfirmed;

  /// A light runs once around the track when this becomes true.
  final bool invite;

  @override
  State<SwipeToConfirm> createState() => _SwipeToConfirmState();
}

class _SwipeToConfirmState extends State<SwipeToConfirm>
    with TickerProviderStateMixin {
  static const double _confirmThreshold = 0.58;
  static const double _flickVelocity = 900;
  static const double _flickMinProgress = 0.25;
  static final SpringDescription _returnSpring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 260);
  static final SpringDescription _hopSpring =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 300, ratio: 0.5);

  late final AnimationController _progress = AnimationController(vsync: this)
    ..addListener(_lightThumb);
  late final AnimationController _lit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
  );
  late final AnimationController _sheen = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _confirming = false;
  bool _touched = false;
  bool _held = false;
  double _beyond = 0;

  @override
  void didUpdateWidget(SwipeToConfirm old) {
    super.didUpdateWidget(old);
    if (widget.invite && !old.invite && !_touched) _shine();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.invite && _sheen.isDismissed && !_touched) _shine();
  }

  void _shine() {
    if (!MediaQuery.disableAnimationsOf(context)) _sheen.forward(from: 0);
  }

  @override
  void dispose() {
    _progress.dispose();
    _lit.dispose();
    _sheen.dispose();
    super.dispose();
  }

  /// The thumb is white as soon as it may be let go.
  void _lightThumb() {
    final past = _progress.value >= _confirmThreshold;
    if (past == _lit.isForwardOrCompleted) return;
    past ? _lit.forward() : _lit.reverse();
  }

  void _onTouch() {
    _sheen.value = 1;
    setState(() {
      _touched = true;
      _held = true;
    });
  }

  void _onRelease() => setState(() => _held = false);

  double _slack() => StradioMotion.rubberBand(_beyond, 40);

  void _onDragUpdate(DragUpdateDetails details, double travel) {
    if (_confirming) return;
    final wasPast = _progress.value >= _confirmThreshold;
    final wanted = _progress.value + (_beyond + details.delta.dx) / travel;
    _beyond = (wanted - wanted.clamp(0.0, 1.0)) * travel;
    // Also tells the track when only the slack has changed.
    _progress.value = wanted.clamp(0.0, 1.0);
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
    _beyond = 0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = 0;
      return;
    }
    _progress.animateWith(
      SpringSimulation(_returnSpring, _progress.value, 0, velocity),
    );
  }

  /// Shows a finger that only taps which way to go.
  void _hop() {
    if (_confirming || MediaQuery.disableAnimationsOf(context)) return;
    _progress.animateWith(SpringSimulation(_hopSpring, 0, 0, 2.6));
  }

  Offset _thumbOnScreen() {
    final box = context.findRenderObject()! as RenderBox;
    return box.localToGlobal(
      Offset(
        box.size.width -
            GlassActionTrack.inset -
            GlassActionTrack.thumbSize / 2,
        box.size.height / 2,
      ),
    );
  }

  Future<void> _confirm() async {
    _confirming = true;
    _beyond = 0;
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
      await widget.onConfirmed(_thumbOnScreen());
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
        return Listener(
          onPointerDown: (_) => _onTouch(),
          onPointerUp: (_) => _onRelease(),
          onPointerCancel: (_) => _onRelease(),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _hop,
            onHorizontalDragUpdate: (details) => _onDragUpdate(details, travel),
            onHorizontalDragEnd: (details) =>
                _onDragEnd(details.primaryVelocity ?? 0, travel),
            onHorizontalDragCancel: () => _onDragEnd(0, travel),
            child: EdgeLight(
              warm: false,
              lap: widget.invite && !_touched,
              child: GlassActionTrack(
                progress: _progress,
                lit: _lit,
                sheen: _sheen,
                speed: () => _progress.isAnimating ? _progress.velocity : 0,
                slack: _slack,
                held: _held,
                labelBuilder: (_) => widget.label,
                icon: Icons.arrow_forward_rounded,
              ),
            ),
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
  const _GlassThumb({required this.icon, required this.bright, this.ink});

  final IconData icon;
  final bool bright;
  final Color? ink;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: GlassActionTrack.thumbSize,
      child: CustomPaint(
        painter: _ThumbPainter(bright: bright),
        child: Icon(
          icon,
          size: 20,
          color: bright ? (ink ?? StradioColors.textAccentDeep) : Colors.white,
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
  const _GlassTrailPainter({required this.thumbLeft, this.light = 0});

  final double thumbLeft;

  /// How much the trail is filled with light, 0 to 1.
  final double light;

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
    if (light > 0) {
      canvas.drawRRect(
        capsule,
        Paint()
          ..shader = LinearGradient(
            colors: [
              const Color(0xFFA995DB).withValues(alpha: 0.10 * light),
              const Color(0xFFC9BCEB).withValues(alpha: 0.42 * light),
              Colors.white.withValues(alpha: 0.62 * light),
            ],
          ).createShader(rect),
      );
    }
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
  bool shouldRepaint(_GlassTrailPainter old) =>
      old.thumbLeft != thumbLeft || old.light != light;
}
