import 'package:flutter/material.dart';

import 'share_card_canvas.dart';
import 'share_card_graphics.dart';
import 'share_card_view.dart';

// Cadence Summary page. The layout was measured from card 11 of
// `docs/mockups/daylight-minimal-screens.html`; the graphics in the tiles are
// drawn with `ShareCardGraphics`.

final ShareCardScene cadenceSummaryScene = ShareCardScene(
  width: 390,
  height: 822,
  bleed: 0,
  layers: [
    ShareCardLayer(
      paint: (c, d) {
        // Page background comes from the Scaffold.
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
          stroke: Color(0x46FF765F),
          strokeWidth: 5.35,
          round: true,
        );
        c.path(
          'M-16.25 849.07C89.38 880.36 170.62 800.18 255.94 845.16C320.94 878.4 357.5 825.6 410.31 845.16',
          stroke: Color(0x4CA995DB),
          strokeWidth: 4.46,
          round: true,
        );
        c.unclip();
        c.path(
          'M29.83 43L29.83 33L31.5 33L31.5 43ZM33.17 46.33L33.17 29.67L34.83 29.67L34.83 46.33ZM26.5 39.67L26.5 36.33L28.17 36.33L28.17 39.67ZM36.5 43L36.5 33L38.17 33L38.17 43ZM39.83 39.67L39.83 36.33L41.5 36.33L41.5 39.67Z',
          fill: Color(0xFF191923),
        );
        c.text(
          'Stradio',
          52,
          47,
          font: 'Sora',
          size: 28,
          weight: 600,
          color: Color(0xFF191923),
          spacing: -0.7,
          width: 101.78,
        );
        c.pill(
          d.time.toUpperCase(),
          366,
          25,
          align: 1,
          height: 26,
          spacing: 0.55,
          dark: false,
          mark: (x, y) => c.dot(x, y, 3, cardCoral),
        );
        c.text(
          d.tr('Cadence', 'Kadens'),
          24,
          101,
          font: 'Sora',
          size: 28,
          weight: 600,
          color: Color(0xFF191923),
          spacing: -0.56,
          width: 124.44,
        );
        c.text(
          'Flow',
          24,
          129,
          font: 'Sora',
          size: 28,
          weight: 500,
          color: Color(0xFF625D72),
          spacing: -0.56,
          width: 65.03,
        );
        c.tile(229.48, 76, 136.52, 34, 17, dark: false);
        c.path(
          'M249.48 97.67Q248.78 97.11 247.96 96.81Q247.15 96.5 246.27 96.5Q245.66 96.5 245.07 96.66Q244.48 96.82 243.94 97.11Q243.63 97.27 243.35 97.1Q243.06 96.92 243.06 96.59L243.06 89.56Q243.06 89.4 243.14 89.25Q243.22 89.11 243.38 89.03Q244.05 88.68 244.78 88.51Q245.51 88.33 246.27 88.33Q247.12 88.33 247.93 88.55Q248.74 88.77 249.48 89.21L249.48 96.27Q250.22 95.8 251.04 95.57Q251.86 95.33 252.69 95.33Q253.21 95.33 253.72 95.42Q254.22 95.51 254.73 95.68Q254.73 95.68 254.73 95.68Q254.73 95.68 254.73 95.68L254.73 88.68Q254.95 88.76 255.16 88.84Q255.37 88.92 255.58 89.03Q255.74 89.11 255.82 89.25Q255.9 89.4 255.9 89.56L255.9 96.59Q255.9 96.92 255.61 97.1Q255.33 97.27 255.02 97.11Q254.48 96.82 253.89 96.66Q253.3 96.5 252.69 96.5Q251.81 96.5 251 96.81Q250.18 97.11 249.48 97.67ZM250.65 94.75L250.65 89.21L253.56 86.29L253.56 92.12ZM248.31 95.7L248.31 89.92Q247.83 89.72 247.31 89.61Q246.8 89.5 246.27 89.5Q245.73 89.5 245.22 89.6Q244.71 89.7 244.23 89.91Q244.23 89.91 244.23 89.91Q244.23 89.91 244.23 89.91L244.23 95.7Q244.23 95.7 244.23 95.7Q244.23 95.7 244.23 95.7Q244.74 95.51 245.24 95.42Q245.75 95.33 246.27 95.33Q246.8 95.33 247.3 95.42Q247.8 95.51 248.31 95.7ZM248.31 95.7Q248.31 95.7 248.31 95.7Q248.31 95.7 248.31 95.7Q248.31 95.7 248.31 95.7Q248.31 95.7 248.31 95.7Q248.31 95.7 248.31 95.7Q248.31 95.7 248.31 95.7L248.31 89.92Q248.31 89.92 248.31 89.92Q248.31 89.92 248.31 89.92Q248.31 89.92 248.31 89.92Q248.31 89.92 248.31 89.92Q248.31 89.92 248.31 89.92Q248.31 89.92 248.31 89.92Z',
          fill: Color(0xFF625D72),
        );
        c.text(
          d.tr('STORY EXPORT', 'EKSPOR STORY'),
          262.5,
          97,
          font: 'Inter',
          size: 11,
          weight: 500,
          color: Color(0xFF191923),
          spacing: 0.55,
          width: 90.5,
        );
        c.dot(28, 153.5, 3.6, cardCoral);
        c.text(
          d.grooveLine,
          40,
          158,
          font: 'Inter',
          size: 13,
          weight: 400,
          color: Color(0xFF625D72),
          width: 204.22,
        );
        c.text(
          d.spm,
          162.12,
          206,
          font: 'Sora',
          size: 36,
          weight: 600,
          color: Color(0xFF191923),
          spacing: -0.9,
          tabular: true,
          align: 0.5,
          width: 70.31,
        );
        c.text(
          'spm',
          203.28,
          206,
          font: 'Sora',
          size: 28,
          weight: 400,
          color: Color(0xFF625D72),
          spacing: -0.56,
          width: 59.74,
          follow: true,
        );
        c.text(
          d.tr('Average Stride Rhythm', 'Rata-rata ritme langkah'),
          195,
          228,
          font: 'Inter',
          size: 12,
          weight: 500,
          color: Color(0xFF625D72),
          align: 0.5,
          width: 131.62,
        );
        _paintChartTile(c, d);
        _paintTempoTile(c, d);
        _paintRefractionTile(c, d);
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
        c.box(
          24,
          742,
          342,
          56,
          radius: 28,
          gradient: const ShareGradient.linear(
            0,
            0,
            342,
            56,
            [Color(0xFF302E45), Color(0xFF191923), Color(0xFF211D35)],
            [0, 0.55, 1],
          ),
          shadows: const [ShareShadow(Color(0x6617122B), 0, 12, 24, -6)],
        );
        c.tile(24, 742, 342, 56, 28, dark: true);
        c.text(
          d.tr('New run', 'Lari baru'),
          56,
          775,
          font: 'Inter',
          size: 15,
          weight: 500,
          color: Color(0xFFF5F0E8),
          width: 60.2,
        );
        c.box(304, 751, 38, 38, radius: 19, color: const Color(0xFFFFFDFA));
        c.path(
          'M325.78 770.67L317.67 770.67L317.67 769.33L325.78 769.33L322.05 765.6L323 764.67L328.33 770L323 775.33L322.05 774.4Z',
          fill: Color(0xFF191923),
        );
      },
    ),
  ],
);

