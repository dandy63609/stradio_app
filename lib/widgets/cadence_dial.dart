import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/stradio_theme.dart';

/// Compass dial of the Active Run screen, with a wave that answers each step.
///
/// The dial is only hairlines, so the wave stays the loudest thing on it. The
/// rings are drawn once; only the wave and the turning ring move.
class CadenceDial extends StatelessWidget {
  const CadenceDial({
    super.key,
    required this.animation,
    required this.turn,
    required this.energy,
  });

  /// Ticks while [turn] or [energy] change.
  final Listenable animation;

  /// Position in the endless wave loop, 0 to 1.
  final double Function() turn;

  /// 0 while standing still, 1 right after a step.
  final double Function() energy;

  static const double _maxRadius = 128;

  /// Room for the degree labels around the outer ring.
  static const double _labelRoom = 14;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final radius = math.min(
          _maxRadius,
          math.min(constraints.maxWidth - 72, constraints.maxHeight - 28) / 2,
        );
        // No room for a dial, for example in split screen with large text.
        if (radius < 24) return const SizedBox.expand();
        return Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: _RingsPainter(radius)),
              ),
            ),
            SizedBox(
              width: (radius + _labelRoom) * 2,
              height: (radius + _labelRoom) * 2,
              child: const Stack(
                children: [
                  _DegreeLabel('0° / N', Alignment.topCenter),
                  _DegreeLabel('90°', Alignment.centerRight),
                  _DegreeLabel('180° / S', Alignment.bottomCenter),
                  _DegreeLabel('270°', Alignment.centerLeft),
                ],
              ),
            ),
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _WavePainter(
                    animation,
                    radius: radius,
                    readTurn: turn,
                    readEnergy: energy,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DegreeLabel extends StatelessWidget {
  const _DegreeLabel(this.text, this.alignment);

  final String text;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Text(
        text,
        // Part of the drawing, so it does not grow with the phone's text size.
        textScaler: TextScaler.noScaling,
        style: StradioTypography.metricLabel(
          color: StradioColors.textSecondary.withValues(alpha: 0.8),
        ).copyWith(fontSize: 9.5, letterSpacing: 0.9),
      ),
    );
  }
}

/// The still part: outer ring, crosshair and the frosted core.
class _RingsPainter extends CustomPainter {
  const _RingsPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final coreRadius = radius * 0.5625;
    final hairline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = StradioColors.borderSubtle.withValues(alpha: 0.7);
    final cross = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = StradioColors.borderSubtle.withValues(alpha: 0.5);

    canvas
      ..drawCircle(center, radius, hairline)
      ..drawLine(center - Offset(radius, 0), center + Offset(radius, 0), cross)
      ..drawLine(center - Offset(0, radius), center + Offset(0, radius), cross)
      ..drawCircle(
        center,
        coreRadius,
        Paint()..color = StradioColors.surfaceCard.withValues(alpha: 0.45),
      )
      // A faint edge outside the white rim keeps it visible on ivory.
      ..drawCircle(center, coreRadius + 0.8, cross)
      ..drawCircle(
        center,
        coreRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.85),
      )
      ..drawCircle(
        center,
        radius * 0.3125,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = StradioColors.sonicCoral.withValues(alpha: 0.32),
      );
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.radius != radius;
}

/// The moving part: turning dashed ring, wave and the dot that marks a step.
class _WavePainter extends CustomPainter {
  _WavePainter(
    Listenable animation, {
    required this.radius,
    required this.readTurn,
    required this.readEnergy,
  }) : super(repaint: animation);

  final double radius;
  final double Function() readTurn;
  final double Function() readEnergy;

  // Read once per picture, so that nothing but this painter works on a frame.
  double turn = 0;
  double energy = 0;

  static const int _points = 96;

  /// Waves across the width of the screen.
  static const double _waves = 2.7;

  /// Calms the wave towards both edges. Worked out once, not on every frame.
  static final List<double> _envelope = [
    for (var i = 0; i <= _points; i++)
      math.pow(math.sin(i / _points * math.pi).abs(), 0.6).toDouble(),
  ];

  static double _dashRadius = 0;
  static Path _dashes = Path();

  static Path _dashRing(double radius) {
    if (radius == _dashRadius) return _dashes;
    const count = 108;
    const step = math.pi * 2 / count;
    final rect = Rect.fromCircle(center: Offset.zero, radius: radius);
    final ring = Path();
    for (var i = 0; i < count; i++) {
      ring.addArc(rect, i * step, step * 0.5);
    }
    _dashRadius = radius;
    return _dashes = ring;
  }

  @override
  void paint(Canvas canvas, Size size) {
    turn = readTurn();
    energy = readEnergy();
    final center = size.center(Offset.zero);
    _paintTurningRing(canvas, center);
    _paintWave(canvas, size, center.dy);
    _paintStepDot(canvas, center);
  }

