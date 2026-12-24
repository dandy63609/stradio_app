import 'dart:math' as math;
import 'dart:typed_data';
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
  ) : lift = 0,
      bevel = 0,
      isLight = false;

  /// Photo Glass slab for white text. The photo stays recognisable, but bright
  /// photos are dimmed enough to read on.
  const ShareGlass.smoked(this.x, this.y, this.width, this.height, this.radius)
    : blur = 10,
      saturation = 1.9,
      brightness = 0.48,
      lift = 0.05,
      bevel = 9,
      isLight = false;

  /// Photo Glass slab for dark text. Dark photos are lifted enough to read on.
  const ShareGlass.crystal(this.x, this.y, this.width, this.height, this.radius)
    : blur = 10,
      saturation = 1.6,
      brightness = 0.5,
      lift = 0.48,
      bevel = 9,
      isLight = true;

  final double x;
  final double y;
  final double width;
  final double height;
  final double radius;
  final double blur;
  final double saturation;
  final double brightness;

  /// Added to every colour (0..1), so dark photos never go fully black.
  final double lift;

  /// Width of the polished edge that bends the photo. 0 for plain frosting.
  final double bevel;

  /// Light glass carries dark text, smoked glass white text.
  final bool isLight;

  Rect get rect => Rect.fromLTWH(x, y, width, height);

  /// [radius] limited to what fits, so it can be made smaller step by step.
  double get cornerRadius => math.min(radius, rect.shortestSide / 2);

  /// CSS `blur() saturate() brightness()`.
  ui.ImageFilter get filter => ui.ImageFilter.compose(
    outer: _tone(saturation, brightness, lift),
    inner: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
  );

  /// The polished edge: clear, brighter, and showing what lies [_bend] pixels
  /// further in, as the rim of a lens does. [center] is the middle of the glass
  /// in the coordinates of the layer it is painted in.
  ui.ImageFilter edgeFilter(Offset center) {
    // At most half way in, or a flat panel would show a single colour.
    final sx = 1 / (1 - math.min(_bend / width, 0.25) * 2);
    final sy = 1 / (1 - math.min(_bend / height, 0.25) * 2);
    return ui.ImageFilter.compose(
      outer: isLight ? _tone(1.5, 0.9, 0.16) : _tone(1.35, 1.0, 0.03),
      inner: ui.ImageFilter.compose(
        outer: ui.ImageFilter.blur(sigmaX: 0.8, sigmaY: 0.8),
        inner: ui.ImageFilter.matrix(
          Float64List.fromList([
            sx, 0, 0, 0, //
            0, sy, 0, 0, //
            0, 0, 1, 0, //
            center.dx * (1 - sx), center.dy * (1 - sy), 0, 1, //
          ]),
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }

  static const double _bend = 44;

  static ColorFilter _tone(double s, double b, double lift) {
    List<double> row(double r, double g, double bl) => [
      (0.2126 * (1 - s) + r * s) * b,
      (0.7152 * (1 - s) + g * s) * b,
      (0.0722 * (1 - s) + bl * s) * b,
      0,
      lift * 255,
    ];
    return ColorFilter.matrix([
      ...row(1, 0, 0),
      ...row(0, 1, 0),
      ...row(0, 0, 1),
      0, 0, 0, 1, 0, //
    ]);
  }
}

class ShareCardCanvas {
  ShareCardCanvas(
    this.canvas, {
    this.logoImage,
    this.ribbonImage,
    this.photoImage,
    this.hasBackdrop = true,
  });

  final Canvas canvas;
  final ui.Image? logoImage;
  final ui.Image? ribbonImage;
  final ui.Image? photoImage;

  /// False when nothing is behind the card (transparent export, high contrast).
  /// Glass then gets a fill of its own, or its text could not be read.
  final bool hasBackdrop;

  double _followShift = 0;

  RRect _rrect(double x, double y, double w, double h, double radius) =>
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        Radius.circular(radius),
      );

  /// The runner photo filling [target], printed in one [ink]: light areas take
  /// that colour and dark areas stay dark.
  void photo(Rect target, Color ink) {
    final image = photoImage;
    if (image == null) {
      canvas.drawRect(target, Paint()..color = ink);
      return;
    }
    final size = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(BoxFit.cover, size, target.size);
    canvas.drawImageRect(
      image,
      Alignment.topCenter.inscribe(fitted.source, Offset.zero & size),
      target,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = ColorFilter.mode(ink, BlendMode.modulate),
    );
  }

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

  /// Shadow of a glass slab. It stays outside the shape, so it never shows
  /// through the glass. Tinted plum, because grey makes glass look dusty.
  void glassShadow(ShareGlass g) {
    const tint = Color(0xFF17122B);
    final shape = _rrect(g.x, g.y, g.width, g.height, g.cornerRadius);
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(g.rect.inflate(88))
          ..addRRect(shape),
      )
      ..drawRRect(
        shape.deflate(12).shift(const Offset(0, 26)),
        Paint()
          ..color = tint.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20),
      )
      ..drawRRect(
        shape.shift(const Offset(0, 3)),
        Paint()
          ..color = tint.withValues(alpha: 0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..restore();
  }

  /// The material of a glass slab: the photo behind it is already frosted and
  /// bent, this adds the light. It comes from the top left, runs along the
  /// polished edge, and leaves again at the bottom right.
  void glass(ShareGlass g) {
    final rect = g.rect;
    final light = g.isLight;
    final shape = _rrect(g.x, g.y, g.width, g.height, g.cornerRadius);
    final inner = shape.deflate(g.bevel);
    Shader sweep(List<Color> colors, List<double> stops) =>
        ui.Gradient.linear(rect.topLeft, rect.bottomRight, colors, stops);
    Color white(double alpha) => Colors.white.withValues(alpha: alpha);

    canvas
      ..save()
      ..clipRRect(shape);
    if (!hasBackdrop) {
      canvas.drawRect(
        rect,
        Paint()..color = Color(light ? 0xF2FAF7F2 : 0xD9232130),
      );
    }

    // Body: a little milk where the light enters.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = sweep(
          light
              ? [white(0.34), white(0.04), white(0.16)]
              : [white(0.17), white(0.01), white(0.07)],
          const [0, 0.5, 1],
        ),
    );

    // Two window reflections, cut off sharply like on a real pane.
    final slant = g.height * 0.46;
    canvas
      ..save()
      ..clipRRect(inner);
    for (final (start, band) in const [(0.30, 0.25), (0.60, 0.055)]) {
      final left = g.x + g.width * start;
      final right = left + g.width * band;
      canvas.drawPath(
        Path()
          ..moveTo(left + slant * 0.5, g.y)
          ..lineTo(right + slant * 0.5, g.y)
          ..lineTo(right - slant * 0.5, g.y + g.height)
          ..lineTo(left - slant * 0.5, g.y + g.height)
          ..close(),
        Paint()
          ..shader = ui.Gradient.linear(
            rect.topCenter,
            rect.bottomCenter,
            [white(light ? 0.34 : 0.13), white(light ? 0.05 : 0.015)],
            const [0, 0.8],
          ),
      );
    }
    canvas.restore();

    // The polished edge: brightest where light enters and where it leaves.
    canvas
      ..drawDRRect(
        shape,
        inner,
        Paint()
          ..shader = sweep(
            [
              white(light ? 0.42 : 0.30),
              white(light ? 0.10 : 0.02),
              white(light ? 0.08 : 0),
              white(light ? 0.36 : 0.24),
            ],
            const [0, 0.36, 0.64, 1],
          ),
      )
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(30))
          ..addRRect(shape),
        Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.4)
          ..shader = sweep(
            [white(0.9), white(0.22), white(0.08), white(0.75)],
            const [0, 0.34, 0.66, 1],
          ),
      );
    // Thick glass splits light: a breath of violet and coral inside the edge.
    canvas
      ..drawRRect(
        shape.deflate(2.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..shader = ui.Gradient.linear(
            rect.topRight,
            rect.bottomLeft,
            const [
              Color(0xA6B9A6F2),
              Color(0x00B9A6F2),
              Color(0x00FF8A75),
              Color(0xA6FF8A75),
            ],
            const [0, 0.34, 0.66, 1],
          ),
      )
      // Where the edge meets the flat pane: shade on the lit side, light on
      // the other.
      ..drawRRect(
        inner,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8
          ..shader = sweep(
            [
              Color(light ? 0x3D2B2348 : 0x6614101F),
              const Color(0x0014101F),
              white(0),
              white(light ? 0.9 : 0.5),
            ],
            const [0, 0.42, 0.6, 1],
          ),
      )
      ..restore();

    // Sharp outline: a hairline of light on a hairline of shade.
    canvas
      ..drawRRect(
        shape.inflate(0.3),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = const Color(0x5214101F),
      )
      ..drawRRect(
        shape.deflate(0.65),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3
          ..shader = sweep(
            [white(1), white(0.62), white(0.38), white(0.95)],
            const [0, 0.34, 0.64, 1],
          ),
      );
  }

  /// Small raised tile on top of a glass slab.
  void glassTile(
    double x,
    double y,
    double w,
    double h,
    double radius, {
    double strength = 1,
  }) {
    final shape = _rrect(x, y, w, h, radius);
    final rect = shape.outerRect;
    Shader sweep(double a, double b, double c) => ui.Gradient.linear(
      rect.topLeft,
      rect.bottomRight,
      [
        for (final alpha in [a, b, c]) Colors.white.withValues(alpha: alpha),
      ],
      const [0, 0.5, 1],
    );
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(24))
          ..addRRect(shape),
      )
      ..drawRRect(
        shape.shift(const Offset(0, 4)),
        Paint()
          ..color = const Color(0x2B17122B)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..restore()
      ..drawRRect(
        shape,
        Paint()
          ..shader = sweep(0.62 * strength, 0.26 * strength, 0.42 * strength),
      )
      ..drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = sweep(1, 0.5, 0.9),
      );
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
