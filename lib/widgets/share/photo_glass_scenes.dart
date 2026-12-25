import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../theme/stradio_theme.dart';
import 'share_card_canvas.dart';
import 'share_card_graphics.dart';
import 'share_card_view.dart';

// Classic Wave and Orbital Nexus: five panes of glass each, over a photo. The
// panes of a card share one blur, so a card costs the same as a single pane.

const _inkOnGlass = Colors.white;
const _mutedOnGlass = Color(0xDBFFFFFF);

Color _white(double alpha) => Colors.white.withValues(alpha: alpha);

Paint _line(Color color, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = color;

// --- Classic Wave ---

const _wavePanel = ShareGlass.aura(0, 0, 346, 290, 46);
const _cadencePill = ShareGlass.aura(0, 298, 169, 90, 45);
const _distancePill = ShareGlass.aura(177, 298, 169, 90, 45);
const _pacePill = ShareGlass.aura(0, 396, 169, 90, 45);
const _syncPill = ShareGlass.aura(177, 396, 169, 90, 45);

/// Soft glowing glass: cadence through the run as one line of light, and four
/// pills with the numbers.
final ShareCardScene classicWaveScene = ShareCardScene(
  width: 346,
  height: 486,
  layers: [
    ShareCardLayer(
      panes: const [
        _wavePanel,
        _cadencePill,
        _distancePill,
        _pacePill,
        _syncPill,
      ],
      paint: (c, d) {
        _CadenceWave(d).paint(c);
        final variation = d.variationPercent;
        final best = d.bestPace;
        _pill(
          c,
          _cadencePill,
          const [Color(0xCCB53D28), Color(0xDBD64E36), Color(0xCCFF765F)],
          label: d.tr('Average spm', 'Rata-rata spm'),
          value: d.spm,
          chip: variation == null ? null : '±$variation%',
          icon: 'M0 9L4 9L7 2L11 16L14 9L18 9',
        );
        _pill(
          c,
          _distancePill,
          const [Color(0x47191923), Color(0x33191923), Color(0x1F191923)],
          label: d.tr('Distance', 'Jarak'),
          value: d.distance,
          unit: 'km',
          icon:
              'M9 17C5 12.5 3 9.8 3 7C3 3.7 5.7 1 9 1C12.3 1 15 3.7 15 7C15 9.8 13 12.5 9 17M9 9.2C10.2 9.2 11.2 8.2 11.2 7C11.2 5.8 10.2 4.8 9 4.8C7.8 4.8 6.8 5.8 6.8 7C6.8 8.2 7.8 9.2 9 9.2',
        );
        _pill(
          c,
          _pacePill,
          const [Color(0xDB262152), Color(0xD646509E), Color(0xDBA995DB)],
          label: 'Pace per km',
          value: d.pace,
          chip: best == null ? null : '${d.tr('Best', 'Top')} $best',
          icon:
              'M9 17C12.9 17 16 13.9 16 10C16 6.1 12.9 3 9 3C5.1 3 2 6.1 2 10C2 13.9 5.1 17 9 17M9 10L9 6.4M7 0.8L11 0.8M9 10L11.4 11.6',
        );
        _paintSyncPill(c, d);
      },
    ),
  ],
);

void _pill(
  ShareCardCanvas c,
  ShareGlass g,
  List<Color> tint, {
  required String label,
  required String value,
  required String icon,
  String unit = '',
  String? chip,
}) {
  c.auraGlass(g, (rect) {
    c.canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          tint,
          const [0, 0.58, 1],
        ),
    );
  });
  c.label(label, g.x + 27, g.y + 32, size: 12, color: _inkOnGlass);
  c.canvas
    ..save()
    ..translate(g.x + 124, g.y + 18);
  c.path(icon, stroke: _inkOnGlass, strokeWidth: 1.4, round: true);
  c.canvas.restore();
  final width = c.metric(
    value,
    unit,
    g.x + 26,
    g.y + 68,
    size: 26,
    weight: 500,
    unitSize: 12,
    maxWidth: 116,
    color: _inkOnGlass,
    unitColor: _mutedOnGlass,
  );
  if (chip == null) return;
  // Left out when a long number needs the room.
  final chipWidth = c.textWidth(chip, 11) + 16;
  final left = 26 + width + 9;
  if (left + chipWidth > 156) return;
  c.box(
    g.x + left,
    g.y + 50,
    chipWidth,
    20,
    radius: 10,
    color: _white(0.12),
    borderWidth: 0.8,
    borderColor: _white(0.38),
  );
  c.label(chip, g.x + left + 8, g.y + 64, size: 11, color: _inkOnGlass);
}

