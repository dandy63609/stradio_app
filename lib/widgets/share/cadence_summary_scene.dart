import 'package:flutter/material.dart';

import 'share_card_canvas.dart';
import 'share_card_graphics.dart';
import 'share_card_view.dart';

// Cadence Summary page. The graphics are drawn with `ShareCardGraphics`.
//
// Only five text sizes, so the cadence stays the one loud thing on the page.
// Sora is for numbers and the name, Inter for everything else, and nothing is
// smaller than [_small].
const double _hero = 72;
const double _number = 26;
const double _accent = 20;
const double _title = 15;
const double _small = 13;

/// Tappable areas of the page.
const Rect summaryShareButton = Rect.fromLTWH(20, 664, 350, 52);
const Rect summaryDistance = Rect.fromLTWH(20, 194, 116, 82);
const Rect summaryNewRunButton = Rect.fromLTWH(20, 732, 350, 56);

final ShareCardScene cadenceSummaryScene = _page(ChartPart.all);

/// The page without the cadence, the bars and the filled ring, which
/// [paintSummaryReveal] draws on top while they appear.
final ShareCardScene cadenceSummaryStillScene = _page(ChartPart.still);

ShareCardScene _page(ChartPart part) => ShareCardScene(
  width: 390,
  height: 822,
  bleed: 0,
  layers: [
    ShareCardLayer(
      paint: (c, d) {
        // Page background comes from the Scaffold.
        _paintRibbons(c);
        _paintHeader(c, d);
        if (part == ChartPart.all) _paintCadence(c, d);
        _paintMetrics(c, d);
        _paintChart(c, d);
        _paintBars(c, d, part: part);
        _paintSync(c, d, filled: part == ChartPart.all);
        _paintButtons(c, d);
      },
    ),
  ],
);

/// How long the page takes to appear.
const Duration summaryRevealTime = Duration(milliseconds: 1100);

/// The moving part of the page at [t], from 0 to 1. At 1 it looks the same as
/// in [cadenceSummaryScene].
void paintSummaryReveal(ShareCardCanvas c, ShareCardData d, double t) {
  final ms = t * summaryRevealTime.inMilliseconds;
  _paintCadence(c, d, rolled: (ms / 940).clamp(0.0, 1.0));
  _paintBars(c, d, part: ChartPart.moving, drawn: t);
  _paintRing(
    c,
    d,
    groove: false,
    filled: Curves.easeOutQuart.transform(((ms - 300) / 800).clamp(0.0, 1.0)),
  );
}

void _paintRibbons(ShareCardCanvas c) {
  c.clip(0, 576, 390, 320, 0);
  c.box(
    0,
    576,
    390,
    320,
    gradient: const ShareGradient.radial(
      195,
      384,
      430.68,
      [Color(0x1FFF765F), Color(0x14A995DB), Color(0x00F5F0E8)],
      [0, 0.45, 0.7],
    ),
  );
  c.path(
    'M-16.25 829.51C77.19 784.53 150.31 870.58 235.62 815.82C296.56 774.76 345.31 829.51 410.31 802.14',
    stroke: const Color(0x46FF765F),
    strokeWidth: 5.35,
    round: true,
  );
  c.path(
    'M-16.25 849.07C89.38 880.36 170.62 800.18 255.94 845.16C320.94 878.4 357.5 825.6 410.31 845.16',
    stroke: const Color(0x4CA995DB),
    strokeWidth: 4.46,
    round: true,
  );
  c.unclip();
}

void _paintHeader(ShareCardCanvas c, ShareCardData d) {
  c.logo(12.5, 9.8, 40, 56.4);
  c.label(
    'Stradio',
    50,
    45,
    font: 'Sora',
    size: _accent,
    weight: 600,
    spacing: -0.2,
    color: cardInk,
  );
  c.label(d.time, 366, 43, size: _small, align: 1, color: cardMuted);
  c.label(
    d.tr('Average cadence', 'Rata-rata kadensi'),
    195,
    170,
    size: _small,
    align: 0.5,
    color: cardMuted,
  );
}

void _paintCadence(ShareCardCanvas c, ShareCardData d, {double rolled = 1}) {
  c.metric(
    d.spm,
    'spm',
    195,
    142,
    size: _hero,
    weight: 500,
    unitSize: _title,
    gap: 8,
    align: 0.5,
    color: cardInk,
    unitColor: cardMuted,
    rolled: rolled,
  );
}

