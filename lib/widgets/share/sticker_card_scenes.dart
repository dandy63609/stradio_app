import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/stradio_theme.dart';
import 'share_card_canvas.dart';
import 'share_card_view.dart';
import 'share_template_models.dart';

// The three run reports. They have no card around them: the drawing itself is
// the report. They are used as transparent stickers in the share studio, and on
// a background in the share sheet (`rhythm_card_scenes.dart`).

/// Width of every report before scaling.
const double reportWidth = 326;

/// Text and stem colours for dark or light backgrounds.
class ReportInk {
  const ReportInk._({
    required this.text,
    required this.muted,
    required this.faint,
    required this.plum,
    required this.isLight,
  });

  /// Ivory ink, for photos and dark backgrounds.
  static const ivory = ReportInk._(
    text: StradioColors.textOnDark,
    muted: Color(0xC7F5F0E8),
    faint: Color(0x57F5F0E8),
    // Twilight plum is too dark to see on a photo.
    plum: Color(0xFF7682DB),
    isLight: true,
  );

  /// Midnight ink, for the daylight background.
  static const midnight = ReportInk._(
    text: StradioColors.textPrimary,
    muted: StradioColors.textSecondary,
    faint: Color(0x33191923),
    plum: StradioColors.twilightPlum,
    isLight: false,
  );

  final Color text;
  final Color muted;
  final Color faint;
  final Color plum;
  final bool isLight;
}

/// Drawing of one report, [reportWidth] wide.
abstract class RunReport {
  factory RunReport(
    StickerTemplateId id,
    ShareCardData data, [
    ReportInk ink = ReportInk.ivory,
  ]) => switch (id) {
    StickerTemplateId.auraWave => _PaceWave(data, ink),
    StickerTemplateId.sonicDial => _SplitDial(data, ink),
    StickerTemplateId.minimalStride => _FullStride(data, ink),
  };

  RunReport._(this.data, this.ink);

  final ShareCardData data;
  final ReportInk ink;

  /// Height without the signature.
  double get _body;

  double get height => _body + 34;

  void _paintBody(ShareCardCanvas c);

  void paint(ShareCardCanvas c) {
    _paintBody(c);
    // Signature: the mark and the name, centred.
    const size = 11.5;
    final name = _width('Stradio', size, 600);
    final left = (reportWidth - name - 17) / 2;
    c.logo(left - 14, height - 27, 40, 34);
    _text(c, 'Stradio', left + 17, height - 6, size: size, weight: 600);
  }

  // --- Text ---

  TextPainter _layout(
    String value,
    double size,
    int weight,
    Color color,
    bool inter,
  ) => TextPainter(
    textDirection: TextDirection.ltr,
    text: TextSpan(
      text: value,
      style: TextStyle(
        fontFamily: inter ? 'Inter' : 'Sora',
        fontSize: size,
        fontWeight: FontWeight.values[weight ~/ 100 - 1],
        height: 1,
        letterSpacing: inter ? 0 : size * -0.025,
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
        // Keeps ivory text readable when the sticker lands on a bright photo.
        shadows: ink.isLight
            ? const [Shadow(color: Color(0x47191923), blurRadius: 6)]
            : null,
      ),
    ),
  )..layout();

  double _width(String value, double size, int weight, {bool inter = false}) {
    final painter = _layout(value, size, weight, ink.text, inter);
    final width = painter.width;
    painter.dispose();
    return width;
  }

  /// Largest size up to [size] at which [value] fits in [width].
  double _fit(String value, double size, int weight, double width) =>
      math.min(size, size * width / math.max(1, _width(value, size, weight)));

  /// One line in Sora, or in Inter for labels. [align] is 0 for left, 0.5 for
  /// centred and 1 for right.
  void _text(
    ShareCardCanvas c,
    String value,
    double x,
    double baseline, {
    required double size,
    int weight = 500,
    double align = 0,
    bool inter = false,
    Color? color,
  }) {
    final painter = _layout(value, size, weight, color ?? ink.text, inter);
    painter
      ..paint(
        c.canvas,
        Offset(
          x - painter.width * align,
          baseline -
              painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        ),
      )
      ..dispose();
  }

  /// A small label with its value below, as in the app's metric pairs.
  void _pair(
    ShareCardCanvas c,
    String label,
    String value,
    double x,
    double y, {
    double align = 0,
    double size = 17,
  }) {
    _text(
      c,
      label,
      x,
      y,
      size: 11,
      align: align,
      inter: true,
      color: ink.muted,
    );
    _text(c, value, x, y + size + 5, size: size, weight: 600, align: align);
  }

  // --- Splits ---

  /// 1 for the fastest pace, 0 for the slowest. Nearly equal paces stay nearly
  /// equal: the full range is used from a difference of 12 percent.
  static List<double> _speedsOf(List<double> paces) {
    if (paces.isEmpty) return const [];
    final best = paces.reduce(math.min);
    final range = math.max(paces.reduce(math.max) - best, best * 0.12);
    return [
      for (final pace in paces) range > 0 ? 1 - (pace - best) / range : 1.0,
    ];
  }

