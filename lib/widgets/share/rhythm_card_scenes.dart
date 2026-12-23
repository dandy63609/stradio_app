import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'share_card_canvas.dart';
import 'share_card_view.dart';
import 'share_template_models.dart';

// The three compact report cards of the Share Run Rhythm sheet, measured from
// card 12 of `docs/mockups/stitch-liquid-glass-preview.html`. The larger story
// stickers live in `share_card_scenes.dart`.

ShareCardScene rhythmCardScene(StickerTemplateId id) => switch (id) {
  StickerTemplateId.auraWave => auraRhythmCard,
  StickerTemplateId.sonicDial => sonicDialRhythmCard,
  StickerTemplateId.minimalStride => minimalStrideRhythmCard,
};

/// Aura Wave card of the share sheet.
final ShareCardScene auraRhythmCard = ShareCardScene(
  width: 248,
  height: 354,
  bleed: 12,
  layers: [
    ShareCardLayer(
      paint: (c, d) {
        c.box(
          0,
          0,
          248,
          354,
          radius: 32,
          color: const Color(0xFFFAF7F2),
          borderWidth: 1,
          borderColor: const Color(0xFFDFD9CE),
        );
        c.clip(1, 1, 246, 352, 31);
        c.ribbon(151.2, 361, 103.8, 0.9);
        c.unclip();
        c.logo(17, 17, 20, 28);
        c.text(
          'Stradio',
          45,
          35.76,
          font: 'Sora',
          size: 14,
          weight: 600,
          color: const Color(0xFF191923),
          width: 50.89,
          spacing: -0.35,
        );
        c.box(
          140.36,
          22.25,
          90.64,
          17.5,
          radius: 8.75,
          color: const Color(0xFFEAE4DC),
        );
        c.text(
          d.time.toUpperCase(),
          185.68,
          34.27,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: const Color(0xFF625D72),
          width: 74.64,
          spacing: 0.45,
          align: 0.5,
          maxWidth: 78,
        );
        c.text(
          d.spm,
          17,
          131.16,
          font: 'Sora',
          size: 24,
          weight: 700,
          color: const Color(0xFF191923),
          width: 40.42,
          spacing: -0.6,
          tabular: true,
        );
        c.text(
          'spm',
          63.42,
          130.37,
          font: 'Inter',
          size: 12,
          weight: 500,
          color: const Color(0xFF625D72),
          width: 23.05,
          follow: true,
        );
        c.text(
          d.tr('Average Stride Rhythm', 'Rata-rata ritme langkah'),
          17,
          151.25,
          font: 'Inter',
          size: 11,
          weight: 400,
          color: const Color(0xFF625D72),
          width: 214,
        );
        c.box(
          17,
          217.5,
          214,
          40,
          radius: 6,
          color: const Color(0xCCEAE4DC),
          borderWidth: 1,
          borderColor: const Color(0x99DFD9CE),
        );
        final bars = d.bars(10);
        for (var i = 0; i < bars.length; i++) {
          final h = 12 + 18 * bars[i].level;
          c.box(
            24 + i * 21.78,
            252.5 - h,
            4,
            h,
            radius: 2,
            color: summaryBarColor(bars[i].rank),
          );
        }
        c.box(17, 311.5, 214, 1, color: const Color(0xFFDFD9CE));
        c.text(
          '${d.distance} km • ${d.duration} • ${d.pace} /km',
          17,
          332.75,
          font: 'Inter',
          size: 11,
          weight: 500,
          color: const Color(0xFF191923),
          width: 130.64,
          maxWidth: 131,
        );
        c.trailingBadge('${d.sync} Groove', 231, 332.39);
      },
    ),
  ],
);