void _paintSyncPill(ShareCardCanvas c, ShareCardData d) {
  const g = _syncPill;
  final orb = Offset(g.x + 129, g.y + 45);
  c.auraGlass(g, (rect) {
    c.canvas.drawRect(rect, Paint()..color = const Color(0x3D191923));
    c
      ..glow(rect, orb + const Offset(1, -7), 46, const [
        Color(0xF2FF765F),
        Color(0x99FF765F),
        Color(0x00FF765F),
      ])
      ..glow(rect, orb + const Offset(-17, 21), 40, const [
        Color(0xF2A995DB),
        Color(0x7AA995DB),
        Color(0x00A995DB),
      ]);
  });
  c
    ..label(
      d.tr('In sync with', 'Selaras'),
      g.x + 25,
      g.y + 42,
      size: 12,
      color: _inkOnGlass,
    )
    ..label(
      d.tr('the beat', 'irama'),
      g.x + 25,
      g.y + 58,
      size: 12,
      color: _inkOnGlass,
    );
  final circle = Rect.fromCircle(center: orb, radius: 24);
  c.canvas
    ..drawOval(
      circle,
      Paint()
        ..shader = ui.Gradient.linear(
          circle.topLeft,
          circle.bottomRight,
          [_white(0.42), _white(0.10), _white(0.30)],
          const [0, 0.5, 1],
        ),
    )
    ..drawOval(circle, _line(_white(0.75), 1));
  c.label(
    d.sync,
    orb.dx,
    orb.dy + 5,
    font: 'Sora',
    size: 14,
    weight: 600,
    spacing: -0.5,
    align: 0.5,
    color: _inkOnGlass,
  );
}

/// The large panel: cadence at seven moments of the run, joined to one wave.
class _CadenceWave {
  _CadenceWave(this.d) : values = d.cadence(_count) {
    if (values.isEmpty) return;
    final highest = values.reduce(math.max);
    peak = values.indexOf(highest);
    base = values.reduce(math.min) ~/ 5 * 5;
    while (base + 3 * step < highest) {
      step += 5;
    }
  }

  static const _count = 7;
  static const _gap = 40.0;
  static const _bottom = 184.0;
  static const _height = 92.0;

  final ShareCardData d;
  final List<double> values;
  int peak = 0;

  /// Lowest number on the scale, and the distance to the next one.
  int base = 0;
  int step = 5;

  double _x(int i) => 46 + i * _gap;
  double _y(double spm) => _bottom - (spm - base) / (3 * step) * _height;

  /// Smooth line that never swings past the measured values.
  Path _curve() {
    final y = [for (final v in values) _y(v)];
    final slope = List<double>.filled(_count, 0);
    for (var i = 1; i < _count - 1; i++) {
      final before = y[i] - y[i - 1];
      final after = y[i + 1] - y[i];
      if (before * after > 0) {
        slope[i] = 2 * before * after / (before + after);
      }
    }
    final path = Path()
      ..moveTo(0, y.first)
      ..lineTo(_x(0), y.first);
    for (var i = 0; i < _count - 1; i++) {
      path.cubicTo(
        _x(i) + _gap / 3,
        y[i] + slope[i] / 3,
        _x(i + 1) - _gap / 3,
        y[i + 1] - slope[i + 1] / 3,
        _x(i + 1),
        y[i + 1],
      );
    }
    return path..lineTo(_wavePanel.width, y.last);
  }

