import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Drawing primitives that reproduce the CSS used by the HTML preview
/// (`docs/mockups/daylight-minimal-screens.html`), so each share card can be
/// painted from coordinates measured in the browser instead of by eye.
class ShareShadow {
  const ShareShadow(this.color, this.dx, this.dy, this.blur, this.spread);

  final Color color;
  final double dx;
  final double dy;

  /// CSS blur radius. The Gaussian sigma is half of it.
  final double blur;
  final double spread;

  MaskFilter? get mask =>
      blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur / 2) : null;
}

/// Gradient in absolute card coordinates (or box coordinates inside `box`).
class ShareGradient {
  const ShareGradient.linear(
    double x1,
    double y1,
    double x2,
    double y2,
    this.colors,
    this.stops,
  ) : from = (x1, y1),
      to = (x2, y2),
      radius = null;

  const ShareGradient.radial(
    double cx,
    double cy,
    double this.radius,
    this.colors,
    this.stops,
  ) : from = (cx, cy),
      to = (cx, cy);

  final (double, double) from;
  final (double, double) to;
  final double? radius;
  final List<Color> colors;
  final List<double> stops;

  Shader shader(Offset origin) {
    final a = origin + Offset(from.$1, from.$2);
    final r = radius;
    return r != null
        ? ui.Gradient.radial(a, r, colors, stops)
        : ui.Gradient.linear(a, origin + Offset(to.$1, to.$2), colors, stops);
  }
}

/// Region of the card that frosts whatever is behind it.
class ShareGlass {
  const ShareGlass(
    this.x,
    this.y,
    this.width,
    this.height,
    this.radius,
    this.blur,
    this.saturation,
    this.brightness,
  );

  final double x;
  final double y;
  final double width;
  final double height;
  final double radius;
  final double blur;
  final double saturation;
  final double brightness;

  /// CSS `blur() saturate() brightness()`.
  ui.ImageFilter get filter {
    final s = saturation;
    final b = brightness;
    List<double> row(double r, double g, double bl) => [
      (0.2126 * (1 - s) + r * s) * b,
      (0.7152 * (1 - s) + g * s) * b,
      (0.0722 * (1 - s) + bl * s) * b,
      0,
      0,
    ];
    return ui.ImageFilter.compose(
      outer: ColorFilter.matrix([
        ...row(1, 0, 0),
        ...row(0, 1, 0),
        ...row(0, 0, 1),
        0, 0, 0, 1, 0, //
      ]),
      inner: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
    );
  }
}

class ShareCardCanvas {
  ShareCardCanvas(
    this.canvas, {
    this.logoImage,
    this.ribbonImage,
    this.orbImage,
  });

  final Canvas canvas;
  final ui.Image? logoImage;
  final ui.Image? ribbonImage;
  final ui.Image? orbImage;

  double _followShift = 0;