/// Sonic Dial card of the share sheet.
final ShareCardScene sonicDialRhythmCard = ShareCardScene(
  width: 248,
  height: 354,
  bleed: 12,
  layers: [
    ShareCardLayer(
      paint: (c, d) {
        c.box(
          0,
          0,
          248,
          354,
          radius: 16,
          color: const Color(0xFF13131C),
          borderWidth: 1,
          borderColor: const Color(0x1AFFFFFF),
          shadows: const [
            ShareShadow(Color(0x1A000000), 0, 4, 6, -1),
            ShareShadow(Color(0x1A000000), 0, 2, 4, -2),
          ],
        );
        c.icon(Icons.graphic_eq_rounded, 17, 17, 24, const Color(0xFFFF765F));
        c.text(
          'Stradio',
          49,
          33.76,
          font: 'Sora',
          size: 14,
          weight: 600,
          color: const Color(0xFFFFFFFF),
          width: 50.89,
          spacing: -0.35,
        );
        c.box(
          140.36,
          20.25,
          90.64,
          17.5,
          radius: 8.75,
          color: const Color(0x1AFFFFFF),
        );
        c.box(147.36, 26, 6, 6, radius: 3, color: const Color(0xFFFF765F));
        c.text(
          d.time.toUpperCase(),
          223,
          32.27,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: const Color(0xB3FFFFFF),
          width: 73,
          spacing: 0.45,
          align: 1,
          maxWidth: 66,
        );
        c.box(
          75.53,
          53,
          96.94,
          30,
          radius: 15,
          color: const Color(0x0DFFFFFF),
          borderWidth: 1,
          borderColor: const Color(0x1AFFFFFF),
        );
        c.icon(Icons.album_outlined, 86.53, 56, 24, const Color(0xFFA995DB));
        c.text(
          'Sonic Dial',
          116.53,
          71.64,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: const Color(0xCCFFFFFF),
          width: 44.94,
          maxWidth: 52,
        );
        const ring =
            'M124 107.96C149.98 107.96 171.04 129.02 171.04 155C171.04 180.98 149.98 202.04 124 202.04C98.02 202.04 76.96 180.98 76.96 155C76.96 129.02 98.02 107.96 124 107.96Z';
        c.path(ring, stroke: const Color(0x14FFFFFF), strokeWidth: 6.72);
        if (d.syncFraction > 0) {
          c.path(
            ring,
            strokeGradient: const ShareGradient.linear(
              76.96,
              202.04,
              171.04,
              107.96,
              [Color(0xFFFF765F), Color(0xFFA995DB), Color(0xFF46509E)],
              [0, 0.5, 1],
            ),
            strokeWidth: 6.72,
            round: true,
            dash: [295.56 * d.syncFraction, 296],
          );
        }
        c.text(
          d.tr('CADENCE', 'KADENS'),
          123.99,
          137.16,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: const Color(0x80FFFFFF),
          width: 44.08,
          spacing: 0.8,
          align: 0.5,
        );
        c.text(
          d.spm,
          124,
          162.41,
          font: 'Sora',
          size: 24,
          weight: 700,
          color: const Color(0xFFFFFFFF),
          width: 46.88,
          spacing: -0.6,
          align: 0.5,
          tabular: true,
        );
        c.text(
          'SPM',
          123.99,
          178.27,
          font: 'Inter',
          size: 9,
          weight: 500,
          color: const Color(0x99FFFFFF),
          width: 18.48,
          align: 0.5,
        );
        c.text(
          d.tr('LOCKED CADENCE', 'KADENS RATA-RATA'),
          123.99,
          225.02,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: const Color(0x66FFFFFF),
          width: 88.36,
          spacing: 0.45,
          align: 0.5,
        );
        c.box(
          45.88,
          242.5,
          156.23,
          21,
          radius: 10.5,
          color: const Color(0x0DFFFFFF),
          borderWidth: 1,
          borderColor: const Color(0x1AFFFFFF),
        );
        c.box(56.88, 250, 6, 6, radius: 3, color: const Color(0xFFA995DB));
        c.text(
          '${d.sync} ${d.tr('Harmonic Groove Sync', 'Selaras Ritme')}',
          68.88,
          256.64,
          font: 'Inter',
          size: 10,
          weight: 400,
          color: const Color(0xE6FFFFFF),
          width: 122.23,
          maxWidth: 124,
        );
        const mini = [
          Color(0x33FFFFFF),
          Color(0xFF46509E),
          Color(0xFFA995DB),
          Color(0xFFFF765F),
        ];
        final bars = d.bars(7);
        for (var i = 0; i < bars.length; i++) {
          final h = 6 + 10 * bars[i].level;
          c.box(
            98.0 + i * 8,
            283.5 - h / 2,
            4,
            h,
            radius: 2,
            color: mini[(bars[i].rank * 3).round()],
          );
        }
        c.box(17, 297.5, 214, 1, color: const Color(0x1AFFFFFF));
        c.text(
          d.tr('DISTANCE', 'JARAK'),
          50,
          316.52,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: const Color(0x80FFFFFF),
          width: 66,
          spacing: 0.45,
          align: 0.5,
        );
        c.valueWithUnit(
          d.distance,
          'km',
          50,
          332.37,
          size: 12,
          unitSize: 9,
          spacing: -0.3,
        );
        c.text(
          d.tr('DURATION', 'DURASI'),
          124,
          316.52,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: const Color(0x80FFFFFF),
          width: 66,
          spacing: 0.45,
          align: 0.5,
        );
        c.text(
          d.duration,
          124,
          332.37,
          font: 'Inter',
          size: 12,
          weight: 600,
          color: const Color(0xFFFFFFFF),
          width: 66,
          spacing: -0.3,
          align: 0.5,
        );
        c.text(
          'PACE',
          198,
          316.52,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: const Color(0x80FFFFFF),
          width: 66,
          spacing: 0.45,
          align: 0.5,
        );
        c.valueWithUnit(
          d.pace,
          '/km',
          198,
          332.37,
          size: 12,
          unitSize: 9,
          spacing: -0.3,
        );
      },
    ),
  ],
);