  void paint(ShareCardCanvas c) {
    final curve = values.isEmpty ? null : _curve();
    c.auraGlass(_wavePanel, (rect) {
      c.canvas.drawRect(rect, Paint()..color = const Color(0x33191923));
      c
        ..glow(rect, const Offset(330, 150), 130, const [
          Color(0x6BFF765F),
          Color(0x36FF765F),
          Color(0x00FF765F),
        ])
        ..glow(rect, const Offset(20, 250), 150, const [
          Color(0x52A995DB),
          Color(0x29A995DB),
          Color(0x00A995DB),
        ]);
      if (curve != null) _paintGlow(c, rect, curve);
    });
    _paintHeader(c);
    _paintGrid(c);
    if (curve != null) _paintLine(c, curve);
    _paintMoments(c);
    c
      ..label(
        d.pack,
        _x(0) - 14.5,
        257,
        size: 11.5,
        maxWidth: 100,
        color: _mutedOnGlass,
      )
      ..label(
        d.duration,
        _x(3),
        257,
        font: 'Sora',
        size: 14,
        spacing: -0.2,
        align: 0.5,
        color: _inkOnGlass,
      )
      ..label(
        'stradio.app',
        _x(6) + 14.5,
        257,
        size: 11.5,
        align: 1,
        color: _mutedOnGlass,
      );
  }

  void _paintGlow(ShareCardCanvas c, Rect rect, Path curve) {
    final below = Path.from(curve)
      ..lineTo(rect.right, _bottom)
      ..lineTo(rect.left, _bottom)
      ..close();
    c.canvas
      ..save()
      ..clipPath(below);
    c.glow(rect, Offset(_x(peak) - 10, _y(values[peak]) + 18), 92, const [
      Color(0xD9EB5034),
      Color(0x73B53D28),
      Color(0x00B53D28),
    ]);
    c.canvas.restore();
  }

  void _paintHeader(ShareCardCanvas c) {
    c.label(
      _inMinutes
          ? d.tr('Cadence by minute', 'Kadensi per menit')
          : d.tr('Cadence by second', 'Kadensi per detik'),
      32,
      46,
      font: 'Sora',
      size: 19,
      spacing: -0.3,
      color: _inkOnGlass,
    );
    c.label(
      values.isEmpty
          ? d.tr('No steps recorded', 'Belum ada langkah')
          : '${d.tr('Lock zone', 'Zona lock')} ${d.zone} spm',
      32,
      65,
      size: 11.5,
      color: _mutedOnGlass,
    );
    c.box(
      268,
      24,
      48,
      48,
      radius: 24,
      color: _white(0.10),
      borderWidth: 0.8,
      borderColor: _white(0.40),
    );
    c.logo(271.5, 19.3, 41, 57.4);
  }

  void _paintGrid(ShareCardCanvas c) {
    final paint = _line(_white(0.22), 0.8)..strokeCap = StrokeCap.butt;
    for (var i = 0; i < _count; i++) {
      c.dashes(Offset(_x(i), 84), Offset(_x(i), _bottom), 1.6, 3, paint);
    }
    for (var i = 0; i < 4; i++) {
      final y = _bottom - i * _height / 3;
      c.dashes(Offset(_x(0), y), Offset(_x(6), y), 1.6, 3, paint);
      if (values.isEmpty) continue;
      c.label(
        '${base + i * step}',
        332,
        y + 3.8,
        size: 11,
        align: 1,
        color: _white(0.76),
      );
    }
  }

