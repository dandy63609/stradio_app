import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'share_card_canvas.dart';
import 'share_card_view.dart';

const Color cardCoral = Color(0xFFFF765F);
const Color cardViolet = Color(0xFFA995DB);
const Color cardPlum = Color(0xFF46509E);
const Color cardInk = Color(0xFF191923);
const Color cardMuted = Color(0xFF625D72);
const Color _shade = Color(0xFF2B2348);

/// Detailed graphics of the Cadence Summary page. Everything is drawn as
/// shapes, so it stays sharp at any size.
extension ShareCardGraphics on ShareCardCanvas {
  RRect _round(double x, double y, double w, double h, double r) =>
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        Radius.circular(math.min(r, math.min(w, h) / 2)),
      );

  Shader _sweep(Rect r, List<Color> colors, List<double> stops) =>
      ui.Gradient.linear(r.topLeft, r.bottomRight, colors, stops);

  // --- Surfaces ---

  /// A box on the page: clean fill, sharp rim, small tinted shadow. `dark` is
  /// for boxes on a dark button.
  void tile(
    double x,
    double y,
    double w,
    double h,
    double radius, {
    required bool dark,
  }) {
    final shape = _round(x, y, w, h, radius);
    final rect = shape.outerRect;
    if (!dark) _outerShadow(shape, 0.13, 10, 9, 7);
    _outerShadow(shape, dark ? 0.35 : 0.07, 2, 3, 0);
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = _sweep(
          rect,
          dark
              ? const [Color(0x26FFFFFF), Color(0x0DFFFFFF), Color(0x1AFFFFFF)]
              : const [Color(0xFFFFFFFF), Color(0xFFFBF8F4), Color(0xFFF8F2F1)],
          const [0, 0.5, 1],
        ),
    );
    if (!dark) {
      canvas.drawRRect(
        shape.inflate(0.3),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.7
          ..color = _shade.withValues(alpha: 0.13),
      );
    }
    _rim(shape, dark ? const [0.5, 0.12, 0.3] : const [1, 0.7, 1], 1);
  }

  void _outerShadow(
    RRect shape,
    double alpha,
    double dy,
    double sigma,
    double shrink,
  ) {
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(shape.outerRect.inflate(88))
          ..addRRect(shape),
      )
      ..drawRRect(
        shape.deflate(shrink).shift(Offset(0, dy)),
        Paint()
          ..color = _shade.withValues(alpha: alpha)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      )
      ..restore();
  }

  void _rim(RRect shape, List<double> alphas, double width) {
    canvas.drawRRect(
      shape.deflate(width / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = _sweep(
          shape.outerRect,
          [for (final a in alphas) Colors.white.withValues(alpha: a)],
          const [0, 0.5, 1],
        ),
    );
  }

  // --- Text ---

  /// One line of text that needs no measured width.
  void label(
    String value,
    double x,
    double baseline, {
    required double size,
    required Color color,
    int weight = 500,
    double align = 0,
    double spacing = 0,
    double? maxWidth,
    String font = 'Inter',
  }) => text(
    value,
    x,
    baseline,
    font: font,
    size: size,
    weight: weight,
    color: color,
    width: 0,
    align: align,
    spacing: spacing,
    maxWidth: maxWidth,
  );

  /// A number in Sora with its unit in Inter, placed as one group. [align] as
  /// in [text]. Shrinks when it would be wider than [maxWidth]. Returns its width.
  double metric(
    String value,
    String unit,
    double x,
    double baseline, {
    required double size,
    required Color color,
    required Color unitColor,
    double unitSize = 13,
    double gap = 3,
    int weight = 600,
    double align = 0,
    double? maxWidth,
  }) {
    TextPainter line(
      String text,
      String font,
      double fontSize,
      int w,
      Color c,
      double spacing,
    ) => TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: font,
          fontSize: fontSize,
          fontWeight: FontWeight.values[w ~/ 100 - 1],
          letterSpacing: spacing,
          height: 1,
          color: c,
        ),
      ),
    )..layout();

    void place(TextPainter painter, double left) => painter
      ..paint(
        canvas,
        Offset(
          left,
          -painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        ),
      )
      ..dispose();

    final number = line(value, 'Sora', size, weight, color, size * -0.035);
    final suffix = unit.isEmpty
        ? null
        : line(unit, 'Inter', unitSize, 500, unitColor, 0);
    final numberWidth = number.width;
    final width = numberWidth + (suffix == null ? 0.0 : gap + suffix.width);
    final left = -width * align;

    canvas
      ..save()
      ..translate(x, baseline);
    if (maxWidth != null && width > maxWidth) canvas.scale(maxWidth / width);
    place(number, left);
    if (suffix != null) place(suffix, left + numberWidth + gap);
    canvas.restore();
    return math.min(width, maxWidth ?? width);
  }

  // --- Cadence chart ---

  /// Cadence over the run. The tinted band is the lock zone and the number
  /// marks the fastest part.
  void cadenceChart(
    ShareCardData d, {
    required int count,
    required double left,
    required double right,
    required double top,
    required double bottom,
    required double barWidth,
    required double labelSize,
  }) {
    final chart = d.chart(count);
    final height = bottom - top;
    double yOf(double level) => bottom - height * (0.2 + 0.8 * level);

    final zone = chart.zone;
    if (zone != null) {
      final band = Rect.fromLTRB(
        left - 4,
        yOf(zone.high),
        right + 4,
        yOf(zone.low),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(band, const Radius.circular(5)),
        Paint()
          ..shader = ui.Gradient.linear(band.centerLeft, band.centerRight, [
            cardCoral.withValues(alpha: 0.15),
            cardViolet.withValues(alpha: 0.15),
          ]),
      );
    }

    final step = count < 2 ? 0.0 : (right - left - barWidth) / (count - 1);
    var peak = 0;
    for (var i = 0; i < chart.bars.length; i++) {
      if (chart.bars[i].level > chart.bars[peak].level) peak = i;
    }

    if (chart.bars.isEmpty) {
      // Empty slots for a run without steps.
      for (var i = 0; i < count; i++) {
        canvas.drawRRect(
          _round(left + i * step, top, barWidth, height, barWidth / 2),
          Paint()..color = _shade.withValues(alpha: 0.05),
        );
      }
      return;
    }

    for (var i = 0; i < chart.bars.length; i++) {
      final (:level, :rank) = chart.bars[i];
      final x = left + i * step;
      final y = yOf(level);
      final shape = _round(x, y, barWidth, bottom - y, barWidth / 2);
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(x, y),
            Offset(x, bottom),
            _barColors(rank),
            const [0, 0.35, 1],
          ),
      );
      if (barWidth >= 5) {
        // Light along the left side makes the bar look round.
        canvas.drawRRect(
          _round(
            x + 1,
            y + 1.4,
            barWidth * 0.22,
            math.max(0, bottom - y - 5),
            barWidth,
          ),
          Paint()..color = Colors.white.withValues(alpha: 0.42),
        );
      }
    }

    label(
      d.peak,
      left + peak * step + barWidth / 2,
      yOf(chart.bars[peak].level) - 8,
      size: labelSize,
      weight: 600,
      align: 0.5,
      color: const Color(0xFFB53D28),
    );
  }

  List<Color> _barColors(double rank) => rank >= 0.74
      ? const [Color(0xFFFF9C87), cardCoral, Color(0xFFEE5A42)]
      : rank >= 0.42
      ? const [Color(0xFFCDBFF2), cardViolet, Color(0xFF8C76CB)]
      : rank >= 0.15
      ? const [Color(0xFF7D89D6), Color(0xFF515CAF), cardPlum]
      : const [Color(0xFFD9D0C6), Color(0xFFCBC0B4), Color(0xFFBDB0A4)];

  // --- Rings ---

  /// Ring that fills clockwise from the top.
  void progressRing(
    double cx,
    double cy, {
    required double radius,
    required double width,
    required double progress,
  }) {
    final center = Offset(cx, cy);
    const top = -math.pi / 2;
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);

    final circle = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = _shade.withValues(alpha: 0.09),
    );
    for (final edge in [-0.5, 0.5]) {
      canvas.drawCircle(
        center,
        radius + width * edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = _shade.withValues(alpha: 0.14),
      );
    }
    if (sweep <= 0) return;

    // Turned back a little so the round start keeps the first colour.
    final lead = width / radius;
    canvas.drawArc(
      circle,
      top,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          transform: GradientRotation(top - lead),
          colors: const [
            cardCoral,
            Color(0xFFFF8F7B),
            Color(0xFFD68FC0),
            cardViolet,
            Color(0xFF7F8AE6),
          ],
          stops: const [0, 0.25, 0.5, 0.75, 1],
        ).createShader(circle),
    );
    final end =
        center + Offset(math.cos(top + sweep), math.sin(top + sweep)) * radius;
    canvas
      ..drawCircle(
        end,
        width * 0.78 + 1.4,
        Paint()..color = const Color(0x59120E22),
      )
      ..drawCircle(end, width * 0.78, Paint()..color = Colors.white)
      ..drawCircle(end, width * 0.36, Paint()..color = const Color(0xFF7F8AE6));
  }

  // --- Harmonic refraction ---

  /// Glass sphere with the brand waves bent inside it. All colour stays within
  /// the circle.
  void glassSphere(double cx, double cy, double radius) {
    final center = Offset(cx, cy);
    final rect = Rect.fromCircle(center: center, radius: radius);
    final circle = Path()..addOval(rect);

    // Contact shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(0, radius * 0.98),
        width: radius * 1.5,
        height: radius * 0.34,
      ),
      Paint()
        ..color = _shade.withValues(alpha: 0.38)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.13),
    );

    canvas
      ..save()
      ..clipPath(circle)
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(rect.topCenter, center, const [
            Color(0xFF241F4F),
            Color(0xFF3B418C),
          ]),
      )
      ..save()
      ..translate(cx, cy)
      ..rotate(-0.32);

    const bands = [
      (Color(0xFF5661B8), Color(0xFF3F4795)),
      (Color(0xFF9A7FDD), Color(0xFF6E57BE)),
      (Color(0xFFCB8FD0), Color(0xFF9F6CC4)),
      (Color(0xFFFF8C93), Color(0xFFDB6A9B)),
      (Color(0xFFFF8068), Color(0xFFF0543C)),
      (Color(0xFFFFB59F), Color(0xFFFF8C74)),
    ];
    for (var i = 0; i < bands.length; i++) {
      final base = -0.62 + i * 0.27;
      final edge = Path();
      for (var s = 0; s <= 48; s++) {
        final u = s / 24 - 1; // -1 at the left, 1 at the right.
        // Waves are widest in the middle and squeezed towards the rim, as
        // seen through a lens.
        final bulge = math.sqrt(math.max(0, 1 - u * u * 0.92));
        final wave =
            math.sin(u * 3.3 + i * 0.85) * 0.17 +
            math.sin(u * 6.1 - i * 0.6) * 0.05;
        final p = Offset(u * radius * 1.05, (base + wave) * bulge * radius);
        s == 0 ? edge.moveTo(p.dx, p.dy) : edge.lineTo(p.dx, p.dy);
      }
      final fill = Path.from(edge)
        ..lineTo(radius * 1.1, radius * 1.5)
        ..lineTo(-radius * 1.1, radius * 1.5)
        ..close();
      final (from, to) = bands[i];
      canvas
        // Each layer throws a small shade on the one behind it.
        ..drawPath(
          fill.shift(Offset(0, -radius * 0.035)),
          Paint()
            ..color = const Color(0x4D140F33)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 0.035),
        )
        ..drawPath(
          fill,
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(-radius, base * radius),
              Offset(radius, (base + 0.5) * radius),
              [from, to],
            ),
        )
        ..drawPath(
          edge,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.9
            ..color = Colors.white.withValues(alpha: 0.5),
        );
    }
    canvas.restore();

    // Calm, darker middle so the text can be read.
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(
            center,
            radius * 0.82,
            const [Color(0xA61C1740), Color(0x851C1740), Color(0x001C1740)],
            const [0, 0.5, 1],
          ),
      )
      // Thicker glass towards the rim.
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(
            center - Offset(radius * 0.1, radius * 0.14),
            radius * 1.16,
            const [Color(0x00120E2A), Color(0x00120E2A), Color(0x8C120E2A)],
            const [0, 0.72, 1],
          ),
      )
      // Light leaving at the bottom right.
      ..drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(
            center + Offset(radius * 0.52, radius * 0.66),
            radius * 0.5,
            const [Color(0x8CFFE3D8), Color(0x00FFE3D8)],
          ),
      );

    // Sharp window reflection at the top left.
    final window = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: center, radius: radius * 0.91)),
      Path()..addOval(
        Rect.fromCircle(
          center: center + Offset(radius * 0.17, radius * 0.27),
          radius: radius * 0.98,
        ),
      ),
    );
    canvas
      ..drawPath(
        window,
        Paint()
          ..shader = ui.Gradient.linear(
            rect.topLeft,
            center + Offset(radius * 0.3, -radius * 0.3),
            const [Color(0xE6FFFFFF), Color(0x26FFFFFF)],
          ),
      )
      ..restore()
      ..drawCircle(
        center,
        radius - 0.7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..shader = _sweep(
            rect,
            const [Color(0xF2FFFFFF), Color(0x59FFFFFF), Color(0xD9FFFFFF)],
            const [0.1, 0.5, 0.9],
          ),
      )
      ..drawCircle(
        center,
        radius + 0.3,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = _shade.withValues(alpha: 0.35),
      );
  }
}