void _caps(
  ShareCardCanvas c,
  String value,
  double x,
  double baseline, {
  double align = 0,
  double size = 10,
}) => c.label(
  value,
  x,
  baseline,
  size: size,
  weight: 600,
  spacing: 0.6,
  align: align,
  color: cardMuted,
);

void _paintChartTile(ShareCardCanvas c, ShareCardData d) {
  c.tile(24, 252, 342, 189, 30, dark: false);
  c.cadenceChart(
    d,
    count: 12,
    left: 50,
    right: 340,
    top: 288,
    bottom: 394,
    barWidth: 10,
    dark: false,
  );
  c.label('min. ${d.minimum}', 46, 424, size: 11, color: cardMuted);
  c.label(
    '${d.tr('Lock zone', 'Zona lock')} ${d.zone} spm',
    195,
    424,
    size: 11,
    weight: 600,
    align: 0.5,
    color: const Color(0xFFB53D28),
  );
  c.label(
    '${d.tr('max.', 'maks.')} ${d.peak}',
    344,
    424,
    size: 11,
    align: 1,
    color: cardMuted,
  );
}

void _paintTempoTile(ShareCardCanvas c, ShareCardData d) {
  c.tile(24, 453, 164, 269, 30, dark: false);
  _caps(c, 'TEMPO', 42, 482);
  if (d.variation.isNotEmpty) {
    c.pill(
      // The Indonesian word is too long to share the line with the number.
      d.tr('${d.stability} ${d.variation}', d.variation).trim(),
      172,
      468,
      align: 1,
      height: 21,
      size: 9,
      dark: false,
      color: const Color(0xFF6A55AE),
    );
  }
  final rows = [
    (d.tr('Duration', 'Durasi'), d.duration, '', cardCoral),
    (d.tr('Distance', 'Jarak'), d.distance, 'km', cardViolet),
    ('Pace', d.pace, '/km', cardPlum),
  ];
  for (var i = 0; i < rows.length; i++) {
    final (name, value, unit, color) = rows[i];
    final y = 504.0 + i * 51;
    c.box(42, y, 3, 34, radius: 1.5, color: color);
    c.label(name, 54, y + 9, size: 11, color: cardMuted);
    c.metric(
      value,
      unit,
      54,
      y + 32,
      size: 21,
      unitSize: 11.5,
      color: cardInk,
      unitColor: cardMuted,
    );
    if (i > 0) c.rule(42, y - 9, 128, dark: false);
  }
  c.rule(42, 655, 128, dark: false);
  _caps(c, d.tr('CONSISTENCY', 'KONSISTENSI'), 42, 679, size: 9.5);
  c.label(
    d.consistency,
    170,
    679.5,
    size: 13,
    weight: 600,
    align: 1,
    color: cardInk,
  );
  c.miniBar(42, 692, 128, d.consistencyFraction, dark: false);
}