  void _paintLine(ShareCardCanvas c, Path curve) {
    final top = Offset(_x(peak), _y(values[peak]));
    c.canvas
      ..drawPath(
        curve,
        _line(const Color(0xFFFF765F), 2)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.6)
          ..shader = _sweep(const [
            Color(0x40FF765F),
            Color(0xE6FF765F),
            Color(0xE6FF765F),
            Color(0x99A995DB),
            Color(0x00A995DB),
          ]),
      )
      ..drawPath(
        curve,
        _line(_inkOnGlass, 1.8)
          ..shader = _sweep(const [
            Color(0x40FFC6BB),
            Color(0xFFFFC6BB),
            Color(0xFFFFE4DC),
            Color(0xFFC9BCEB),
            Color(0x00C9BCEB),
          ]),
      );
    c.dashes(
      top + const Offset(0, 15),
      Offset(top.dx, _bottom),
      2,
      2.4,
      _line(_white(0.85), 1)..strokeCap = StrokeCap.butt,
    );
    c.canvas
      ..drawCircle(top, 14, Paint()..color = const Color(0x6BFF765F))
      ..drawCircle(top, 14, _line(_white(0.5), 0.8))
      ..drawCircle(
        top,
        9,
        Paint()
          ..shader = ui.Gradient.radial(
            top,
            9,
            const [
              Colors.white,
              Colors.white,
              Color(0xE6FF765F),
              Color(0x00FF765F),
            ],
            const [0, 0.45, 0.55, 1],
          ),
      );
  }

  /// Fades out before the numbers of the scale begin.
  Shader _sweep(List<Color> colors) => ui.Gradient.linear(
    Offset.zero,
    Offset(_wavePanel.width, 0),
    colors,
    const [0, 0.2, 0.5, 0.8, 0.9],
  );

  bool get _inMinutes => d.seconds >= 60 * (_count - 1);

  /// The seven moments in minutes, or in seconds on a short run.
  void _paintMoments(ShareCardCanvas c) {
    final unit = _inMinutes ? 60 : 1;
    for (var i = 0; i < _count; i++) {
      final selected = i == peak && values.isNotEmpty;
      c.box(
        _x(i) - 14.5,
        198,
        29,
        29,
        radius: 14.5,
        color: selected ? Colors.white : _white(0.06),
        borderWidth: selected ? 0 : 0.8,
        borderColor: selected ? null : _white(0.32),
      );
      // Too short to tell the moments apart.
      if (d.seconds < _count - 1) continue;
      c.label(
        '${(i * d.seconds / (_count - 1) / unit).round()}',
        _x(i),
        216.6,
        size: 11.5,
        weight: selected ? 600 : 500,
        align: 0.5,
        color: selected ? StradioColors.midnight : _white(0.88),
      );
    }
  }
}

// --- Orbital Nexus ---

const _distancePane = ShareGlass.pane(0, 0, 346, 140, 30);
const _cadencePane = ShareGlass.pane(0, 150, 168, 163, 30);
const _syncPane = ShareGlass.pane(178, 150, 168, 163, 30);
const _pacePane = ShareGlass.pane(0, 323, 168, 163, 30);
const _rhythmPane = ShareGlass.pane(178, 323, 168, 163, 30);

/// Clear glass tiles with dotted numbers, and small scales with a coral
/// pointer.
final ShareCardScene orbitalNexusScene = ShareCardScene(
  width: 346,
  height: 486,
  layers: [
    ShareCardLayer(
      panes: const [
        _distancePane,
        _cadencePane,
        _syncPane,
        _pacePane,
        _rhythmPane,
      ],
      paint: (c, d) {
        _paintDistancePane(c, d);

        c.clearGlass(_cadencePane);
        _paneTitle(c, _cadencePane, d.tr('Cadence', 'Kadensi'));
        _dottedValue(c, _cadencePane, d.spm, 'spm');
        _paneNote(c, _cadencePane, d.tr('Average', 'Rata-rata'));

        _paintSyncPane(c, d);

        final best = d.bestPace;
        c.clearGlass(_pacePane);
        _paneTitle(c, _pacePane, 'Pace');
        _dottedValue(c, _pacePane, d.pace, '/km');
        _paneNote(
          c,
          _pacePane,
          best == null
              ? d.tr('Average', 'Rata-rata')
              : '${d.tr('Best', 'Terbaik')} $best',
        );

        _paintRhythmPane(c, d);
      },
    ),
  ],
);