/// Minimal Stride card of the share sheet.
final ShareCardScene minimalStrideRhythmCard = ShareCardScene(
  width: 248,
  height: 354,
  bleed: 12,
  layers: [
    ShareCardLayer(
      paint: (c, d) {
        c.box(
          0,
          0,
          248,
          354,
          radius: 16,
          color: const Color(0xFF13131C),
          borderWidth: 1,
          borderColor: const Color(0x1AFFFFFF),
          shadows: const [
            ShareShadow(Color(0x1A000000), 0, 4, 6, -1),
            ShareShadow(Color(0x1A000000), 0, 2, 4, -2),
          ],
        );
        c.logo(17, 17, 16, 24);
        c.text(
          'Stradio',
          41,
          33.76,
          font: 'Sora',
          size: 14,
          weight: 600,
          color: const Color(0xFFFFFFFF),
          width: 50.89,
          spacing: -0.35,
        );
        c.box(
          128.36,
          20.25,
          102.64,
          17.5,
          radius: 8.75,
          color: const Color(0x1AFFFFFF),
        );
        c.box(136.36, 26, 6, 6, radius: 3, color: const Color(0xFFFF765F));
        c.text(
          d.time.toUpperCase(),
          223,
          32.27,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: const Color(0xB3FFFFFF),
          width: 74.64,
          spacing: 0.45,
          align: 1,
          maxWidth: 76,
        );
        c.box(
          44.23,
          59.3,
          159.53,
          30,
          radius: 15,
          color: const Color(0x0DFFFFFF),
          borderWidth: 1,
          borderColor: const Color(0x1AFFFFFF),
        );
        c.path(
          'M76.13 80.62C72.86 83.18 68.26 83.42 64.72 81.21C61.18 79 59.46 74.73 60.44 70.67C61.42 66.61 64.89 63.65 69.05 63.33C73.21 63.01 77.09 65.4 78.68 69.26C79.29 70.74 79.53 71.9 79.4 73.5',
          stroke: const Color(0xFFFF765F),
          strokeWidth: 2,
          round: true,
        );
        c.path(
          'M69.73 67.8L69.73 73.3L73.6 77.1',
          stroke: const Color(0xFFFF765F),
          strokeWidth: 2,
        );
        c.box(
          76.9,
          76.2,
          2.2,
          2.2,
          radius: 1.1,
          color: const Color(0xFFFF765F),
        );
        c.text(
          d.tr('Minimal Stride Cadence', 'Kadens Minimal Stride'),
          85.23,
          77.94,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: const Color(0xCCFFFFFF),
          width: 107.53,
          maxWidth: 112,
        );
        c.text(
          d.spm,
          79.38,
          134.79,
          font: 'Sora',
          size: 30,
          weight: 700,
          color: const Color(0xFFFFFFFF),
          width: 58.59,
          spacing: -0.75,
          tabular: true,
        );
        c.text(
          'SPM',
          143.97,
          133.96,
          font: 'Inter',
          size: 12,
          weight: 500,
          color: const Color(0x99FFFFFF),
          width: 24.64,
          follow: true,
        );
        c.box(38.83, 148.34, 6, 6, radius: 3, color: const Color(0xFFFF765F));
        c.text(
          d.tr('LOCK ZONE', 'ZONA RITME'),
          48.83,
          154.61,
          font: 'Inter',
          size: 9,
          weight: 600,
          color: const Color(0xFFFF765F),
          width: 52.2,
          spacing: 0.45,
          maxWidth: 56,
        );
        c.box(109.86, 150.4, 2, 2, radius: 1, color: const Color(0x66FFFFFF));
        c.text(
          d.tr('Harmonic Sync ${d.syncExact}', 'Selaras ${d.syncExact}'),
          120.69,
          154.61,
          font: 'Inter',
          size: 9,
          weight: 500,
          color: const Color(0xFFA995DB),
          width: 88.47,
          maxWidth: 96,
        );
        c.box(
          17,
          178.41,
          214,
          59.5,
          radius: 29.75,
          color: const Color(0x0DFFFFFF),
          borderWidth: 1,
          borderColor: const Color(0x1AFFFFFF),
        );
        c.text(
          d.tr('CADENCE CONSISTENCY', 'KONSISTENSI KADENS'),
          26,
          197.43,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: const Color(0x80FFFFFF),
          width: 119.2,
          spacing: 0.45,
        );
        c.text(
          'Δ ${d.zoneSpread} spm',
          222,
          197.43,
          font: 'Inter',
          size: 9,
          weight: 500,
          color: const Color(0xFFFFFFFF),
          width: 33.45,
          align: 1,
        );
        c.clip(26, 204.91, 196, 8, 4);
        c.box(26, 204.91, 196, 8, color: const Color(0x4CFFFFFF));
        if (d.zoneEnd > 0) {
          final start = 26 + 196 * d.zoneStart;
          final width = math.max(8.0, 196 * (d.zoneEnd - d.zoneStart));
          c.box(start, 204.91, width, 8, color: const Color(0xFF13131C));
          c.box(
            start,
            204.91,
            width,
            8,
            gradient: ShareGradient.linear(
              0,
              0,
              width,
              0,
              const [Color(0xFF46509E), Color(0xFFA995DB), Color(0xFFFF765F)],
              const [0, 0.5, 1],
            ),
          );
        }
        c.unclip();
        c.text(
          d.rangeLow,
          26,
          225.82,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: const Color(0x66FFFFFF),
          width: 13.47,
        );
        c.text(
          '${d.tr('Lock', 'Zona')} ${d.zone}',
          124,
          225.82,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: const Color(0x66FFFFFF),
          width: 196,
          align: 0.5,
        );
        c.text(
          d.rangeHigh,
          222,
          225.82,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: const Color(0x66FFFFFF),
          width: 13.17,
          align: 1,
        );
        c.box(17, 254.2, 214, 1, color: const Color(0x1AFFFFFF));
        c.text(
          d.tr('DISTANCE', 'JARAK'),
          50.66,
          270.11,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: const Color(0x80FFFFFF),
          width: 67.33,
          spacing: 0.4,
          align: 0.5,
        );
        c.valueWithUnit(
          d.distance,
          'km',
          50.66,
          285.45,
          size: 11,
          unitSize: 8,
          spacing: -0.275,
        );
        c.text(
          d.tr('DURATION', 'DURASI'),
          124,
          270.11,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: const Color(0x80FFFFFF),
          width: 67.33,
          spacing: 0.4,
          align: 0.5,
        );
        c.text(
          d.duration,
          124,
          285.45,
          font: 'Inter',
          size: 11,
          weight: 600,
          color: const Color(0xFFFFFFFF),
          width: 67.33,
          spacing: -0.275,
          align: 0.5,
        );
        c.text(
          'PACE',
          197.32,
          270.11,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: const Color(0x80FFFFFF),
          width: 67.33,
          spacing: 0.4,
          align: 0.5,
        );
        c.valueWithUnit(
          d.pace,
          '/km',
          197.32,
          285.45,
          size: 11,
          unitSize: 8,
          spacing: -0.275,
        );
        c.box(17, 304, 214, 1, color: const Color(0x1AFFFFFF));
        c.icon(Icons.headphones_outlined, 17, 313, 24, const Color(0xFFA995DB));
        c.text(
          d.pack,
          45,
          328.27,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: const Color(0xB3FFFFFF),
          width: 101.66,
          maxWidth: 112,
        );
        c.box(
          166.02,
          316,
          64.98,
          18,
          radius: 9,
          color: const Color(0x0DFFFFFF),
          borderWidth: 1,
          borderColor: const Color(0x1AFFFFFF),
        );
        c.text(
          'stradio.app',
          198.51,
          327.91,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: const Color(0x99FFFFFF),
          width: 64.98,
          spacing: 0.4,
          align: 0.5,
        );
      },
    ),
  ],
);