void _paintRefractionTile(ShareCardCanvas c, ShareCardData d) {
  c.tile(202, 453, 164, 269, 30, dark: false);
  _caps(c, 'HARMONIC REFRACTION', 284, 482, align: 0.5, size: 9);
  c.progressRing(
    284,
    572,
    radius: 57,
    width: 4,
    tickRadius: 64,
    tickLength: 5,
    ticks: 60,
    progress: d.syncFraction,
    dark: false,
  );
  c.glassSphere(284, 572, 48);
  c.label(
    'SYNC',
    284,
    557,
    size: 8.5,
    weight: 600,
    spacing: 1.2,
    align: 0.5,
    color: const Color(0xE6FFFFFF),
  );
  c.metric(
    d.sync,
    '',
    284,
    581,
    align: 0.5,
    size: 23,
    weight: 700,
    color: Colors.white,
    unitColor: Colors.white,
  );
  c.label(
    'Groove',
    284,
    596,
    size: 10,
    align: 0.5,
    color: const Color(0xE6FFFFFF),
  );
  c.rule(220, 655, 128, dark: false);
  final rows = [
    (d.tr('STEPS', 'LANGKAH'), d.steps),
    (d.tr('STRIDE', 'PANJANG'), '${d.stride} m'),
  ];
  for (var i = 0; i < rows.length; i++) {
    final (name, value) = rows[i];
    final y = 678.0 + i * 20;
    _caps(c, name, 220, y, size: 9.5);
    c.label(
      value,
      348,
      y + 0.5,
      size: 13,
      weight: 600,
      align: 1,
      color: cardInk,
    );
  }
}