void _paneTitle(ShareCardCanvas c, ShareGlass g, String value) => c.label(
  value,
  g.x + 18,
  g.y + 30,
  font: 'Sora',
  size: 14,
  spacing: -0.15,
  color: _inkOnGlass,
);

void _paneNote(
  ShareCardCanvas c,
  ShareGlass g,
  String value, {
  bool right = false,
  double? maxWidth,
}) => c.label(
  value,
  right ? g.x + g.width - 18 : g.x + 18,
  g.y + g.height - 18,
  size: 12,
  align: right ? 1 : 0,
  maxWidth: maxWidth,
  color: _mutedOnGlass,
);

const _dotPitch = 4.9;

/// Dotted number with its unit on the same baseline. Long numbers get smaller
/// dots.
void _dottedValue(ShareCardCanvas c, ShareGlass g, String value, String unit) {
  final room = g.width - 36 - c.textWidth(unit, 13, font: 'Sora') - 6;
  final columns = c.dotColumns(value);
  final pitch = math.min(_dotPitch, room / columns);
  final bottom = g.y + 58 + 7 * _dotPitch;
  c
    ..dots(value, g.x + 18, bottom - 7 * pitch, pitch)
    ..label(
      unit,
      g.x + 18 + columns * pitch + 6,
      bottom - 1,
      font: 'Sora',
      size: 13,
      color: _inkOnGlass,
    );
}

void _dottedPercent(ShareCardCanvas c, ShareGlass g, String value) {
  c
    ..dots(value, g.x + 18, g.y + 46, _dotPitch)
    ..label(
      '%',
      g.x + 18 + c.dotColumns(value) * _dotPitch + 5,
      g.y + 61,
      font: 'Sora',
      size: 17,
      color: _inkOnGlass,
    );
}

void _paintDistancePane(ShareCardCanvas c, ShareCardData d) {
  c.clearGlass(_distancePane);
  c.logo(9, 3.7, 31, 43.6);
  c.label(
    'Stradio',
    37,
    30,
    font: 'Sora',
    size: 14,
    weight: 600,
    spacing: -0.15,
    color: _inkOnGlass,
  );
  const pitch = 5.6;
  c
    ..dots(d.distance, 204 - c.dotColumns(d.distance) * pitch, 54, pitch)
    ..label('km', 211, 91.7, font: 'Sora', size: 15, color: _inkOnGlass);
  _paneNote(
    c,
    _distancePane,
    '${d.duration} ${d.tr('with', 'dengan')} ${d.pack}',
    maxWidth: 210,
  );

  // Cadence from start (top) to finish: the longer the line, the faster.
  const lines = 23;
  final values = d.cadence(lines);
  if (values.isEmpty) return;
  final low = values.reduce(math.min);
  final high = values.reduce(math.max);
  final peak = values.indexOf(high);
  for (var i = 0; i < lines; i++) {
    final level = high - low < 1 ? 0.5 : (values[i] - low) / (high - low);
    final half = 8 + 22 * math.pow(level, 1.5).toDouble();
    final y = 15.0 + i * 5;
    c.canvas.drawLine(
      Offset(278 - half, y),
      Offset(278 + half, y),
      i == peak
          ? _line(StradioColors.sonicCoral, 1.8)
          : _line(_white(0.3 + 0.5 * level), 1.1),
    );
  }
  c.pointer(Offset(316, 15.0 + peak * 5), AxisDirection.left);
}

void _paintSyncPane(ShareCardCanvas c, ShareCardData d) {
  const g = _syncPane;
  c.clearGlass(g);
  _paneTitle(c, g, d.tr('Beat sync', 'Selaras irama'));
  _dottedPercent(c, g, d.sync.replaceAll('%', ''));
  final start = Offset(g.x + 18, g.y + 114);
  const length = 132.0;
  final here = start + Offset(length * d.syncFraction, 0);
  c.canvas
    ..drawLine(
      start,
      start + const Offset(length, 0),
      _line(_white(0.3), 2.4),
    )
    ..drawLine(start, here, _line(_white(0.85), 2.4));
  c.pointer(here - const Offset(0, 4), AxisDirection.down);
  _paneNote(c, g, d.tr('Low', 'Rendah'));
  _paneNote(c, g, d.tr('High', 'Tinggi'), right: true);
}