extension on ShareCardCanvas {
  /// `5.42 km` centred on [centerX] as one group.
  void valueWithUnit(
    String value,
    String unit,
    double centerX,
    double baseline, {
    required double size,
    required double unitSize,
    required double spacing,
  }) {
    const gap = 3.0;
    final valueWidth = measure(value, size, 600, spacing);
    final unitWidth = measure(unit, unitSize, 400, spacing);
    final left = centerX - (valueWidth + gap + unitWidth) / 2;
    text(
      value,
      left,
      baseline,
      font: 'Inter',
      size: size,
      weight: 600,
      color: Colors.white,
      spacing: spacing,
      width: valueWidth,
    );
    text(
      unit,
      left + valueWidth + gap,
      baseline,
      font: 'Inter',
      size: unitSize,
      weight: 400,
      color: const Color(0x80FFFFFF),
      spacing: spacing,
      width: unitWidth,
    );
  }

  /// Coral dot and label ending at [right].
  void trailingBadge(String label, double right, double baseline) {
    const coral = Color(0xFFFF765F);
    final width = measure(label, 10, 600, 0);
    text(
      label,
      right,
      baseline,
      font: 'Inter',
      size: 10,
      weight: 600,
      color: coral,
      align: 1,
      width: width,
    );
    box(right - width - 10, baseline - 6.6, 6, 6, radius: 3, color: coral);
  }
}