  late final List<double> _speeds = _speedsOf([
    for (final split in data.splits) split.secondsPerKm,
  ]);

  /// Coral for the fast splits, violet for the middle, plum for the slow ones.
  Color _colorOf(double speed) => speed > 0.66
      ? StradioColors.sonicCoral
      : speed > 0.33
      ? StradioColors.rhythmViolet
      : ink.plum;
}

final Expando<Map<StickerTemplateId, ShareCardScene>> _stickers = Expando();

/// Transparent sticker, exactly as tall as this run needs.
ShareCardScene stickerScene(StickerTemplateId id, ShareCardData data) =>
    (_stickers[data] ??= {})[id] ??= ShareCardScene(
      width: reportWidth,
      height: RunReport(id, data).height,
      bleed: 12,
      layers: [ShareCardLayer(paint: (c, d) => RunReport(id, d).paint(c))],
    );

// --- Pace Wave: the run as a soundwave, wider is faster ---

class _PaceWave extends RunReport {
  _PaceWave(super.data, super.ink) : super._();

  static const _top = 84.0;
  static const _middle = 157.0;
  static const _reach = 103.0;

  late final double _row = (396 / math.max(1, data.splits.length)).clamp(
    18.0,
    34.0,
  );

  @override
  double get _body => _top + _row * math.max(1, data.splits.length) + 4;

  @override
  void _paintBody(ShareCardCanvas c) {
    // Two-tone stacked title, as on every screen of the app.
    _text(c, '${data.distance} km', 0, 27, size: 29, weight: 600);
    _text(c, data.totalTime, 0, 59, size: 29, color: ink.muted);
    _text(
      c,
      '${data.pace} /km',
      reportWidth,
      27,
      size: 15,
      weight: 600,
      align: 1,
    );
    _text(
      c,
      '${data.sync} ${data.tr('in sync', 'selaras')}',
      reportWidth,
      58,
      size: 12,
      align: 1,
      inter: true,
      color: ink.muted,
    );

    // Four stems per split, one for each quarter. A run without that detail
    // gets one thicker stem per split.
    final detailed = data.splits.every((s) => s.quarterPaces.length == 4);
    final stems = detailed ? 4 : 1;
    final speeds = detailed
        ? RunReport._speedsOf([for (final s in data.splits) ...s.quarterPaces])
        : _speeds;
    final step = _row / stems;
    final thick = detailed ? math.min(3.8, step * 0.6) : 17.0;
    for (var i = 0; i < speeds.length; i++) {
      c.canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(_middle, _top + step * (i + 0.5)),
            width: _reach * 2 * (0.24 + 0.76 * speeds[i]),
            height: thick,
          ),
          Radius.circular(thick / 2),
        ),
        Paint()..color = _colorOf(speeds[i]),
      );
    }

    for (var i = 0; i < data.splits.length; i++) {
      final split = data.splits[i];
      final y = _top + _row * (i + 0.5);
      final size = math.min(15.0, _row * 0.58);
      _text(
        c,
        split.km,
        0,
        y + size * 0.3,
        size: size * 0.86,
        inter: true,
        color: ink.muted,
      );
      _text(
        c,
        split.pace,
        reportWidth,
        y + size * 0.36,
        size: size,
        weight: 600,
        align: 1,
      );
    }
  }
}

// --- Split Dial: the splits around the app's compass dial ---

class _SplitDial extends RunReport {
  _SplitDial(super.data, super.ink) : super._();

  static const _center = Offset(reportWidth / 2, 160);
  static const _disc = 62.0;
  static const _inner = 69.0;
  static const _outer = 123.0;
  static const _labels = 145.0;

  @override
  double get _body => 318;

  Offset _at(double angle, double radius) =>
      _center + Offset(math.sin(angle), -math.cos(angle)) * radius;

  @override
  void _paintBody(ShareCardCanvas c) {
    final canvas = c.canvas;
    final splits = data.splits;
    final turn = 2 * math.pi / math.max(1, splits.length);
    final fastest = splits.length > 1 ? _speeds.indexOf(1) : -1;

    // Scale marks, as on the dial of the run screen.
    for (var i = 0; i < 60; i++) {
      final angle = i * math.pi / 30;
      canvas.drawLine(
        _at(angle, _outer + 1),
        _at(angle, _outer + (i % 5 == 0 ? 5 : 3)),
        Paint()
          ..strokeWidth = i % 5 == 0 ? 1.1 : 0.8
          ..strokeCap = StrokeCap.round
          ..color = ink.faint,
      );
    }

    // All parts but the fastest share one layer, so their rounded corners do
    // not show where shapes overlap.
    void part(int i, Color color) {
      final radius = _inner + (_outer - _inner) * (0.34 + 0.66 * _speeds[i]);
      const corner = 2.5;
      final gap = splits.length == 1 ? 0.0 : (corner + 1.1);
      final path = Path();
      if (splits.length == 1) {
        path
          ..fillType = PathFillType.evenOdd
          ..addOval(Rect.fromCircle(center: _center, radius: radius - corner))
          ..addOval(Rect.fromCircle(center: _center, radius: _inner + corner));
      } else {
        final start = turn * i - math.pi / 2;
        const low = _inner + corner;
        final high = radius - corner;
        path
          ..arcTo(
            Rect.fromCircle(center: _center, radius: high),
            start + gap / high,
            turn - 2 * gap / high,
            true,
          )
          ..arcTo(
            Rect.fromCircle(center: _center, radius: low),
            start + turn - gap / low,
            -(turn - 2 * gap / low),
            false,
          )
          ..close();
      }
      canvas
        ..drawPath(path, Paint()..color = color)
        ..drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = corner * 2,
        );
    }