void _paintRhythmPane(ShareCardCanvas c, ShareCardData d) {
  const g = _rhythmPane;
  // The right end of the scale, in percent.
  const widest = 20;
  const ticks = 23;
  final variation = d.variationPercent;
  c.clearGlass(g);
  _paneTitle(c, g, d.tr('Rhythm', 'Ritme'));
  _dottedPercent(c, g, variation == null ? '--' : '±$variation');
  final here = variation == null
      ? null
      : (math.min(variation, widest) / widest * (ticks - 1)).round();
  for (var i = 0; i < ticks; i++) {
    final x = g.x + 18 + i * 6;
    final distance = here == null ? ticks : (i - here).abs();
    c.canvas.drawLine(
      Offset(x, g.y + 94),
      Offset(x, g.y + 110),
      distance == 0
          ? _line(StradioColors.sonicCoral, 1.8)
          : _line(_white(distance == 1 ? 0.9 : 0.38), 1.1),
    );
  }
  if (here != null) {
    c.pointer(Offset(g.x + 18 + here * 6, g.y + 115.5), AxisDirection.up);
  }
  _paneNote(
    c,
    g,
    variation == null
        ? d.tr('Run too short', 'Lari terlalu singkat')
        : d.isSteady
        ? d.tr('Steady', 'Stabil')
        : d.tr('Changing', 'Berubah'),
  );
}

// --- Drawing ---

extension on ShareCardCanvas {
  RRect _shape(ShareGlass g) =>
      RRect.fromRectAndRadius(g.rect, Radius.circular(g.cornerRadius));

  /// Without a photo there is nothing to frost, so the glass is filled.
  void _fillWithoutPhoto(RRect shape) {
    if (hasBackdrop) return;
    canvas.drawRRect(shape, Paint()..color = const Color(0xE0232130));
  }