  void _paintTurningRing(Canvas canvas, Offset center) {
    final ringRadius = radius * 0.8125;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(turn * math.pi * 2)
      ..drawPath(
        _dashRing(ringRadius),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = StradioColors.midnight.withValues(alpha: 0.11),
      )
      ..drawCircle(
        Offset(0, -ringRadius),
        6,
        Paint()..color = StradioColors.sonicCoral.withValues(alpha: 0.16),
      )
      ..drawCircle(
        Offset(0, -ringRadius),
        3,
        Paint()..color = StradioColors.sonicCoral,
      )
      ..drawCircle(
        Offset(0, ringRadius),
        2.2,
        Paint()..color = StradioColors.twilightPlum.withValues(alpha: 0.7),
      )
      ..restore();
  }

  void _paintWave(Canvas canvas, Size size, double midY) {
    final scale = radius / CadenceDial._maxRadius;
    final coralHeight = (1.6 + energy * 26) * scale;
    final violetHeight = (1.2 + energy * 21) * scale;
    // Whole turns only, so the loop has no visible jump when it restarts.
    final travel = turn * math.pi * 6;
    final swellTravel = turn * math.pi * 2;

    final coral = Path();
    final violet = Path();
    final fill = Path()..moveTo(0, midY);
    final dashed = Path();
    for (var i = 0; i <= _points; i++) {
      final t = i / _points;
      final x = t * size.width;
      final angle = t * math.pi * 2 * _waves - travel;
      final height =
          _envelope[i] *
          (0.78 + 0.22 * math.sin(t * math.pi * 2 - swellTravel));
      final wave = math.sin(angle) * height;
      final coralY = midY - wave * coralHeight;
      final violetY = midY + 2 + math.sin(angle + 0.45) * height * violetHeight;
      final dashedY = midY - wave * coralHeight * 0.42;
      if (i == 0) {
        coral.moveTo(x, coralY);
        violet.moveTo(x, violetY);
      } else {
        coral.lineTo(x, coralY);
        violet.lineTo(x, violetY);
      }
      fill.lineTo(x, midY - wave * coralHeight * 0.8);
      if (i.isEven) {
        dashed.moveTo(x, dashedY);
      } else {
        dashed.lineTo(x, dashedY);
      }
    }
    final glowBottom = midY + radius * 0.62;
    fill
      ..lineTo(size.width, glowBottom)
      ..lineTo(0, glowBottom)
      ..close();

    canvas
      ..drawPath(
        fill,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, midY - coralHeight),
            Offset(0, glowBottom),
            [
              StradioColors.sonicCoral.withValues(alpha: 0.02 + energy * 0.09),
              StradioColors.sonicCoral.withValues(alpha: 0),
            ],
          ),
      )
      ..drawPath(
        violet,
        _stroke(size.width, 2.2, 0.35 + energy * 0.65, const [
          (0.0, StradioColors.twilightPlum, 0.15),
          (0.4, StradioColors.twilightPlum, 0.85),
          (0.7, Color(0xFF8C79BD), 0.65),
          (1.0, StradioColors.rhythmViolet, 0.2),
        ]),
      )
      ..drawPath(
        dashed,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = StradioColors.textAccentDeep.withValues(
            alpha: 0.18 + energy * 0.42,
          ),
      )
      ..drawPath(
        coral,
        _stroke(size.width, 2.8, 0.4 + energy * 0.6, const [
          (0.0, StradioColors.sonicCoral, 0.15),
          (0.35, StradioColors.sonicCoral, 0.75),
          (0.65, StradioColors.textAccentDeep, 0.9),
          (1.0, StradioColors.sonicCoral, 0.25),
        ]),
      );
  }

  /// Line that changes colour from left to right. Each stop is
  /// (position, colour, alpha).
  static Paint _stroke(
    double width,
    double thickness,
    double opacity,
    List<(double, Color, double)> stops,
  ) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = thickness
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..shader = ui.Gradient.linear(
      Offset.zero,
      Offset(width, 0),
      [
        for (final (_, color, alpha) in stops)
          color.withValues(alpha: alpha * opacity),
      ],
      [for (final (position, _, _) in stops) position],
    );

  void _paintStepDot(Canvas canvas, Offset center) {
    if (energy > 0) {
      // Ring that spreads out from the dot after each step.
      canvas.drawCircle(
        center,
        radius * (0.3125 - 0.18 * energy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = StradioColors.sonicCoral.withValues(alpha: 0.5 * energy),
      );
    }
    final dot = 4.5 * (1 + energy * 0.45);
    canvas
      ..drawCircle(
        center,
        dot + 4.5,
        Paint()
          ..color = StradioColors.sonicCoral.withValues(
            alpha: 0.18 + energy * 0.14,
          ),
      )
      ..drawCircle(center, dot, Paint()..color = StradioColors.sonicCoral);
  }

  @override
  bool shouldRepaint(_WavePainter old) => true;
}
