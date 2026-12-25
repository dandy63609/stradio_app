import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/stradio_theme.dart';
import 'motion.dart';

/// A light that runs along the edge of a round button.
///
/// It keeps running while [running] is true and then fades out. When [lap]
/// becomes true it runs around once; when it becomes false, it fades at once.
class EdgeLight extends StatefulWidget {
  const EdgeLight({
    super.key,
    required this.child,
    this.running = false,
    this.lap = false,
    this.warm = true,
  });

  final Widget child;
  final bool running;
  final bool lap;

  /// With coral in it. Otherwise only white and violet.
  final bool warm;

  @override
  State<EdgeLight> createState() => _EdgeLightState();
}

class _EdgeLightState extends State<EdgeLight> with TickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  )..addStatusListener(_stopWhenDark);

  void _stopWhenDark(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) _turn.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.running && !_turn.isAnimating) _start();
  }

  @override
  void didUpdateWidget(EdgeLight old) {
    super.didUpdateWidget(old);
    if (widget.running && !old.running) {
      _start();
    } else if (widget.lap && !old.lap) {
      unawaited(_runOnce());
    } else if (!widget.running && !widget.lap) {
      _glow.reverse();
    }
  }

  void _start() {
    if (StradioMotion.reduced(context)) return;
    _glow.forward();
    _turn.repeat();
  }

  Future<void> _runOnce() async {
    if (StradioMotion.reduced(context)) return;
    _glow.forward();
    _turn.value = 0;
    await _turn.animateTo(0.875);
    if (!mounted || widget.running) return;
    // Fades while it comes back to where it began.
    _glow.reverse();
    _turn.animateTo(1);
  }

  @override
  void dispose() {
    _turn.dispose();
    _glow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    // As large as without the light.
    fit: StackFit.passthrough,
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _EdgeLightPainter(_turn, _glow, warm: widget.warm),
            ),
          ),
        ),
      ),
    ],
  );
}

class _EdgeLightPainter extends CustomPainter {
  _EdgeLightPainter(this.turn, this.glow, {required this.warm})
    : super(repaint: Listenable.merge([turn, glow]));

  final Animation<double> turn;
  final Animation<double> glow;
  final bool warm;

  @override
  void paint(Canvas canvas, Size size) {
    final alpha = glow.value;
    if (alpha == 0) return;
    const width = 2.2;
    final rect = Offset.zero & size;
    final shape = RRect.fromRectAndRadius(
      rect.deflate(width / 2),
      Radius.circular(size.height / 2),
    );
    Color fade(Color color, double strength) =>
        color.withValues(alpha: strength * alpha);
    canvas.drawRRect(
      shape,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = SweepGradient(
          transform: GradientRotation(turn.value * 2 * math.pi - math.pi / 2),
          stops: const [0, 0.55, 0.74, 0.88, 0.95, 0.98, 1],
          colors: [
            fade(StradioColors.rhythmViolet, 0),
            fade(StradioColors.rhythmViolet, 0),
            fade(StradioColors.rhythmViolet, 0.9),
            fade(warm ? StradioColors.sonicCoral : const Color(0xFFE9E1FF), 1),
            fade(Colors.white, 1),
            fade(Colors.white, 0),
            fade(Colors.white, 0),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_EdgeLightPainter old) =>
      old.turn != turn || old.glow != glow || old.warm != warm;
}
