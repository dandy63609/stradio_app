import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../theme/stradio_theme.dart';
import 'motion.dart';

/// Slider whose line bends around the knob. The value rides above the knob, so
/// the finger never covers it.
///
/// The touch part is Flutter's own [Slider], painted invisible: dragging,
/// keyboard and screen readers work as everywhere else.
class BendingSlider extends StatefulWidget {
  const BendingSlider({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.format,
    required this.color,
    required this.onChanged,
    this.tickEvery,
    this.sweetSpot,
  });

  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double value) format;
  final Color color;
  final ValueChanged<double> onChanged;

  /// The phone ticks each time the value passes a multiple of this.
  final double? tickEvery;

  /// Best value. The phone gives a clear tap when it is reached.
  final double? sweetSpot;

  @override
  State<BendingSlider> createState() => _BendingSliderState();
}

class _BendingSliderState extends State<BendingSlider>
    with SingleTickerProviderStateMixin {
  /// 0 at rest, 1 while the finger holds the knob.
  late final AnimationController _lift = AnimationController.unbounded(
    vsync: this,
    value: 0,
  );

  void _hold(bool held) {
    final end = held ? 1.0 : 0.0;
    if (StradioMotion.reduced(context)) {
      _lift.value = end;
      return;
    }
    _lift.animateWith(
      SpringSimulation(
        StradioMotion.glide,
        _lift.value,
        end,
        _lift.isAnimating ? _lift.velocity : 0,
        tolerance: const Tolerance(distance: 0.002, velocity: 0.02),
      ),
    );
  }

  void _change(double value) {
    final old = widget.value;
    if (value == old) return;
    final spot = widget.sweetSpot;
    final every = widget.tickEvery;
    if (spot != null && (old - spot) * (value - spot) <= 0 && old != spot) {
      HapticFeedback.lightImpact();
    } else if (every != null &&
        (old / every).floor() != (value / every).floor()) {
      HapticFeedback.selectionClick();
    }
    widget.onChanged(value);
  }

  @override
  void dispose() {
    _lift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
    final top = 50 * scale;
    return RepaintBoundary(
      child: SizedBox(
        height: top + 50,
        child: CustomPaint(
          painter: _BendPainter(
            lift: _lift,
            at: (widget.value - widget.min) / (widget.max - widget.min),
            text: widget.format(widget.value),
            color: widget.color,
            lineY: top + 8,
            textScale: scale,
          ),
          child: SliderTheme(
            data: const SliderThemeData(
              trackShape: _HiddenTrack(),
              thumbShape: _HiddenKnob(),
              overlayShape: RoundSliderOverlayShape(overlayRadius: 0),
              overlayColor: Colors.transparent,
              tickMarkShape: _NoTicks(),
              showValueIndicator: ShowValueIndicator.never,
            ),
            child: Slider(
              value: widget.value,
              min: widget.min,
              max: widget.max,
              divisions: widget.divisions,
              semanticFormatterCallback: widget.format,
              onChangeStart: (_) => _hold(true),
              onChangeEnd: (_) => _hold(false),
              onChanged: _change,
            ),
          ),
        ),
      ),
    );
  }
}

class _BendPainter extends CustomPainter {
  _BendPainter({
    required this.lift,
    required this.at,
    required this.text,
    required this.color,
    required this.lineY,
    required this.textScale,
  }) : super(repaint: lift);

  static const double side = 20;
  static const int _marks = 46;

  final Animation<double> lift;
  final double at;
  final String text;
  final Color color;
  final double lineY;
  final double textScale;

  @override
  void paint(Canvas canvas, Size size) {
    final held = lift.value;
    final x = side + (size.width - side * 2) * at;
    final height = 13 + 5 * held;
    final half = 30 + 4 * held;
    final top = lineY - height;

    // Marks near the knob grow.
    final mark = Paint()
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i <= _marks; i++) {
      final markX = side + (size.width - side * 2) * i / _marks;
      final away = (markX - x) / 26;
      final near = math.exp(-away * away);
      final major = i % 6 == 0;
      canvas.drawLine(
        Offset(markX, lineY + 24),
        Offset(markX, lineY + 24 + (major ? 8 : 4) + near * 6),
        mark
          ..color = StradioColors.midnight.withValues(
            alpha: (major ? 0.38 : 0.18) + near * 0.4,
          ),
      );
    }

    // Glow inside the bend.
    final glow = Rect.fromCircle(
      center: Offset(x, top),
      radius: 34 + 10 * held,
    );
    canvas.drawRect(
      glow,
      Paint()
        ..shader = ui.Gradient.radial(glow.center, glow.width / 2, [
          color.withValues(alpha: 0.42),
          color.withValues(alpha: 0),
        ]),
    );

    // The line may bend past the ends, but it is only seen up to them.
    final line = Path()
      ..moveTo(math.min(6, x - half - 4), lineY)
      ..lineTo(x - half, lineY)
      ..cubicTo(x - half / 2, lineY, x - half / 2, top, x, top)
      ..cubicTo(x + half / 2, top, x + half / 2, lineY, x + half, lineY)
      ..lineTo(math.max(size.width - 6, x + half + 4), lineY);
    double stop(double value) => (value / size.width).clamp(0.0, 1.0);
    canvas.drawPath(
      line,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(size.width, 0),
          [
            color,
            color,
            StradioColors.borderSubtle,
            StradioColors.borderSubtle,
          ],
          [0, stop(x + half), stop(x + half + 26), 1],
        ),
    );

    final knob = Rect.fromCircle(
      center: Offset(x, lineY + 5 - 2 * held),
      radius: 13 + held,
    );
    canvas
      ..drawOval(
        knob.shift(const Offset(0, 2)).inflate(0.8),
        Paint()..color = StradioColors.midnight.withValues(alpha: 0.12),
      )
      ..drawOval(
        knob,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Color(0xFFF7F2EC), Color(0xFFE6DDE6)],
          ).createShader(knob),
      )
      ..drawOval(
        knob.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white,
      );

    final label = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: text,
        style: StradioTypography.metricValue(
          fontSize: 21 * textScale,
          // Darker than the line, so it is easy to read.
          color: Color.lerp(color, StradioColors.midnight, 0.35)!,
        ).copyWith(height: 1, fontWeight: FontWeight.w600),
      ),
    )..layout();
    canvas
      ..save()
      ..translate(
        x.clamp(label.width / 2 + 4, size.width - label.width / 2 - 4),
        top - 9,
      )
      ..scale(1 + 0.14 * held);
    label
      ..paint(canvas, Offset(-label.width / 2, -label.height))
      ..dispose();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BendPainter old) =>
      old.at != at ||
      old.text != text ||
      old.color != color ||
      old.lineY != lineY ||
      old.textScale != textScale;
}

class _HiddenTrack extends SliderTrackShape {
  const _HiddenTrack();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) => Rect.fromLTWH(
    offset.dx + _BendPainter.side,
    offset.dy,
    math.max(0, parentBox.size.width - _BendPainter.side * 2),
    parentBox.size.height,
  );

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {}
}

class _HiddenKnob extends SliderComponentShape {
  const _HiddenKnob();

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => const Size(48, 48);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {}
}

class _NoTicks extends SliderTickMarkShape {
  const _NoTicks();

  @override
  Size getPreferredSize({
    required SliderThemeData sliderTheme,
    required bool isEnabled,
  }) => Size.zero;

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    required bool isEnabled,
    required TextDirection textDirection,
  }) {}
}