/// Same bar as on the Active Run screen.
void _paintMetrics(ShareCardCanvas c, ShareCardData d) {
  c.tile(20, 194, 350, 82, 24, dark: false);
  final metrics = [
    (d.tr('Distance', 'Jarak'), d.distance, 'km'),
    (d.tr('Duration', 'Durasi'), d.duration, ''),
    ('Pace', d.pace, '/km'),
  ];
  const third = 350 / 3;
  for (var i = 0; i < metrics.length; i++) {
    final (name, value, unit) = metrics[i];
    final x = 20 + third * (i + 0.5);
    c.label(name, x, 222, size: _small, align: 0.5, color: cardMuted);
    c.metric(
      value,
      unit,
      x,
      255,
      size: _number,
      unitSize: _small,
      align: 0.5,
      maxWidth: third - 14,
      color: cardInk,
      unitColor: cardMuted,
    );
    if (i > 0) {
      c.box(
        20 + third * i - 2,
        233,
        4,
        4,
        radius: 2,
        color: const Color(0xFFDFD9CE),
      );
    }
  }
}

void _paintChart(ShareCardCanvas c, ShareCardData d) {
  c.tile(20, 292, 350, 220, 24, dark: false);
  c.label(
    d.tr('Cadence over the run', 'Kadensi selama lari'),
    40,
    322,
    size: _title,
    weight: 600,
    color: cardInk,
  );
  if (d.zone != '--') {
    c.label(
      '${d.tr('Lock zone', 'Zona lock')} ${d.zone}',
      350,
      322,
      size: _small,
      align: 1,
      color: const Color(0xFFB53D28),
    );
  }
  c.label(d.tr('Start', 'Mulai'), 40, 494, size: _small, color: cardMuted);
  c.label(
    d.tr('Finish', 'Selesai'),
    350,
    494,
    size: _small,
    align: 1,
    color: cardMuted,
  );
}

void _paintBars(
  ShareCardCanvas c,
  ShareCardData d, {
  required ChartPart part,
  double drawn = 1,
}) => c.cadenceChart(
  d,
  count: 12,
  left: 44,
  right: 346,
  top: 346,
  bottom: 470,
  barWidth: 10,
  labelSize: _small,
  part: part,
  drawn: drawn,
);

void _paintRing(
  ShareCardCanvas c,
  ShareCardData d, {
  required double filled,
  bool groove = true,
}) => c.progressRing(
  82,
  588,
  radius: 43,
  width: 4,
  progress: d.syncFraction * filled,
  groove: groove,
);

void _paintSync(ShareCardCanvas c, ShareCardData d, {required bool filled}) {
  c.tile(20, 528, 350, 120, 24, dark: false);
  _paintRing(c, d, filled: filled ? 1 : 0);
  c.glassSphere(82, 588, 36);
  c.metric(
    d.sync,
    '',
    82,
    595,
    size: _accent,
    weight: 700,
    align: 0.5,
    color: Colors.white,
    unitColor: Colors.white,
  );
  c.label(
    d.tr('In sync with the beat', 'Selaras dengan irama'),
    146,
    574,
    size: _title,
    weight: 600,
    maxWidth: 208,
    color: cardInk,
  );
  c.label(
    d.rhythmLine,
    146,
    595,
    size: _small,
    weight: 400,
    maxWidth: 208,
    color: cardMuted,
  );
  c.label(
    d.stepsLine,
    146,
    615,
    size: _small,
    weight: 400,
    maxWidth: 208,
    color: cardMuted,
  );
}

void _paintButtons(ShareCardCanvas c, ShareCardData d) {
  // Lets the background end softly on phones taller than the page.
  c.box(
    0,
    782,
    390,
    40,
    gradient: const ShareGradient.linear(
      0,
      0,
      0,
      40,
      [Color(0x00F5F0E8), Color(0xFFF5F0E8)],
      [0, 0.9],
    ),
  );
  final share = summaryShareButton;
  c.box(
    share.left,
    share.top,
    share.width,
    share.height,
    radius: share.height / 2,
    color: const Color(0xFFFAF7F2),
    borderWidth: 1,
    borderColor: const Color(0xFFDFD9CE),
  );
  c.label(
    d.tr('Share this run', 'Bagikan lari ini'),
    share.center.dx,
    share.center.dy + 5.5,
    size: _title,
    align: 0.5,
    color: cardInk,
  );

  final start = summaryNewRunButton;
  c.box(
    start.left,
    start.top,
    start.width,
    start.height,
    radius: start.height / 2,
    gradient: const ShareGradient.linear(
      0,
      0,
      350,
      56,
      [Color(0xFF302E45), Color(0xFF191923), Color(0xFF211D35)],
      [0, 0.55, 1],
    ),
    shadows: const [ShareShadow(Color(0x6617122B), 0, 12, 24, -6)],
  );
  c.tile(
    start.left,
    start.top,
    start.width,
    start.height,
    start.height / 2,
    dark: true,
  );
  c.label(
    d.tr('New run', 'Lari baru'),
    start.left + 32,
    start.center.dy + 5.5,
    size: _title,
    color: const Color(0xFFF5F0E8),
  );
  c.box(308, 741, 38, 38, radius: 19, color: const Color(0xFFFFFDFA));
  c.path(
    'M321.5 760L332.5 760M327.6 755L332.5 760L327.6 765',
    stroke: cardInk,
    strokeWidth: 1.4,
    round: true,
  );
}
