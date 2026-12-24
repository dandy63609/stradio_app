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
///
/// `dark` picks the version for dark cards.
extension ShareCardGraphics on ShareCardCanvas {
  RRect _round(double x, double y, double w, double h, double r) =>
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        Radius.circular(math.min(r, math.min(w, h) / 2)),
      );

  Shader _sweep(Rect r, List<Color> colors, List<double> stops) =>
      ui.Gradient.linear(r.topLeft, r.bottomRight, colors, stops);

  Color _on(bool dark, double alpha) =>
      (dark ? Colors.white : _shade).withValues(alpha: alpha);

  // --- Surfaces ---

  /// A box on a card or page: clean fill, sharp rim, small tinted shadow.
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

  /// Hairline that fades out at both ends.
  void rule(
    double x,
    double y,
    double length, {
    required bool dark,
    bool vertical = false,
  }) {
    final rect = vertical
        ? Rect.fromLTWH(x, y, 1, length)
        : Rect.fromLTWH(x, y, length, 1);
    final strong = _on(dark, dark ? 0.22 : 0.16);
    final none = _on(dark, 0);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          vertical ? rect.bottomLeft : rect.topRight,
          [none, strong, strong, none],
          const [0, 0.18, 0.82, 1],
        ),
    );
  }

  void dot(double cx, double cy, double radius, Color color) {
    canvas
      ..drawCircle(
        Offset(cx, cy),
        radius + 2.4,
        Paint()..color = color.withValues(alpha: 0.24),
      )
      ..drawCircle(Offset(cx, cy), radius, Paint()..color = color);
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

  /// A number with its unit, placed as one group. [align] as in [text].
  void metric(
    String value,
    String unit,
    double x,
    double baseline, {
    required double size,
    required Color color,
    required Color unitColor,
    double? unitSize,
    int weight = 600,
    double align = 0,
  }) {
    TextSpan span(String text, double fontSize, int w, Color c, double space) =>
        TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Sora',
            fontSize: fontSize,
            fontWeight: FontWeight.values[w ~/ 100 - 1],
            letterSpacing: space,
            height: 1,
            color: c,
          ),
        );
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        children: [
          span(value, size, weight, color, size * -0.035),
          if (unit.isNotEmpty)
            span(
              size > 40 ? ' $unit' : ' $unit',
              unitSize ?? size * 0.55,
              500,
              unitColor,
              0,
            ),
        ],
      ),
    )..layout();
    painter
      ..paint(
        canvas,
        Offset(
          x - painter.width * align,
          baseline -
              painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        ),
      )
      ..dispose();
  }

  /// Rounded tag that grows with its text. [align] picks which point of the
  /// tag [x] refers to. [mark] draws a small sign centred at the given point.
  void pill(
    String value,
    double x,
    double y, {
    required bool dark,
    double height = 28,
    double size = 11,
    int weight = 600,
    double align = 0.5,
    double spacing = 0.2,
    Color? color,
    void Function(double cx, double cy)? mark,
  }) {
    final textWidth = measure(value, size, weight, spacing);
    final lead = mark == null ? 0.0 : 16.0;
    final width = textWidth + lead + height * 0.86;
    final left = x - width * align;
    tile(left, y, width, height, height / 2, dark: dark);
    mark?.call(left + height * 0.43 + 5, y + height / 2);
    label(
      value,
      left + height * 0.43 + lead,
      y + height / 2 + size * 0.36,
      size: size,
      weight: weight,
      spacing: spacing,
      color: color ?? (dark ? Colors.white : cardInk),
    );
  }

  // --- Cadence chart ---

  /// Cadence over the run. The tinted band is the lock zone, the dashed line
  /// the average, and the number marks the fastest part.
  void cadenceChart(
    ShareCardData d, {
    required int count,
    required double left,
    required double right,
    required double top,
    required double bottom,
    required double barWidth,
    required bool dark,
  }) {
    final chart = d.chart(count);
    final height = bottom - top;
    double yOf(double level) => bottom - height * (0.2 + 0.8 * level);

    // Scale lines.
    for (var i = 0; i < 4; i++) {
      final y = top + height * i / 4;
      for (var x = left; x < right; x += 5) {
        canvas.drawRect(
          Rect.fromLTWH(x, y, 1.6, 0.8),
          Paint()..color = _on(dark, dark ? 0.17 : 0.15),
        );
      }
    }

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
            cardCoral.withValues(alpha: dark ? 0.20 : 0.15),
            cardViolet.withValues(alpha: dark ? 0.16 : 0.15),
          ]),
      );
    }

    final step = count < 2 ? 0.0 : (right - left - barWidth) / (count - 1);
    var peak = 0;
    for (var i = 0; i < chart.bars.length; i++) {
      if (chart.bars[i].level > chart.bars[peak].level) peak = i;
    }

    // Slots at full height; they also show when a run has no steps.
    for (var i = 0; i < count; i++) {
      canvas.drawRRect(
        _round(left + i * step, top, barWidth, height, barWidth / 2),
        Paint()..color = _on(dark, dark ? 0.06 : 0.05),
      );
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
            _barColors(rank, dark),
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
      // Tick under each part, longer at every third.
      canvas.drawRect(
        Rect.fromLTWH(
          x + barWidth / 2 - 0.4,
          bottom + 4,
          0.8,
          i % 3 == 0 ? 5 : 2.5,
        ),
        Paint()..color = _on(dark, i % 3 == 0 ? 0.45 : 0.25),
      );
    }

    final average = chart.average;
    if (average != null) {
      final y = yOf(average);
      for (var x = left - 4; x < right + 4; x += 7) {
        canvas.drawRect(
          Rect.fromLTWH(x, y - 0.5, math.min(4, right + 4 - x), 1),
          Paint()
            ..color = (dark ? Colors.white : cardInk).withValues(alpha: 0.6),
        );
      }
      label(
        'avg',
        right + 6,
        y + 2.8,
        size: 8,
        weight: 600,
        color: dark ? const Color(0xCCFFFFFF) : cardInk,
      );
    }

    if (chart.bars.isNotEmpty && zone != null) {
      final x = left + peak * step + barWidth / 2;
      final y = yOf(chart.bars[peak].level);
      final sign = Path()
        ..moveTo(x - 3, y - 7.5)
        ..lineTo(x + 3, y - 7.5)
        ..lineTo(x, y - 3.8)
        ..close();
      final color = dark ? cardCoral : const Color(0xFFB53D28);
      canvas.drawPath(sign, Paint()..color = color);
      label(d.peak, x, y - 11, size: 10, weight: 600, align: 0.5, color: color);
    }
  }

  List<Color> _barColors(double rank, bool dark) => rank >= 0.74
      ? const [Color(0xFFFF9C87), cardCoral, Color(0xFFEE5A42)]
      : rank >= 0.42
      ? const [Color(0xFFCDBFF2), cardViolet, Color(0xFF8C76CB)]
      : rank >= 0.15
      ? (dark
            ? const [Color(0xFF97A2F0), Color(0xFF6F7BD8), Color(0xFF515CB4)]
            : const [Color(0xFF7D89D6), Color(0xFF515CAF), cardPlum])
      : (dark
            ? const [Color(0x8CFFFFFF), Color(0x66FFFFFF), Color(0x40FFFFFF)]
            : const [Color(0xFFD9D0C6), Color(0xFFCBC0B4), Color(0xFFBDB0A4)]);

  // --- Rings ---

  /// Ring that fills clockwise from the top, with tick marks around it.
  void progressRing(
    double cx,
    double cy, {
    required double radius,
    required double width,
    required double tickRadius,
    required double tickLength,
    required int ticks,
    required double progress,
    required bool dark,
  }) {
    final center = Offset(cx, cy);
    const top = -math.pi / 2;
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);

    for (var i = 0; i < ticks; i++) {
      final angle = top + 2 * math.pi * i / ticks;
      final major = i % (ticks ~/ 12) == 0;
      final reached = i / ticks <= progress && progress > 0;
      final direction = Offset(math.cos(angle), math.sin(angle));
      canvas.drawLine(
        center + direction * tickRadius,
        center + direction * (tickRadius + tickLength * (major ? 1 : 0.55)),
        Paint()
          ..strokeWidth = major ? 1.4 : 0.9
          ..strokeCap = StrokeCap.round
          ..color = reached
              ? Color.lerp(
                  cardCoral,
                  cardViolet,
                  i / ticks,
                )!.withValues(alpha: major ? 1 : 0.62)
              : _on(dark, major ? 0.4 : 0.2),
      );
    }

    final circle = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = _on(dark, dark ? 0.10 : 0.09),
    );
    for (final edge in [-0.5, 0.5]) {
      canvas.drawCircle(
        center,
        radius + width * edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = _on(dark, dark ? 0.24 : 0.14),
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
    // Light on the upper side of the ring.
    if (width >= 5) {
      canvas.drawArc(
        circle.inflate(width * 0.26),
        top,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 0.13
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withValues(alpha: 0.42),
      );
    }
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

  /// Slim progress line used at the bottom of a tile.
  void miniBar(
    double x,
    double y,
    double width,
    double progress, {
    required bool dark,
  }) {
    canvas.drawRRect(
      _round(x, y, width, 4, 2),
      Paint()..color = _on(dark, dark ? 0.16 : 0.10),
    );
    final filled = width * progress.clamp(0.0, 1.0);
    if (filled < 4) return;
    canvas.drawRRect(
      _round(x, y, filled, 4, 2),
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(x, y),
          Offset(x + width, y),
          const [cardCoral, cardViolet],
        ),
    );
  }
}