  /// Glass that glows along its edge and has no hard rim. [tint] colours the
  /// inside.
  void auraGlass(ShareGlass g, void Function(Rect rect) tint) {
    final shape = _shape(g);
    final rect = g.rect;
    _fillWithoutPhoto(shape);
    canvas
      ..save()
      ..clipRRect(shape);
    tint(rect);
    for (final (sigma, alpha) in [
      (math.min(18.0, g.height * 0.13), 0.70),
      (4.0, 0.45),
    ]) {
      canvas.drawPath(
        // Light from further away than this no longer reaches the glass, and a
        // larger blur takes much longer to draw.
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(rect.inflate(sigma * 3))
          ..addRRect(shape),
        Paint()
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma)
          ..shader = ui.Gradient.linear(
            rect.topCenter,
            rect.bottomCenter,
            [_white(alpha), _white(alpha * 0.62), _white(alpha)],
            const [0, 0.5, 1],
          ),
      );
    }
    canvas
      ..restore()
      ..drawRRect(shape.deflate(0.4), _line(_white(0.35), 0.8));
  }

  /// Clear glass with a hairline rim, lit from the top left.
  void clearGlass(ShareGlass g) {
    final shape = _shape(g);
    final rect = g.rect;
    Shader sweep(List<double> alphas, List<double> stops) => ui.Gradient.linear(
      rect.topLeft,
      rect.bottomRight,
      [for (final alpha in alphas) _white(alpha)],
      stops,
    );
    _fillWithoutPhoto(shape);
    canvas
      ..drawRRect(
        shape,
        Paint()..shader = sweep(const [0.10, 0, 0.05], const [0, 0.45, 1]),
      )
      ..drawRRect(
        shape.deflate(0.5),
        _line(_inkOnGlass, 1)
          ..shader = sweep(
            const [0.85, 0.30, 0.22, 0.75],
            const [0, 0.35, 0.65, 1],
          ),
      );
  }

  /// Round light inside [rect]: middle, half way and edge colour.
  void glow(Rect rect, Offset center, double radius, List<Color> colors) =>
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(center, radius, colors, const [
            0,
            0.5,
            1,
          ]),
      );

  void dashes(Offset from, Offset to, double dash, double gap, Paint paint) {
    final length = (to - from).distance;
    if (length <= 0) return;
    final direction = (to - from) / length;
    for (var at = 0.0; at < length; at += dash + gap) {
      canvas.drawLine(
        from + direction * at,
        from + direction * math.min(at + dash, length),
        paint,
      );
    }
  }

  /// Small coral triangle with its tip at [tip].
  void pointer(Offset tip, AxisDirection direction) {
    canvas
      ..save()
      ..translate(tip.dx, tip.dy)
      ..rotate(switch (direction) {
        AxisDirection.up => 0,
        AxisDirection.right => math.pi / 2,
        AxisDirection.down => math.pi,
        AxisDirection.left => -math.pi / 2,
      });
    final shape = Path()
      ..moveTo(0, 0)
      ..lineTo(-5, 8)
      ..lineTo(5, 8)
      ..close();
    canvas
      ..drawPath(shape, Paint()..color = StradioColors.sonicCoral)
      ..drawPath(shape, _line(StradioColors.sonicCoral, 1.6))
      ..restore();
  }

  double textWidth(String value, double size, {String font = 'Inter'}) {
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: font,
          fontSize: size,
          fontWeight: FontWeight.w500,
        ),
      ),
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  // --- Dotted numbers ---

  /// Width of [value] in dots, without a gap at the end.
  int dotColumns(String value) => [
    for (final digit in _dotted(value)) digit.first.length + 1,
  ].fold(-1, (sum, columns) => sum + columns);

  /// [value] as dots, seven rows high. [pitch] is the distance between dots.
  void dots(String value, double x, double y, double pitch) {
    final paint = Paint()..color = _inkOnGlass;
    final size = pitch * 0.74;
    var left = x;
    for (final digit in _dotted(value)) {
      for (var row = 0; row < digit.length; row++) {
        for (var column = 0; column < digit[row].length; column++) {
          if (digit[row][column] != '1') continue;
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(left + column * pitch, y + row * pitch, size, size),
              Radius.circular(pitch * 0.2),
            ),
            paint,
          );
        }
      }
      left += (digit.first.length + 1) * pitch;
    }
  }

  Iterable<List<String>> _dotted(String value) =>
      value.split('').map((sign) => _dotSigns[sign] ?? _dotSigns['-']!);
}

const Map<String, List<String>> _dotSigns = {
  '0': ['01110', '10001', '10001', '10001', '10001', '10001', '01110'],
  '1': ['00100', '01100', '00100', '00100', '00100', '00100', '01110'],
  '2': ['01110', '10001', '00001', '00110', '01000', '10000', '11111'],
  '3': ['11110', '00001', '00001', '01110', '00001', '00001', '11110'],
  '4': ['00010', '00110', '01010', '10010', '11111', '00010', '00010'],
  '5': ['11111', '10000', '11110', '00001', '00001', '10001', '01110'],
  '6': ['01110', '10000', '10000', '11110', '10001', '10001', '01110'],
  '7': ['11111', '00001', '00010', '00100', '00100', '01000', '01000'],
  '8': ['01110', '10001', '10001', '01110', '10001', '10001', '01110'],
  '9': ['01110', '10001', '10001', '01111', '00001', '00001', '01110'],
  '.': ['0', '0', '0', '0', '0', '0', '1'],
  ':': ['0', '0', '1', '0', '1', '0', '0'],
  '-': ['000', '000', '000', '111', '000', '000', '000'],
  '±': ['00100', '00100', '11111', '00100', '00100', '00000', '11111'],
};