  RRect _rrect(double x, double y, double w, double h, double radius) =>
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        Radius.circular(radius),
      );

  void clip(double x, double y, double w, double h, double radius) {
    canvas.save();
    canvas.clipRRect(_rrect(x, y, w, h, radius));
  }

  void unclip() => canvas.restore();

  void box(
    double x,
    double y,
    double w,
    double h, {
    double radius = 0,
    Color? color,
    ShareGradient? gradient,
    double borderWidth = 0,
    Color? borderColor,
    bool dashedBorder = false,
    List<ShareShadow> shadows = const [],
    List<ShareShadow> insets = const [],
    BlendMode blend = BlendMode.srcOver,
    double blur = 0,
    double rotation = 0,
  }) {
    if (w <= 0 || h <= 0) return;
    if (rotation != 0) {
      canvas.save();
      canvas.translate(x + w / 2, y + h / 2);
      canvas.rotate(rotation);
      canvas.translate(-x - w / 2, -y - h / 2);
    }
    final shape = _rrect(x, y, w, h, radius);

    if (shadows.isNotEmpty) {
      canvas.save();
      canvas.clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(shape.outerRect.inflate(120))
          ..addRRect(shape),
      );
      for (final s in shadows) {
        canvas.drawRRect(
          shape.inflate(s.spread).shift(Offset(s.dx, s.dy)),
          Paint()
            ..color = s.color
            ..maskFilter = s.mask,
        );
      }
      canvas.restore();
    }

    final soft = blur > 0 ? MaskFilter.blur(BlurStyle.normal, blur) : null;
    if (color != null) {
      canvas.drawRRect(
        shape,
        Paint()
          ..color = color
          ..blendMode = blend
          ..maskFilter = soft,
      );
    }
    if (gradient != null) {
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = gradient.shader(Offset(x, y))
          ..blendMode = blend
          ..maskFilter = soft,
      );
    }

    final inner = shape.deflate(borderWidth);
    if (insets.isNotEmpty) {
      canvas.save();
      canvas.clipRRect(inner);
      for (final s in insets) {
        canvas.drawPath(
          Path()
            ..fillType = PathFillType.evenOdd
            ..addRect(shape.outerRect.inflate(60))
            ..addRRect(inner.deflate(s.spread).shift(Offset(s.dx, s.dy))),
          Paint()
            ..color = s.color
            ..maskFilter = s.mask,
        );
      }
      canvas.restore();
    }
    if (borderWidth > 0 && borderColor != null) {
      if (dashedBorder) {
        final line = Path()..addRRect(shape.deflate(borderWidth / 2));
        canvas.drawPath(
          _dashed(line, [borderWidth * 3, borderWidth * 3], 0),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = borderWidth
            ..color = borderColor,
        );
      } else {
        canvas.drawDRRect(shape, inner, Paint()..color = borderColor);
      }
    }
    if (rotation != 0) canvas.restore();
  }

  void grid(
    double x,
    double y,
    double w,
    double h,
    double stepX,
    double stepY,
    Color color,
  ) {
    final paint = Paint()..color = color;
    for (var gx = x; gx < x + w; gx += stepX) {
      canvas.drawRect(Rect.fromLTWH(gx, y, 1, h), paint);
    }
    for (var gy = y; gy < y + h; gy += stepY) {
      canvas.drawRect(Rect.fromLTWH(x, gy, w, 1), paint);
    }
  }

  /// Draws one line of text with its baseline at [baseline].
  ///
  /// [align] picks which point of the text [x] refers to: 0 left, 0.5 centre,
  /// 1 right. [width] is the space the text took in the design; longer values
  /// shrink to fit [maxWidth] when it is given. A [follow] text (a unit such as
  /// `km`) keeps its gap to the value drawn just before it.
  void text(
    String value,
    double x,
    double baseline, {
    required String font,
    required double size,
    required int weight,
    required Color color,
    required double width,
    double spacing = 0,
    double align = 0,
    double? maxWidth,
    bool follow = false,
    bool tabular = false,
    ShareShadow? shadow,
  }) {
    TextPainter layout(double scale) => TextPainter(
      textDirection: TextDirection.ltr,
      maxLines: 1,
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: font,
          fontFamilyFallback: const [
            'Inter',
            'Roboto',
            'Courier',
            'sans-serif',
          ],
          fontSize: size * scale,
          fontWeight: FontWeight.values[weight ~/ 100 - 1],
          letterSpacing: spacing * scale,
          height: 1,
          color: color,
          fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
          shadows: shadow == null
              ? null
              : [
                  Shadow(
                    color: shadow.color,
                    offset: Offset(shadow.dx, shadow.dy),
                    blurRadius: shadow.blur,
                  ),
                ],
        ),
      ),
    )..layout();

    var painter = layout(1);
    final limit = maxWidth;
    if (limit != null && painter.width > limit) {
      final scale = limit / painter.width;
      painter.dispose();
      painter = layout(scale);
    }
    final left = x + (follow ? _followShift : 0) - painter.width * align;
    if (!follow) _followShift = (painter.width - width) * (1 - align);
    painter.paint(
      canvas,
      Offset(
        left,
        baseline -
            painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
      ),
    );
    painter.dispose();
  }

  /// Width of one line of Inter text.
  double measure(String value, double size, int weight, double spacing) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: size,
          fontWeight: FontWeight.values[weight ~/ 100 - 1],
          letterSpacing: spacing,
        ),
      ),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// Text running bottom to top, used for the Topo Shard side watermark.
  void verticalText(
    String value,
    double centerX,
    double centerY, {
    required double size,
    required double spacing,
    required Color color,
  }) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Space Grotesk',
          fontSize: size,
          fontWeight: FontWeight.w700,
          letterSpacing: spacing,
          color: color,
        ),
      ),
    )..layout();
    canvas.save();
    canvas.translate(centerX, centerY);
    canvas.rotate(-math.pi / 2);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
    painter.dispose();
  }

  void path(
    String data, {
    Color? fill,
    ShareGradient? fillGradient,
    Color? stroke,
    ShareGradient? strokeGradient,
    double strokeWidth = 1,
    bool round = false,
    List<double>? dash,
    double dashOffset = 0,
    ShareShadow? glow,
  }) {
    var shape = parseSharePath(data);
    if (fill != null || fillGradient != null) {
      final paint = Paint();
      if (fill != null) paint.color = fill;
      if (fillGradient != null) {
        paint.shader = fillGradient.shader(Offset.zero);
      }
      canvas.drawPath(shape, paint);
    }
    if (stroke == null && strokeGradient == null) return;
    if (dash != null) shape = _dashed(shape, dash, dashOffset);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = round ? StrokeCap.round : StrokeCap.butt
      ..strokeJoin = round ? StrokeJoin.round : StrokeJoin.miter;
    if (glow != null) {
      canvas.drawPath(
        shape.shift(Offset(glow.dx, glow.dy)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = paint.strokeCap
          ..color = glow.color
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, glow.blur),
      );
    }
    if (stroke != null) paint.color = stroke;
    if (strokeGradient != null) {
      paint.shader = strokeGradient.shader(Offset.zero);
    }
    canvas.drawPath(shape, paint);
  }

  /// The preview's logo file is 362 x 512 with the mark filling only the middle
  /// 39% of its height. The app's file has no such margin, so it is added here.
  void logo(double x, double y, double w, double h, {ShareShadow? shadow}) {
    final image = logoImage;
    if (image == null) return;
    final height = math.min(w / 362, h / 512) * 512 * 0.39;
    final rect = Rect.fromCenter(
      center: Offset(x + w / 2, y + h / 2),
      width: height * image.width / image.height,
      height: height,
    );
    final source =
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble());
    if (shadow != null) {
      canvas.drawImageRect(
        image,
        source,
        rect.shift(Offset(shadow.dx, shadow.dy)),
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = ColorFilter.mode(shadow.color, BlendMode.srcIn)
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: shadow.blur,
            sigmaY: shadow.blur,
          ),
      );
    }
    canvas.drawImageRect(
      image,
      source,
      rect,
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// Harmonic refraction lens, rendered once from the preview's WebGL shader.
  void orb(double x, double y, double size) {
    final image = orbImage;
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(x, y, size, size),
      Paint()..filterQuality = FilterQuality.medium,
    );
  }

  /// Ribbon artwork with its left edge at [x] and its base at [bottom].
  void ribbon(double x, double bottom, double width, double opacity) {
    final image = ribbonImage;
    if (image == null) return;
    final height = width * image.height / image.width;
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      Rect.fromLTWH(x, bottom - height, width, height),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withValues(alpha: opacity),
    );
  }

  /// Icon glyph drawn in a [size] square whose top left is ([x], [y]).
  void icon(IconData icon, double x, double y, double size, Color color) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: size,
          height: 1,
          color: color,
        ),
      ),
    )..layout();
    painter.paint(canvas, Offset(x, y));
    painter.dispose();
  }
}

/// Parses the absolute `M L C Q Z` paths written by the generator.
Path parseSharePath(String data) {
  final path = Path();
  final commands = RegExp('([MLCQZ])([^MLCQZ]*)').allMatches(data);
  for (final command in commands) {
    final n = command[2]!.isEmpty
        ? const <double>[]
        : command[2]!.split(' ').map(double.parse).toList();
    switch (command[1]) {
      case 'M':
        path.moveTo(n[0], n[1]);
      case 'L':
        path.lineTo(n[0], n[1]);
      case 'C':
        path.cubicTo(n[0], n[1], n[2], n[3], n[4], n[5]);
      case 'Q':
        path.quadraticBezierTo(n[0], n[1], n[2], n[3]);
      case 'Z':
        path.close();
    }
  }
  return path;
}

Path _dashed(Path source, List<double> pattern, double offset) {
  final result = Path();
  for (final metric in source.computeMetrics()) {
    var index = 0;
    var position = -offset;
    while (position < metric.length) {
      final next = position + pattern[index % pattern.length];
      if (index.isEven && next > 0) {
        result.addPath(
          metric.extractPath(math.max(0, position), next),
          Offset.zero,
        );
      }
      position = next;
      index++;
    }
  }
  return result;
}