    canvas.saveLayer(
      null,
      Paint()..color = Colors.black.withValues(alpha: ink.isLight ? 0.46 : 0.2),
    );
    for (var i = 0; i < splits.length; i++) {
      if (i != fastest) part(i, ink.text);
    }
    canvas.restore();
    if (fastest >= 0) part(fastest, StradioColors.sonicCoral);

    if (splits.length > 1) {
      final size = splits.length > 14 ? 9.0 : 12.0;
      for (var i = 0; i < splits.length; i++) {
        final angle = turn * (i + 0.5);
        final time = _at(angle, _labels);
        final km = _at(angle, _inner + 9.5);
        _text(
          c,
          splits[i].time,
          time.dx,
          time.dy + size * 0.36,
          size: size,
          weight: 600,
          align: 0.5,
          color: i == fastest && ink.isLight ? StradioColors.sonicCoral : null,
        );
        _text(
          c,
          splits[i].km,
          km.dx,
          km.dy + 3,
          size: 8.5,
          align: 0.5,
          inter: true,
          color: i == fastest ? StradioColors.midnight : ink.text,
        );
      }
    }

    // Middle disc with the totals.
    if (ink.isLight) {
      canvas.drawCircle(
        _center,
        _disc,
        Paint()..color = StradioColors.midnight.withValues(alpha: 0.72),
      );
    }
    canvas
      ..drawCircle(
        _center,
        _disc,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = ink.faint,
      )
      ..drawCircle(
        _at(0, _disc),
        3.2,
        Paint()..color = StradioColors.sonicCoral,
      );
    final x = _center.dx;
    final y = _center.dy;
    _text(
      c,
      data.distance,
      x,
      y + 1,
      size: _fit(data.distance, 32, 600, 98),
      weight: 600,
      align: 0.5,
    );
    _text(
      c,
      'km',
      x,
      y + 16,
      size: 12,
      align: 0.5,
      inter: true,
      color: ink.muted,
    );
    _text(c, data.totalTime, x, y + 38, size: 15, weight: 600, align: 0.5);
  }
}

// --- Full Stride: the distance, filled with the ribbon wave ---

class _FullStride extends RunReport {
  _FullStride(super.data, super.ink) : super._();

  late final (String, String) _words = data.headline;
  late final double _size = _fit(_words.$1, 190, 800, reportWidth + 8);

  /// Height of the digits. Sora digits are 0.72 of the font size.
  late final double _digits = _size * 0.72;

  @override
  double get _body => _digits + 98;

  /// Fine ivory edge, so the dark parts of the wave stand out on dark photos.
  void _outline(ShareCardCanvas c, double baseline) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: _words.$1,
        style: TextStyle(
          fontFamily: 'Sora',
          fontSize: _size,
          fontWeight: FontWeight.w800,
          height: 1,
          letterSpacing: _size * -0.025,
          fontFeatures: const [FontFeature.tabularFigures()],
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6
            ..strokeJoin = StrokeJoin.round
            ..color = ink.text,
        ),
      ),
    )..layout();
    painter
      ..paint(
        c.canvas,
        Offset(
          -_size * 0.03,
          baseline -
              painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
        ),
      )
      ..dispose();
  }

  @override
  void _paintBody(ShareCardCanvas c) {
    final canvas = c.canvas;
    final area = Rect.fromLTWH(-10, -10, reportWidth + 20, _digits + 24);
    final base = _digits + 2;

    void digits(Color color) => _text(
      c,
      _words.$1,
      -_size * 0.03,
      base,
      size: _size,
      weight: 800,
      color: color,
    );
    if (ink.isLight) _outline(c, base);
    digits(ink.text);
    // The wave is only kept where the digits are.
    canvas.saveLayer(area, Paint());
    digits(ink.text);
    canvas.saveLayer(area, Paint()..blendMode = BlendMode.srcIn);
    c.ribbon(-14, base + 4, reportWidth + 28, 1);
    canvas
      ..restore()
      ..restore();

    _text(c, _words.$2, 0, base + 32, size: 27, color: ink.muted);
    final y = base + 60;
    _pair(c, data.tr('Time', 'Waktu'), data.totalTime, 0, y);
    _pair(c, 'Pace', '${data.pace} /km', reportWidth / 2, y, align: 0.5);
    _pair(
      c,
      data.tr('In sync', 'Selaras'),
      data.sync,
      reportWidth,
      y,
      align: 1,
    );
  }
}
