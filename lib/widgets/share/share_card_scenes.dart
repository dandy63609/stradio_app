import 'package:flutter/material.dart';

import 'share_card_canvas.dart';
import 'share_card_view.dart';

// Coordinates, fonts, colours and icon outlines measured from
// `docs/mockups/daylight-minimal-screens.html` (cards 01 to 06). Change the
// preview first, then regenerate, so the app and the preview stay identical.

/// classicWaveScene: generated from the HTML preview, 346 x 379.36.
final ShareCardScene classicWaveScene = ShareCardScene(
  width: 346,
  height: 379.36,
  layers: [
    ShareCardLayer(
      glass: const ShareGlass(0, 0, 346, 379.36, 34, 20, 2.1, 1.06),
      paint: (c, d) {
        c.box(
          0,
          0,
          346,
          379.36,
          radius: 34,
          gradient: const ShareGradient.linear(
            15.4,
            -12.03,
            330.6,
            391.39,
            [Color(0x57FFFDF9), Color(0x24FFFFFF), Color(0x3814161E)],
            [0, 0.45, 1],
          ),
          borderWidth: 1,
          borderColor: Color(0x8FFFFFFF),
          shadows: const [ShareShadow(Color(0x8F000000), 0, 28, 58, -12)],
          insets: const [
            ShareShadow(Color(0xDBFFFFFF), 0, 1.5, 1.5, 0),
            ShareShadow(Color(0x6BFFFFFF), 1, 0, 1, 0),
            ShareShadow(Color(0x29FF765F), 0, -2, 8, 0),
          ],
        );
        c.clip(0, 0, 346, 379.36, 34);
        c.box(
          1,
          1,
          344,
          377.36,
          radius: 34,
          gradient: const ShareGradient.linear(
            -32.06,
            45.79,
            376.06,
            331.57,
            [Color(0x70FFFFFF), Color(0x14FFFFFF), Color(0x00FFFFFF)],
            [0, 0.24, 0.48],
          ),
        );
        c.path(
          'M1 366.36C61 348.36 121 374.36 181 358.36C241 344.36 291 368.36 341 354.36L341 378.36L1 378.36L1 366.36Z',
          fillGradient: const ShareGradient.linear(
            1,
            342.36,
            341,
            342.36,
            [Color(0xA846509E), Color(0xC5FF765F), Color(0xAFA995DB)],
            [0, 0.5, 1],
          ),
        );
        c.box(21, 23, 24, 24, radius: 7, color: Color(0xD9FFFFFF));
        c.logo(24, 26, 18, 18);
        c.text(
          'Stradio',
          53,
          40.5,
          font: 'Sora',
          size: 15,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.3,
          width: 55.38,
          shadow: const ShareShadow(Color(0x59000000), 0, 2, 12, 0),
        );
        c.box(
          189.13,
          23,
          135.88,
          24,
          radius: 12,
          color: Color(0x6B191923),
          borderWidth: 1,
          borderColor: Color(0x52FFFFFF),
        );
        c.box(
          200.13,
          32,
          6,
          6,
          radius: 3,
          color: Color(0xFFFF765F),
          shadows: const [ShareShadow(Color(0xE6FF765F), 0, 0, 8, 0)],
        );
        c.text(
          '${d.sync} GROOVE LOCK',
          314,
          38,
          font: 'Sora',
          size: 9.5,
          weight: 700,
          color: Color(0xFFFAF7F2),
          spacing: 0.38,
          align: 1,
          width: 102.87,
        );
        c.text(
          d.spm,
          21,
          121,
          font: 'Sora',
          size: 72,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -3.6,
          width: 115.86,
          shadow: const ShareShadow(Color(0x52000000), 0, 6, 24, 0),
        );
        c.text(
          'SPM',
          286.19,
          102.36,
          font: 'Sora',
          size: 16,
          weight: 700,
          color: Color(0xFFFF765F),
          spacing: 0.64,
          width: 38.81,
        );
        c.text(
          'Average Stride Rhythm',
          209.83,
          121.36,
          font: 'Inter',
          size: 10.5,
          weight: 500,
          color: Color(0xD1FFFFFF),
          width: 115.17,
        );
        paintClassicBars(c, d);
        c.text(
          'WARMUP',
          21,
          233.36,
          font: 'Inter',
          size: 9,
          weight: 600,
          color: Color(0xB8FFFFFF),
          width: 41.73,
        );
        c.text(
          'LOCK ZONE ${d.zone} SPM',
          179.03,
          233.36,
          font: 'Inter',
          size: 9,
          weight: 600,
          color: Color(0xFFFFB4A7),
          align: 0.5,
          width: 111.56,
        );
        c.text(
          'FINISH',
          295.33,
          233.36,
          font: 'Inter',
          size: 9,
          weight: 600,
          color: Color(0xB8FFFFFF),
          width: 29.67,
        );
        c.box(21, 253.36, 304, 1, color: Color(0x42FFFFFF));
        c.text(
          'DISTANCE',
          21,
          277.36,
          font: 'Inter',
          size: 9.5,
          weight: 600,
          color: Color(0xB8FFFFFF),
          spacing: 0.57,
          width: 52.48,
        );
        c.text(
          d.distance,
          21,
          299.36,
          font: 'Sora',
          size: 19,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.38,
          width: 40.69,
          shadow: const ShareShadow(Color(0x47000000), 0, 2, 10, 0),
        );
        c.text(
          'km',
          65.3,
          299.36,
          font: 'Sora',
          size: 10.5,
          weight: 500,
          color: Color(0xC7FFFFFF),
          spacing: -0.38,
          width: 15.72,
          shadow: const ShareShadow(Color(0x47000000), 0, 2, 10, 0),
          follow: true,
        );
        c.text(
          'DURATION',
          145.94,
          277.36,
          font: 'Inter',
          size: 9.5,
          weight: 600,
          color: Color(0xB8FFFFFF),
          spacing: 0.57,
          width: 54.11,
        );
        c.text(
          d.duration,
          172.99,
          299.36,
          font: 'Sora',
          size: 19,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.38,
          align: 0.5,
          width: 54.58,
          shadow: const ShareShadow(Color(0x47000000), 0, 2, 10, 0),
        );
        c.text(
          'PACE',
          298.06,
          277.36,
          font: 'Inter',
          size: 9.5,
          weight: 600,
          color: Color(0xB8FFFFFF),
          spacing: 0.57,
          width: 26.94,
        );
        c.text(
          d.pace,
          302.22,
          299.36,
          font: 'Sora',
          size: 19,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.38,
          align: 1,
          width: 36.05,
          shadow: const ShareShadow(Color(0x47000000), 0, 2, 10, 0),
        );
        c.text(
          '/km',
          305.83,
          299.36,
          font: 'Sora',
          size: 10.5,
          weight: 500,
          color: Color(0xC7FFFFFF),
          spacing: -0.38,
          width: 19.17,
          shadow: const ShareShadow(Color(0x47000000), 0, 2, 10, 0),
        );
        c.box(
          21,
          329.36,
          304,
          31,
          radius: 15.5,
          color: Color(0x5C12121A),
          borderWidth: 1,
          borderColor: Color(0x38FFFFFF),
        );
        c.path(
          'M35.63 348.11L35.63 344.86C35.63 342.17 37.81 339.98 40.5 339.98C43.19 339.98 45.38 342.17 45.38 344.86L45.38 348.11',
          stroke: Color(0xFFFAF7F2),
          strokeWidth: 1.19,
          round: true,
        );
        c.path(
          'M45.38 348.65C45.38 349.25 44.89 349.74 44.29 349.74L43.75 349.74C43.15 349.74 42.67 349.25 42.67 348.65L42.67 347.03C42.67 346.43 43.15 345.94 43.75 345.94L45.38 345.94L45.38 348.65ZM35.63 348.65C35.63 349.25 36.11 349.74 36.71 349.74L37.25 349.74C37.85 349.74 38.33 349.25 38.33 348.65L38.33 347.03C38.33 346.43 37.85 345.94 37.25 345.94L35.63 345.94L35.63 348.65Z',
          stroke: Color(0xFFFAF7F2),
          strokeWidth: 1.19,
          round: true,
        );
        c.text(
          d.pack.toUpperCase(),
          53,
          348.36,
          font: 'Inter',
          size: 10.5,
          weight: 600,
          color: Color(0xFFFAF7F2),
          width: 101.39,
          maxWidth: 190,
        );
        c.text(
          'stradio.app',
          255.19,
          348.36,
          font: 'Inter',
          size: 10.5,
          weight: 500,
          color: Color(0xBFFAF7F2),
          width: 56.81,
        );
        c.unclip();
      },
    ),
  ],
);

/// orbitalNexusScene: generated from the HTML preview, 346 x 404.
final ShareCardScene orbitalNexusScene = ShareCardScene(
  width: 346,
  height: 404,
  layers: [
    ShareCardLayer(
      glass: const ShareGlass(0, 286, 346, 118, 30, 22, 2.1, 1.06),
      paint: (c, d) {
        c.box(
          0,
          286,
          346,
          118,
          radius: 30,
          gradient: const ShareGradient.linear(
            88.36,
            -61.87,
            257.64,
            179.87,
            [Color(0x5CFFFDF9), Color(0x24FFFFFF), Color(0x4712141E)],
            [0, 0.5, 1],
          ),
          borderWidth: 1,
          borderColor: Color(0x8FFFFFFF),
          shadows: const [ShareShadow(Color(0x8C000000), 0, 24, 48, -12)],
          insets: const [ShareShadow(Color(0xE0FFFFFF), 0, 1.5, 1.5, 0)],
        );
        c.text(
          d.distance,
          70.32,
          332,
          font: 'Sora',
          size: 20,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.4,
          align: 0.5,
          width: 42.82,
          shadow: const ShareShadow(Color(0x52000000), 0, 2, 10, 0),
        );
        c.text(
          'KM DIST',
          49.14,
          349,
          font: 'Inter',
          size: 9.5,
          weight: 600,
          color: Color(0xC2FFFFFF),
          spacing: 0.38,
          width: 42.38,
        );
        c.box(121.66, 313, 1, 38, color: Color(0x3DFFFFFF));
        c.text(
          d.duration,
          173.5,
          332,
          font: 'Sora',
          size: 20,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.4,
          align: 0.5,
          width: 57.45,
          shadow: const ShareShadow(Color(0x52000000), 0, 2, 10, 0),
        );
        c.text(
          'DURATION',
          147.19,
          349,
          font: 'Inter',
          size: 9.5,
          weight: 600,
          color: Color(0xC2FFFFFF),
          spacing: 0.38,
          width: 52.59,
        );
        c.box(224.33, 313, 1, 38, color: Color(0x3DFFFFFF));
        c.text(
          d.pace,
          276.15,
          332,
          font: 'Sora',
          size: 20,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.4,
          align: 0.5,
          width: 37.96,
          shadow: const ShareShadow(Color(0x52000000), 0, 2, 10, 0),
        );
        c.text(
          'AVG /KM',
          254.17,
          349,
          font: 'Inter',
          size: 9.5,
          weight: 600,
          color: Color(0xC2FFFFFF),
          spacing: 0.38,
          width: 43.97,
        );
        c.box(19, 363, 308, 1, color: Color(0x33FFFFFF));
        c.path(
          'M20.63 383.75L20.63 380.5C20.63 377.81 22.81 375.63 25.5 375.63C28.19 375.63 30.38 377.81 30.38 380.5L30.38 383.75',
          stroke: Color(0xE6FFFFFF),
          strokeWidth: 1.19,
          round: true,
        );
        c.path(
          'M30.38 384.29C30.38 384.89 29.89 385.38 29.29 385.38L28.75 385.38C28.15 385.38 27.67 384.89 27.67 384.29L27.67 382.67C27.67 382.07 28.15 381.58 28.75 381.58L30.38 381.58L30.38 384.29ZM20.63 384.29C20.63 384.89 21.11 385.38 21.71 385.38L22.25 385.38C22.85 385.38 23.33 384.89 23.33 384.29L23.33 382.67C23.33 382.07 22.85 381.58 22.25 381.58L20.63 381.58L20.63 384.29Z',
          stroke: Color(0xE6FFFFFF),
          strokeWidth: 1.19,
          round: true,
        );
        c.text(
          d.pack.toUpperCase(),
          38,
          384,
          font: 'Inter',
          size: 10.5,
          weight: 600,
          color: Color(0xE6FFFFFF),
          width: 101.39,
          maxWidth: 200,
        );
        c.text(
          'stradio.app',
          269.25,
          384,
          font: 'Inter',
          size: 10.5,
          weight: 600,
          color: Color(0xB3FFFFFF),
          width: 57.75,
        );
      },
    ),
    ShareCardLayer(
      glass: const ShareGlass(21, 0, 304, 304, 9999, 20, 2.15, 1.08),
      paint: (c, d) {
        c.box(
          21,
          0,
          304,
          304,
          radius: 152,
          gradient: const ShareGradient.radial(
            91.2,
            72.96,
            314.11,
            [Color(0x6BFFFFFF), Color(0x29FFFFFF), Color(0x3D12141E)],
            [0, 0.44, 1],
          ),
          borderWidth: 1,
          borderColor: Color(0xA6FFFFFF),
          shadows: const [ShareShadow(Color(0x94000000), 0, 28, 60, -12)],
          insets: const [
            ShareShadow(Color(0xEBFFFFFF), 0, 2, 3, 0),
            ShareShadow(Color(0x47A995DB), 0, -3, 10, 0),
          ],
        );
        c.clip(21, 0, 304, 304, 152);
        c.path(
          'M42 153C42 80.1 101.1 21 174 21C246.9 21 306 80.1 306 153C306 225.9 246.9 285 174 285C101.1 285 42 225.9 42 153Z',
          stroke: Color(0x38FFFFFF),
          strokeWidth: 1.2,
          dash: const [3, 5],
        );
        c.path(
          'M54 153C54 86.73 107.73 33 174 33C240.27 33 294 86.73 294 153C294 219.27 240.27 273 174 273C107.73 273 54 219.27 54 153Z',
          stroke: Color(0x29FFFFFF),
          strokeWidth: 4,
        );
        c.path(
          'M174 33C232.23 33.04 282.02 74.87 292.11 132.21C302.2 189.56 269.66 245.87 214.94 265.77C160.22 285.67 99.11 263.42 70 213',
          strokeGradient: const ShareGradient.linear(
            34,
            13,
            314,
            293,
            [Color(0xFFFF765F), Color(0xFFA995DB), Color(0x59FFFFFF)],
            [0, 0.55, 1],
          ),
          strokeWidth: 4.5,
          round: true,
        );
        c.path(
          'M169 33C169 30.24 171.24 28 174 28C176.76 28 179 30.24 179 33C179 35.76 176.76 38 174 38C171.24 38 169 35.76 169 33Z',
          fill: Color(0xFFFF765F),
        );
        c.path(
          'M46 259C82 241 118 275 160 255C202 237 244 273 302 253',
          stroke: Color(0xFFFF765F),
          strokeWidth: 2.6,
          round: true,
        );
        c.path(
          'M46 263C90 275 134 243 180 261C226 277 264 247 302 261',
          stroke: Color(0xE0A995DB),
          strokeWidth: 2,
          round: true,
        );
        c.text(
          'STRIDE RESONANCE',
          111.58,
          100.41,
          font: 'Sora',
          size: 9.5,
          weight: 700,
          color: Color(0xD1FFFFFF),
          spacing: 1.33,
          width: 122.83,
        );
        c.text(
          d.spm,
          152.06,
          162.41,
          font: 'Sora',
          size: 68,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -3.4,
          align: 0.5,
          width: 109.43,
          shadow: const ShareShadow(Color(0x66000000), 0, 6, 24, 0),
        );
        c.text(
          'SPM',
          211.77,
          162.41,
          font: 'Sora',
          size: 16,
          weight: 700,
          color: Color(0xFFFF765F),
          width: 36.89,
          follow: true,
        );
        c.box(
          104.97,
          176.59,
          136.06,
          24,
          radius: 12,
          color: Color(0x8012121A),
          borderWidth: 1,
          borderColor: Color(0x57FFFFFF),
        );
        c.box(
          117.97,
          185.59,
          6,
          6,
          radius: 3,
          color: Color(0xFFFF765F),
          shadows: const [ShareShadow(Color(0xE6FF765F), 0, 0, 8, 0)],
        );
        c.text(
          '${d.sync} Harmonic Lock',
          179,
          192.59,
          font: 'Inter',
          size: 10,
          weight: 600,
          color: Color(0xFFFAF7F2),
          align: 0.5,
          width: 98.06,
        );
        c.unclip();
      },
    ),
  ],
);

/// topoShardScene: generated from the HTML preview, 356 x 399.13.
final ShareCardScene topoShardScene = ShareCardScene(
  width: 356,
  height: 399.13,
  layers: [
    ShareCardLayer(
      glass: const ShareGlass(0, 0, 356, 399.13, 0, 40, 1, 1),
      paint: (c, d) {
        c.box(
          0,
          0,
          356,
          399.13,
          color: Color(0xCCFAF7F2),
          borderWidth: 1,
          borderColor: Color(0xE6FFFFFF),
          insets: const [
            ShareShadow(Color(0xF2FFFFFF), 0, 2, 4, 0),
            ShareShadow(Color(0x2446509E), 0, -2, 6, 0),
          ],
        );
        c.clip(0, 0, 356, 399.13, 0);
        c.box(
          1,
          1,
          354,
          397.13,
          gradient: const ShareGradient.linear(
            -20.26,
            374.4,
            374.26,
            22.73,
            [Color(0xB2FFFFFF), Color(0x33FFFBEB), Color(0x1A581C87)],
            [0, 0.5, 1],
          ),
          blend: BlendMode.softLight,
        );
        c.box(
          -47,
          -63,
          224,
          144,
          gradient: const ShareGradient.linear(
            0,
            72,
            224,
            72,
            [Color(0xB2FFFFFF), Color(0x00FFFFFF)],
            [0, 1],
          ),
          blur: 24,
          rotation: -0.4363,
        );
        c.verticalText(
          'STRADIO ARCHITECTURAL BIO-RHYTHM // RESONANCE ${d.syncExact}',
          334.5,
          205.23,
          size: 7,
          spacing: 1.68,
          color: Color(0x14191923),
        );
        c.box(21, 71, 314, 1, color: Color(0xFFE5E7EB));
        c.logo(
          21,
          21,
          36,
          40,
          shadow: const ShareShadow(Color(0x2E000000), 0, 2, 5, 0),
        );
        c.text(
          'Stradio',
          65,
          38.5,
          font: 'Sora',
          size: 15,
          weight: 700,
          color: Color(0xFF191923),
          spacing: -0.38,
          width: 54.84,
        );
        c.box(
          125.84,
          26.5,
          54.97,
          13,
          radius: 6.5,
          color: Color(0x26FF765F),
          borderWidth: 1,
          borderColor: Color(0x66FF765F),
        );
        c.text(
          'MATRIX V1',
          132.84,
          33.5,
          font: 'monospace',
          size: 7,
          weight: 700,
          color: Color(0xFFB53D28),
          spacing: 0.35,
          width: 40.97,
        );
        c.text(
          'RHYTHM MATRIX • TRAIL STRIKE',
          65,
          53.5,
          font: 'Space Grotesk',
          size: 8,
          weight: 500,
          color: Color(0xFF625D72),
          spacing: 0.4,
          width: 129.63,
        );
        c.box(
          254.19,
          25.38,
          80.81,
          18.75,
          radius: 9.38,
          color: Color(0xE6FFFFFF),
          borderWidth: 1,
          borderColor: Color(0xCCFFFFFF),
        );
        c.box(261.19, 31.75, 6, 6, radius: 3, color: Color(0xFFFF765F));
        c.text(
          d.time,
          328,
          37.38,
          font: 'Space Grotesk',
          size: 8.5,
          weight: 700,
          color: Color(0xFF191923),
          spacing: -0.21,
          align: 1,
          width: 56.81,
          maxWidth: 57,
        );
        c.text(
          'LOCK ${d.syncExact} // 100HZ IMU',
          335,
          52.13,
          font: 'monospace',
          size: 7,
          weight: 400,
          color: Color(0xFF625D72),
          spacing: -0.17,
          align: 1,
          width: 92.59,
        );
        c.text(
          d.spm,
          31,
          112,
          font: 'Sora',
          size: 36,
          weight: 600,
          color: Color(0xFF191923),
          spacing: -0.9,
          width: 59.95,
        );
        c.text(
          'SPM',
          98.95,
          112,
          font: 'monospace',
          size: 10,
          weight: 700,
          color: Color(0xFFFF765F),
          spacing: 0.5,
          width: 19.52,
          follow: true,
        );
        c.text(
          'SYNCHRONIZED',
          98.95,
          125,
          font: 'Space Grotesk',
          size: 7,
          weight: 500,
          color: Color(0xFF625D72),
          spacing: 0.7,
          width: 58.8,
          follow: true,
        );
        c.box(
          224.98,
          86,
          100.02,
          17.25,
          radius: 6,
          color: Color(0x1A46509E),
          borderWidth: 1,
          borderColor: Color(0x3346509E),
        );
        c.box(231.98, 92.63, 4, 4, radius: 2, color: Color(0xFF46509E));
        c.text(
          'PEAK CADENCE ${d.peak}',
          318,
          95,
          font: 'monospace',
          size: 7.5,
          weight: 500,
          color: Color(0xFF46509E),
          spacing: 0.38,
          align: 1,
          width: 78.02,
        );
        c.box(
          199.98,
          107.25,
          125.02,
          17.25,
          radius: 6,
          color: Color(0x33A995DB),
          borderWidth: 1,
          borderColor: Color(0x4CA995DB),
        );
        c.path(
          'M208.33 118.45L207.77 117.88L210.74 114.91L212.32 116.49L213.47 115.21Q212.97 114.61 212.28 114.27Q211.6 113.92 210.78 113.92Q210.08 113.92 209.45 114.18Q208.83 114.45 208.33 114.89L207.77 114.32Q208.39 113.76 209.15 113.45Q209.91 113.13 210.78 113.13Q211.75 113.13 212.57 113.52Q213.39 113.91 214.01 114.61L215.13 113.33L215.69 113.9L214.5 115.25Q214.83 115.77 215.03 116.38Q215.23 117 215.29 117.68L214.5 117.68Q214.44 117.19 214.3 116.74Q214.15 116.29 213.93 115.88L212.36 117.64L210.74 116.04Z',
          fill: Color(0xFF46509E),
        );
        c.text(
          'HARMONIC GROOVE LOCK',
          220.48,
          116.25,
          font: 'monospace',
          size: 7.5,
          weight: 500,
          color: Color(0xFF210C4D),
          spacing: 0.38,
          width: 97.52,
        );
        c.text(
          '00:00 WARMUP',
          31,
          266.5,
          font: 'monospace',
          size: 7.5,
          weight: 400,
          color: Color(0xFF625D72),
          spacing: 0.38,
          width: 58.52,
        );
        c.box(127.69, 264.13, 4, 4, radius: 2, color: Color(0xFFFF765F));
        c.text(
          'ISO SCAN RIDGE LOCK',
          135.69,
          266.5,
          font: 'monospace',
          size: 7.5,
          weight: 600,
          color: Color(0xFFB53D28),
          spacing: 0.38,
          width: 92.64,
        );
        c.text(
          '${d.duration} FINISH',
          325,
          266.5,
          font: 'monospace',
          size: 7.5,
          weight: 400,
          color: Color(0xFF625D72),
          spacing: 0.38,
          align: 1,
          width: 58.52,
        );
        c.box(
          27,
          138.5,
          302,
          112,
          radius: 16,
          color: Color(0x08191923),
          borderWidth: 1,
          borderColor: Color(0x0D000000),
        );
        c.clip(27, 138.5, 302, 112, 16);
        c.path(
          'M39.4 157.26L113.2 157.26L147.4 154.32L167.2 151.38L181.6 147.46L194.2 151.38L212.2 154.32L248.2 157.26L316.6 157.26',
          stroke: Color(0x667B73A8),
          strokeWidth: 0.94,
        );
        c.path(
          'M39.4 167.06L119.5 167.06L151 163.14L170.8 155.3L181.6 149.42L194.2 153.34L215.8 163.14L254.5 167.06L316.6 167.06',
          stroke: Color(0x8C7B73A8),
          strokeWidth: 1.03,
        );
        c.path(
          'M39.4 176.86L124 176.86L154.6 170.98L172.6 159.22L181.6 151.38L194.2 157.26L219.4 170.98L260.8 176.86L316.6 176.86',
          strokeGradient: const ShareGradient.linear(
            39.4,
            151.38,
            316.6,
            151.38,
            [
              Color(0x3E46509E),
              Color(0xB27B73A8),
              Color(0xB2FF765F),
              Color(0xB2A995DB),
              Color(0x3646509E),
            ],
            [0, 0.38, 0.58, 0.78, 1],
          ),
          strokeWidth: 1.13,
        );
        c.path(
          'M39.4 186.66L128.5 185.68L156.4 176.86L172.6 161.18L181.6 151.38L194.2 160.2L223 176.86L266.2 186.66L316.6 186.66',
          strokeGradient: const ShareGradient.linear(
            39.4,
            151.38,
            316.6,
            151.38,
            [
              Color(0x4946509E),
              Color(0xD17B73A8),
              Color(0xD1FF765F),
              Color(0xD1A995DB),
              Color(0x3F46509E),
            ],
            [0, 0.38, 0.58, 0.78, 1],
          ),
          strokeWidth: 1.31,
        );
        c.path(
          'M39.4 196.46L131.2 194.5L158.2 180.78L174.4 163.14L181.6 149.42L190.6 155.3L194.2 153.34L203.2 165.1L228.4 182.74L271.6 196.46L316.6 196.46',
          strokeGradient: const ShareGradient.linear(
            39.4,
            149.42,
            316.6,
            149.42,
            [
              Color(0x40A995DB),
              Color(0xFFFF765F),
              Color(0xFFFC745D),
              Color(0x4C46509E),
            ],
            [0, 0.42, 0.65, 1],
          ),
          strokeWidth: 2.25,
          round: true,
          glow: const ShareShadow(Color(0x66FF765F), 0, 2, 4, 0),
        );
        c.path(
          'M39.4 196.46L131.2 194.5L158.2 180.78L174.4 163.14L181.6 149.42L190.6 155.3L194.2 153.34L203.2 165.1L228.4 182.74L271.6 196.46L316.6 196.46L316.6 241.54L39.4 241.54L39.4 196.46Z',
          fillGradient: const ShareGradient.linear(
            39.4,
            149.42,
            39.4,
            241.54,
            [Color(0x26FF765F), Color(0x0FA995DB), Color(0x00FAF7F2)],
            [0, 0.6, 1],
          ),
        );
        c.path(
          'M39.4 206.26L137.5 204.3L160 190.58L176.2 170.98L181.6 159.22L192.4 167.06L206.8 178.82L233.8 192.54L277 206.26L316.6 206.26',
          strokeGradient: const ShareGradient.linear(
            39.4,
            159.22,
            316.6,
            159.22,
            [
              Color(0x4746509E),
              Color(0xCC7B73A8),
              Color(0xCCFF765F),
              Color(0xCCA995DB),
              Color(0x3D46509E),
            ],
            [0, 0.38, 0.58, 0.78, 1],
          ),
          strokeWidth: 1.41,
        );
        c.path(
          'M39.4 216.06L142 214.1L163.6 200.38L176.2 182.74L181.6 169.02L192.4 176.86L210.4 188.62L239.2 202.34L281.5 216.06L316.6 216.06',
          stroke: Color(0xA67B73A8),
          strokeWidth: 1.13,
        );
        c.path(
          'M39.4 225.86L146.5 223.9L167.2 210.18L176.2 192.54L181.6 178.82L192.4 186.66L214 198.42L242.8 212.14L286 225.86L316.6 225.86',
          stroke: Color(0x73625D72),
          strokeWidth: 1.03,
        );
        c.path(
          'M39.4 235.66L155.5 233.7L170.8 221.94L178 206.26L181.6 196.46L192.4 204.3L217.6 214.1L250 225.86L295 235.66L316.6 235.66',
          stroke: Color(0x4C46509E),
          strokeWidth: 0.94,
        );
        c.path(
          'M179.08 149.42C179.08 147.9 180.21 146.68 181.6 146.68C182.99 146.68 184.12 147.9 184.12 149.42C184.12 150.94 182.99 152.16 181.6 152.16C180.21 152.16 179.08 150.94 179.08 149.42Z',
          fill: Color(0xFFFFFFFF),
          stroke: Color(0xFFFF765F),
          strokeWidth: 1.5,
        );
        c.path(
          'M180.52 159.22C180.52 158.57 181 158.04 181.6 158.04C182.2 158.04 182.68 158.57 182.68 159.22C182.68 159.87 182.2 160.4 181.6 160.4C181 160.4 180.52 159.87 180.52 159.22Z',
          fill: Color(0xFFFF765F),
        );
        c.path(
          'M180.52 169.02C180.52 168.37 181 167.84 181.6 167.84C182.2 167.84 182.68 168.37 182.68 169.02C182.68 169.67 182.2 170.2 181.6 170.2C181 170.2 180.52 169.67 180.52 169.02Z',
          fill: Color(0xFFFF765F),
        );
        c.path(
          'M180.7 178.82C180.7 178.28 181.1 177.84 181.6 177.84C182.1 177.84 182.5 178.28 182.5 178.82C182.5 179.36 182.1 179.8 181.6 179.8C181.1 179.8 180.7 179.36 180.7 178.82Z',
          fill: Color(0xFFA995DB),
        );
        c.path(
          'M192.4 153.34C192.4 152.26 193.21 151.38 194.2 151.38C195.19 151.38 196 152.26 196 153.34C196 154.42 195.19 155.3 194.2 155.3C193.21 155.3 192.4 154.42 192.4 153.34Z',
          fill: Color(0xFFFAF7F2),
          stroke: Color(0xFFFC745D),
          strokeWidth: 1.13,
        );
        c.path(
          'M193.21 163.14C193.21 162.54 193.65 162.06 194.2 162.06C194.75 162.06 195.19 162.54 195.19 163.14C195.19 163.74 194.75 164.22 194.2 164.22C193.65 164.22 193.21 163.74 193.21 163.14Z',
          fill: Color(0xFFFF765F),
        );
        c.path(
          'M193.3 172.94C193.3 172.4 193.7 171.96 194.2 171.96C194.7 171.96 195.1 172.4 195.1 172.94C195.1 173.48 194.7 173.92 194.2 173.92C193.7 173.92 193.3 173.48 193.3 172.94Z',
          fill: Color(0xFFA995DB),
        );
        c.path(
          'M181.6 149.42L181.6 239.58',
          fill: Color(0xFF000000),
          stroke: Color(0xFFFF765F),
          strokeWidth: 0.85,
          dash: const [1.88, 1.88],
        );
        c.grid(28, 139.5, 300, 110, 24, 14, Color(0x3378767C));
        c.box(
          36,
          145.5,
          82.44,
          16.5,
          radius: 8.25,
          color: Color(0xCCFFFFFF),
          borderWidth: 1,
          borderColor: Color(0xE6FFFFFF),
        );
        c.text(
          'Z-INDEX // ${d.spm}.00',
          43,
          154.5,
          font: 'monospace',
          size: 7,
          weight: 500,
          color: Color(0xFF191923),
          spacing: -0.17,
          width: 68.44,
        );
        c.box(
          225.48,
          227,
          94.52,
          16.5,
          radius: 8.25,
          color: Color(0xCCFFFFFF),
          borderWidth: 1,
          borderColor: Color(0xE6FFFFFF),
        );
        c.text(
          'STRIDE HARMONIC PEAK',
          232.48,
          236,
          font: 'monospace',
          size: 7,
          weight: 500,
          color: Color(0xFFB53D28),
          spacing: -0.17,
          width: 80.52,
        );
        c.unclip();
        c.box(
          21,
          281.75,
          99.33,
          61.38,
          radius: 6,
          color: Color(0xCCFFFFFF),
          borderWidth: 1,
          borderColor: Color(0xE6FFFFFF),
          shadows: const [ShareShadow(Color(0x08000000), 0, 2, 8, 0)],
        );
        c.text(
          'DST',
          30,
          297,
          font: 'monospace',
          size: 7,
          weight: 600,
          color: Color(0xFFB53D28),
          spacing: 0.35,
          width: 13.66,
        );
        c.path(
          'M101.87 299L101.23 298.36L104.62 294.94L106.45 296.78L108.84 294.42L107.64 294.42L107.64 293.5L110.39 293.5L110.39 296.25L109.48 296.25L109.48 295.06L106.45 298.08L104.62 296.25Z',
          fill: Color(0xFF625D72),
        );
        c.text(
          d.distance,
          30,
          319.75,
          font: 'Sora',
          size: 17,
          weight: 600,
          color: Color(0xFF191923),
          spacing: -0.42,
          width: 35.63,
        );
        c.clip(30, 324.75, 81.33, 9.38, 0);
        c.text(
          'KM TRAIL STRIKE',
          30,
          331.75,
          font: 'Space Grotesk',
          size: 7.5,
          weight: 500,
          color: Color(0xFF4A4658),
          spacing: 0.38,
          width: 64.36,
        );
        c.unclip();
        c.box(
          128.33,
          281.75,
          99.33,
          61.38,
          radius: 6,
          color: Color(0xCCFFFFFF),
          borderWidth: 1,
          borderColor: Color(0xE6FFFFFF),
          shadows: const [ShareShadow(Color(0x08000000), 0, 2, 8, 0)],
        );
        c.text(
          'TIME',
          137.33,
          297,
          font: 'monospace',
          size: 7,
          weight: 600,
          color: Color(0xFF46509E),
          spacing: 0.35,
          width: 18.2,
        );
        c.path(
          'M211.76 292.12L211.76 291.21L214.51 291.21L214.51 292.12ZM212.68 297.17L213.6 297.17L213.6 294.42L212.68 294.42ZM213.14 292.58Q213.85 292.58 214.5 292.81Q215.16 293.04 215.73 293.48L216.37 292.84L217.01 293.48L216.37 294.12Q216.81 294.69 217.04 295.34Q217.26 296 217.26 296.71Q217.26 297.56 216.94 298.31Q216.61 299.06 216.05 299.62Q215.49 300.18 214.74 300.51Q213.99 300.83 213.14 300.83Q212.29 300.83 211.54 300.51Q210.79 300.18 210.23 299.62Q209.67 299.06 209.34 298.31Q209.01 297.56 209.01 296.71Q209.01 295.86 209.34 295.11Q209.67 294.36 210.23 293.8Q210.79 293.24 211.54 292.91Q212.29 292.58 213.14 292.58ZM213.14 299.92Q214.47 299.92 215.41 298.98Q216.35 298.04 216.35 296.71Q216.35 295.38 215.41 294.44Q214.47 293.5 213.14 293.5Q211.81 293.5 210.87 294.44Q209.93 295.38 209.93 296.71Q209.93 298.04 210.87 298.98Q211.81 299.92 213.14 299.92ZM213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Z',
          fill: Color(0xFF625D72),
        );
        c.text(
          d.duration,
          137.33,
          319.75,
          font: 'Sora',
          size: 17,
          weight: 600,
          color: Color(0xFF191923),
          spacing: -0.42,
          width: 47.86,
        );
        c.clip(137.33, 324.75, 81.33, 9.38, 0);
        c.text(
          'RUN TIME',
          137.33,
          331.75,
          font: 'Space Grotesk',
          size: 7.5,
          weight: 500,
          color: Color(0xFF4A4658),
          spacing: 0.38,
          width: 36.53,
        );
        c.unclip();
        c.box(
          235.66,
          281.75,
          99.34,
          61.38,
          radius: 6,
          color: Color(0xCCFFFFFF),
          borderWidth: 1,
          borderColor: Color(0xE6FFFFFF),
          shadows: const [ShareShadow(Color(0x08000000), 0, 2, 8, 0)],
        );
        c.text(
          'TEMPO',
          244.66,
          297,
          font: 'monospace',
          size: 7,
          weight: 600,
          color: Color(0xFFA995DB),
          spacing: 0.35,
          width: 22.76,
        );
        c.path(
          'M321.12 297.81L323.69 293.96L319.84 296.52Q319.53 296.73 319.51 297.16Q319.49 297.58 319.77 297.85Q320.04 298.13 320.48 298.12Q320.92 298.12 321.12 297.81ZM320.48 292.58Q321.16 292.58 321.78 292.77Q322.41 292.96 322.96 293.34L322.08 293.89Q321.71 293.69 321.3 293.6Q320.89 293.5 320.48 293.5Q318.96 293.5 317.88 294.57Q316.81 295.64 316.81 297.17Q316.81 297.65 316.95 298.12Q317.08 298.59 317.32 299L323.64 299Q323.91 298.56 324.03 298.09Q324.15 297.62 324.15 297.12Q324.15 296.71 324.05 296.32Q323.95 295.93 323.76 295.56L324.31 294.69Q324.65 295.23 324.85 295.84Q325.05 296.44 325.06 297.1Q325.07 297.75 324.91 298.35Q324.75 298.94 324.44 299.48Q324.32 299.69 324.1 299.8Q323.88 299.92 323.64 299.92L317.32 299.92Q317.08 299.92 316.86 299.8Q316.64 299.69 316.52 299.48Q316.22 298.97 316.06 298.39Q315.9 297.81 315.9 297.17Q315.9 296.22 316.26 295.38Q316.62 294.55 317.24 293.93Q317.87 293.31 318.7 292.94Q319.54 292.58 320.48 292.58ZM320.56 296.17L320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17L320.56 296.17L320.56 296.17L320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Z',
          fill: Color(0xFF625D72),
        );
        c.text(
          d.pace,
          244.66,
          319.75,
          font: 'Sora',
          size: 17,
          weight: 600,
          color: Color(0xFF191923),
          spacing: -0.42,
          width: 31.59,
        );
        c.clip(244.66, 324.75, 81.34, 9.38, 0);
        c.text(
          '/KM TEMPO',
          244.66,
          331.75,
          font: 'Space Grotesk',
          size: 7.5,
          weight: 500,
          color: Color(0xFF4A4658),
          spacing: 0.38,
          width: 43.84,
        );
        c.unclip();
        c.box(21, 351.13, 314, 1, color: Color(0xFFE5E7EB));
        c.box(21, 358.13, 20, 20, radius: 10, color: Color(0x0D000000));
        c.path(
          'M28.48 371.13L28.48 365.13L29.48 365.13L29.48 371.13ZM30.48 373.13L30.48 363.13L31.48 363.13L31.48 373.13ZM26.48 369.13L26.48 367.13L27.48 367.13L27.48 369.13ZM32.48 371.13L32.48 365.13L33.48 365.13L33.48 371.13ZM34.48 369.13L34.48 367.13L35.48 367.13L35.48 369.13Z',
          fill: Color(0xFF46509E),
        );
        c.text(
          'ADAPTIVE MIX // ${d.spm} SPM',
          47,
          363.44,
          font: 'monospace',
          size: 7,
          weight: 600,
          color: Color(0xFF4A4658),
          spacing: 0.35,
          width: 104.67,
        );
        c.clip(47, 367.19, 104.67, 10.63, 0);
        c.text(
          d.pack,
          47,
          375.19,
          font: 'Space Grotesk',
          size: 8.5,
          weight: 500,
          color: Color(0xFF191923),
          width: 103.44,
          maxWidth: 150,
        );
        c.unclip();
        c.text(
          'STEPS ${d.steps} // 100HZ IMU',
          335,
          363.75,
          font: 'monospace',
          size: 7,
          weight: 400,
          color: Color(0xFF625D72),
          spacing: -0.17,
          align: 1,
          width: 100.66,
        );
        c.text(
          'stradio.app',
          292.52,
          375.5,
          font: 'Space Grotesk',
          size: 8,
          weight: 700,
          color: Color(0xFF191923),
          spacing: -0.2,
          width: 42.48,
        );
        c.unclip();
      },
    ),
  ],
);

/// auraWaveScene: generated from the HTML preview, 358 x 595.
final ShareCardScene auraWaveScene = ShareCardScene(
  width: 358,
  height: 595,
  layers: [
    ShareCardLayer(
      glass: const ShareGlass(0, 0, 358, 595, 32, 22, 1.9, 1),
      paint: (c, d) {
        c.box(
          0,
          0,
          358,
          595,
          radius: 32,
          gradient: const ShareGradient.linear(
            33.08,
            -15.43,
            324.92,
            610.43,
            [Color(0xDBFCF9F4), Color(0xC7F7F2EB), Color(0xD6FCF9F4)],
            [0, 0.65, 1],
          ),
          borderWidth: 1,
          borderColor: Color(0xE0FFFFFF),
          shadows: const [ShareShadow(Color(0x73000000), 0, 20, 50, -12)],
          insets: const [
            ShareShadow(Color(0xEBFFFFFF), 0, 2, 3, 0),
            ShareShadow(Color(0x1A46509E), 0, -2, 6, 0),
          ],
        );
        c.clip(0, 0, 358, 595, 32);
        c.box(
          1,
          1,
          356,
          593,
          gradient: const ShareGradient.linear(
            -83.69,
            139.4,
            439.69,
            453.6,
            [
              Color(0x8CFFFFFF),
              Color(0x00FFFFFF),
              Color(0x00000000),
              Color(0x00000000),
            ],
            [0, 0.5, 0.5, 1],
          ),
        );
        c.box(
          -39,
          -47,
          256,
          144,
          radius: 72,
          gradient: const ShareGradient.linear(
            28,
            -28,
            228,
            172,
            [Color(0x8DFFFFFF), Color(0x0DFFFFFF), Color(0x00FFFFFF)],
            [0, 0.45, 0.72],
          ),
          rotation: -0.3142,
        );
        c.clip(1, 530, 356, 64, 0);
        c.ribbon(146, 594, 210, 0.9);
        c.unclip();
        c.box(21, 77, 316, 1, color: Color(0x99DFD9CE));
        c.logo(
          21,
          21,
          32,
          40,
          shadow: const ShareShadow(Color(0x0D000000), 0, 1, 1, 0),
        );
        c.text(
          'Stradio',
          63,
          40,
          font: 'Sora',
          size: 20,
          weight: 400,
          color: Color(0xFF191923),
          spacing: -0.5,
          width: 71.92,
        );
        c.text(
          'Rhythm Biometrics',
          63,
          56,
          font: 'Inter',
          size: 11,
          weight: 400,
          color: Color(0xFF625D72),
          width: 97.72,
        );
        c.box(
          218.8,
          29,
          118.2,
          24,
          radius: 12,
          color: Color(0xFFEAE4DC),
          borderWidth: 1,
          borderColor: Color(0xFFDFD9CE),
        );
        c.box(229.8, 38, 6, 6, radius: 3, color: Color(0xFFFC745D));
        c.text(
          d.time,
          326,
          45,
          font: 'Inter',
          size: 11,
          weight: 600,
          color: Color(0xFF191923),
          spacing: 0.44,
          align: 1,
          width: 84.2,
          maxWidth: 80,
        );
        c.box(
          90.17,
          98,
          177.64,
          30,
          radius: 15,
          color: Color(0xFFFAF7F2),
          borderWidth: 1,
          borderColor: Color(0xFFDFD9CE),
        );
        c.path(
          'M107.25 116.5L107.25 109.5L108.42 109.5L108.42 116.5ZM109.59 118.83L109.59 107.17L110.75 107.17L110.75 118.83ZM104.92 114.17L104.92 111.83L106.09 111.83L106.09 114.17ZM111.92 116.5L111.92 109.5L113.09 109.5L113.09 116.5ZM114.25 114.17L114.25 111.83L115.42 111.83L115.42 114.17Z',
          fill: Color(0xFFB53D28),
        );
        c.text(
          'Average Stride Rhythm',
          123.19,
          117,
          font: 'Inter',
          size: 12,
          weight: 500,
          color: Color(0xFF625D72),
          width: 131.62,
        );
        c.text(
          d.spm,
          151.88,
          192,
          font: 'Sora',
          size: 58,
          weight: 700,
          color: Color(0xFF191923),
          spacing: -1.45,
          align: 0.5,
          width: 97.69,
        );
        c.text(
          'spm',
          206.72,
          192,
          font: 'Sora',
          size: 22,
          weight: 400,
          color: Color(0xFF625D72),
          width: 48.25,
          follow: true,
        );
        c.box(
          77.66,
          214,
          202.69,
          24,
          radius: 12,
          color: Color(0xFFFAF7F2),
          borderWidth: 1,
          borderColor: Color(0xA6FFFFFF),
          shadows: const [ShareShadow(Color(0x0D000000), 0, 1, 2, 0)],
        );
        c.box(90.66, 222, 8, 8, radius: 4, color: Color(0xFFA995DB));
        c.text(
          '${d.sync} Harmonic Groove Sync',
          187,
          230,
          font: 'Inter',
          size: 11,
          weight: 600,
          color: Color(0xFF191923),
          spacing: 0.44,
          align: 0.5,
          width: 160.68,
        );
        paintStems(
          c,
          d,
          count: 20,
          left: 29,
          step: 15.605,
          bottom: 350,
          minHeight: 20,
          maxHeight: 80,
          dark: false,
        );
        c.text(
          'Mile 1 • Warmup',
          29,
          369,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xFF3C3947),
          width: 77.78,
        );
        c.text(
          'Cadence Lock (${d.zone} spm)',
          203.71,
          369,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xFFA93726),
          align: 0.5,
          width: 140.26,
        );
        c.text(
          'Finish',
          300.64,
          369,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xFF3C3947),
          width: 28.36,
        );
        c.box(
          21,
          397,
          316,
          84,
          radius: 32,
          color: Color(0xA6FFFFFF),
          borderWidth: 1,
          borderColor: Color(0xD9FFFFFF),
          insets: const [ShareShadow(Color(0xD9FFFFFF), 0, 1, 1, 0)],
        );
        c.text(
          d.distance,
          82.33,
          439,
          font: 'Sora',
          size: 28,
          weight: 500,
          color: Color(0xFF191923),
          spacing: -0.7,
          align: 0.5,
          width: 58,
        );
        c.text(
          'Distance (km)',
          42.44,
          460,
          font: 'Inter',
          size: 12,
          weight: 500,
          color: Color(0xFF4A4658),
          width: 79.78,
        );
        c.text(
          d.duration,
          178.99,
          439,
          font: 'Sora',
          size: 28,
          weight: 500,
          color: Color(0xFF191923),
          spacing: -0.7,
          align: 0.5,
          width: 78.02,
        );
        c.text(
          'Duration',
          154.56,
          460,
          font: 'Inter',
          size: 12,
          weight: 500,
          color: Color(0xFF4A4658),
          width: 48.86,
        );
        c.text(
          d.pace,
          275.65,
          439,
          font: 'Sora',
          size: 28,
          weight: 500,
          color: Color(0xFF191923),
          spacing: -0.7,
          align: 0.5,
          width: 51.58,
        );
        c.text(
          'Pace (/km)',
          244.5,
          460,
          font: 'Inter',
          size: 12,
          weight: 500,
          color: Color(0xFF4A4658),
          width: 62.3,
        );
        c.path(
          'M27.75 526.25L24.75 526.25Q24.13 526.25 23.69 525.81Q23.25 525.37 23.25 524.75L23.25 519.5Q23.25 518.09 23.78 516.87Q24.32 515.64 25.23 514.73Q26.14 513.82 27.37 513.28Q28.59 512.75 30 512.75Q31.41 512.75 32.63 513.28Q33.86 513.82 34.77 514.73Q35.68 515.64 36.22 516.87Q36.75 518.09 36.75 519.5L36.75 524.75Q36.75 525.37 36.31 525.81Q35.87 526.25 35.25 526.25L32.25 526.25L32.25 520.25L35.25 520.25L35.25 519.5Q35.25 517.31 33.72 515.78Q32.19 514.25 30 514.25Q27.81 514.25 26.28 515.78Q24.75 517.31 24.75 519.5L24.75 520.25L27.75 520.25ZM26.25 521.75L24.75 521.75L24.75 524.75Q24.75 524.75 24.75 524.75Q24.75 524.75 24.75 524.75L26.25 524.75ZM33.75 521.75L33.75 524.75L35.25 524.75Q35.25 524.75 35.25 524.75Q35.25 524.75 35.25 524.75L35.25 521.75ZM26.25 521.75L26.25 521.75L24.75 521.75Q24.75 521.75 24.75 521.75Q24.75 521.75 24.75 521.75L24.75 521.75ZM33.75 521.75L35.25 521.75L35.25 521.75Q35.25 521.75 35.25 521.75Q35.25 521.75 35.25 521.75L33.75 521.75Z',
          fill: Color(0xFF625D72),
        );
        c.text(
          'Adaptive Audio Mix',
          47,
          515,
          font: 'Inter',
          size: 10,
          weight: 600,
          color: Color(0xFF4A4658),
          width: 94.02,
        );
        c.text(
          d.pack,
          47,
          529.5,
          font: 'Inter',
          size: 11,
          weight: 500,
          color: Color(0xFF191923),
          width: 133.45,
          maxWidth: 200,
        );
        c.box(273.78, 516.5, 6, 6, radius: 3, color: Color(0xB2191923));
        c.text(
          'stradio.app',
          283.78,
          523,
          font: 'Inter',
          size: 10,
          weight: 400,
          color: Color(0xB2191923),
          width: 53.22,
        );
        c.unclip();
      },
    ),
  ],
);

/// sonicDialScene: generated from the HTML preview, 358 x 590.75.
final ShareCardScene sonicDialScene = ShareCardScene(
  width: 358,
  height: 590.75,
  layers: [
    ShareCardLayer(
      glass: const ShareGlass(0, 0, 358, 590.75, 32, 22, 1.9, 1),
      paint: (c, d) {
        c.box(
          0,
          0,
          358,
          590.75,
          radius: 32,
          gradient: const ShareGradient.linear(
            -18.67,
            13.07,
            376.67,
            577.68,
            [Color(0xC7222230), Color(0xD6161620)],
            [0, 1],
          ),
          borderWidth: 1,
          borderColor: Color(0x57FFFFFF),
          shadows: const [ShareShadow(Color(0x4C191923), 0, 14, 36, -6)],
          insets: const [
            ShareShadow(Color(0x61FFFFFF), 0, 1.5, 1, 0),
            ShareShadow(Color(0x29A995DB), 0, -1.5, 4, 0),
          ],
        );
        c.clip(0, 0, 358, 590.75, 32);
        c.box(
          1,
          1,
          356,
          588.75,
          gradient: const ShareGradient.linear(
            -82.69,
            136.75,
            438.69,
            452,
            [
              Color(0x1AFFFFFF),
              Color(0x00FFFFFF),
              Color(0x0046509E),
              Color(0x3346509E),
            ],
            [0, 0.5, 0.5, 1],
          ),
        );
        c.box(
          -39,
          -47,
          256,
          144,
          radius: 72,
          gradient: const ShareGradient.linear(
            28,
            -28,
            228,
            172,
            [Color(0x98FFFFFF), Color(0x0EFFFFFF), Color(0x00FFFFFF)],
            [0, 0.45, 0.72],
          ),
          rotation: -0.3142,
        );
        c.box(21, 73, 316, 1, color: Color(0x1AFFFFFF));
        c.logo(
          21,
          21,
          32,
          40,
          shadow: const ShareShadow(Color(0x59FF765F), 0, 4, 12, 0),
        );
        c.text(
          'Stradio',
          63,
          40,
          font: 'Sora',
          size: 20,
          weight: 600,
          color: Color(0xFFFFFFFF),
          spacing: -0.5,
          width: 72.7,
        );
        c.text(
          'Rhythm Biometrics',
          63,
          56,
          font: 'Inter',
          size: 11,
          weight: 400,
          color: Color(0xB2FFFFFF),
          width: 97.72,
        );
        c.box(
          222.66,
          27.75,
          114.34,
          26.5,
          radius: 13.25,
          color: Color(0x1AFFFFFF),
          borderWidth: 1,
          borderColor: Color(0x33FFFFFF),
        );
        c.box(233.66, 38, 6, 6, radius: 3, color: Color(0xFFFF765F));
        c.text(
          d.time,
          326,
          44.75,
          font: 'Inter',
          size: 11,
          weight: 400,
          color: Color(0xFFFFFFFF),
          spacing: 0.28,
          align: 1,
          width: 80.34,
          maxWidth: 80,
        );
        paintStems(
          c,
          d,
          count: 15,
          left: 33,
          step: 20.607,
          bottom: 418.5,
          minHeight: 12,
          maxHeight: 36,
          dark: true,
        );
        c.text(
          'Warmup',
          33,
          432.5,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: Color(0x80FFFFFF),
          width: 35.72,
        );
        c.text(
          '${d.zone} spm resonance',
          184.26,
          432.5,
          font: 'Inter',
          size: 9,
          weight: 600,
          color: Color(0xFFFF765F),
          align: 0.5,
          width: 104.37,
        );
        c.text(
          'Sprint',
          299.8,
          432.5,
          font: 'Inter',
          size: 9,
          weight: 400,
          color: Color(0x80FFFFFF),
          width: 25.2,
        );
        c.box(
          21,
          456,
          316,
          63,
          radius: 31.5,
          color: Color(0x66000000),
          borderWidth: 1,
          borderColor: Color(0x26FFFFFF),
          insets: const [ShareShadow(Color(0x0D000000), 0, 2, 4, 0)],
        );
        c.text(
          d.distance,
          79.66,
          485,
          font: 'Sora',
          size: 20,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.5,
          align: 0.5,
          width: 42.43,
        );
        c.text(
          'Distance (km)',
          46.42,
          502,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xB2FFFFFF),
          width: 66.49,
        );
        c.box(133.33, 469, 1, 37, color: Color(0x1AFFFFFF));
        c.text(
          d.duration,
          179.5,
          485,
          font: 'Sora',
          size: 20,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.5,
          align: 0.5,
          width: 56.95,
        );
        c.text(
          'Duration',
          159.13,
          502,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xB2FFFFFF),
          width: 40.71,
        );
        c.box(232.66, 469, 1, 37, color: Color(0x1AFFFFFF));
        c.text(
          d.pace,
          278.82,
          485,
          font: 'Sora',
          size: 20,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.5,
          align: 0.5,
          width: 37.54,
        );
        c.text(
          'Pace (/km)',
          252.88,
          502,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xB2FFFFFF),
          width: 51.9,
        );
        c.box(
          87.52,
          90,
          182.97,
          30,
          radius: 15,
          color: Color(0x1AFFFFFF),
          borderWidth: 1,
          borderColor: Color(0x26FFFFFF),
          shadows: const [ShareShadow(Color(0x0D000000), 0, 1, 2, 0)],
        );
        c.path(
          'M104.6 108.5L104.6 101.5L105.77 101.5L105.77 108.5ZM106.94 110.83L106.94 99.17L108.1 99.17L108.1 110.83ZM102.27 106.17L102.27 103.83L103.44 103.83L103.44 106.17ZM109.27 108.5L109.27 101.5L110.44 101.5L110.44 108.5ZM111.6 106.17L111.6 103.83L112.77 103.83L112.77 106.17Z',
          fill: Color(0xFFFF765F),
        );
        c.text(
          'Cadence Resonance Dial',
          120.53,
          108.75,
          font: 'Inter',
          size: 11,
          weight: 500,
          color: Color(0xE6FFFFFF),
          spacing: 0.28,
          width: 136.95,
        );
        c.box(
          79.63,
          332,
          198.73,
          26.5,
          radius: 13.25,
          color: Color(0x1AFFFFFF),
          borderWidth: 1,
          borderColor: Color(0x33FFFFFF),
          shadows: const [ShareShadow(Color(0x40A995DB), 0, 0, 15, 0)],
        );
        c.box(
          92.63,
          341.25,
          8,
          8,
          radius: 4,
          color: Color(0xFFA995DB),
          shadows: const [ShareShadow(Color(0xFFA995DB), 0, 0, 8, 0)],
        );
        c.text(
          '${d.sync} Harmonic Groove Sync',
          187,
          349,
          font: 'Inter',
          size: 11,
          weight: 600,
          color: Color(0xFFFFFFFF),
          spacing: 0.28,
          align: 0.5,
          width: 156.73,
        );
        c.box(
          83,
          132,
          192,
          192,
          radius: 96,
          borderWidth: 1,
          borderColor: Color(0x1AFFFFFF),
          dashedBorder: true,
        );
        c.box(
          91,
          140,
          176,
          176,
          radius: 88,
          borderWidth: 1,
          borderColor: Color(0x4C46509E),
          shadows: const [ShareShadow(Color(0x4046509E), 0, 0, 25, 0)],
        );
        c.path(
          'M179 308.64C134.46 308.64 98.36 272.54 98.36 228C98.36 183.46 134.46 147.36 179 147.36C223.54 147.36 259.64 183.46 259.64 228C259.64 272.54 223.54 308.64 179 308.64Z',
          stroke: Color(0x14FFFFFF),
          strokeWidth: 7.68,
        );
        c.path(
          'M179 308.64C134.46 308.64 98.36 272.54 98.36 228C98.36 183.46 134.46 147.36 179 147.36C223.54 147.36 259.64 183.46 259.64 228C259.64 272.54 223.54 308.64 179 308.64Z',
          strokeGradient: const ShareGradient.linear(
            98.36,
            308.64,
            259.64,
            147.36,
            [Color(0xFFFF765F), Color(0xFFFC745D), Color(0xFFA995DB)],
            [0, 0.5, 1],
          ),
          strokeWidth: 8.64,
          round: true,
          dash: [506.69 * d.syncFraction, 507],
        );
        c.box(
          174,
          140,
          10,
          10,
          radius: 5,
          color: Color(0xFFFF765F),
          shadows: const [ShareShadow(Color(0xFFFF765F), 0, 0, 10, 0)],
        );
        c.box(
          257,
          224,
          8,
          8,
          radius: 4,
          color: Color(0xFFA995DB),
          shadows: const [ShareShadow(Color(0xFFA995DB), 0, 0, 8, 0)],
        );
        c.box(176, 308, 6, 6, radius: 3, color: Color(0x66FFFFFF));
        c.box(93, 225, 6, 6, radius: 3, color: Color(0x66FFFFFF));
        c.text(
          'CADENCE',
          151.44,
          186.63,
          font: 'Inter',
          size: 10,
          weight: 400,
          color: Color(0x80FFFFFF),
          spacing: 1,
          width: 55.09,
        );
        c.text(
          d.spm,
          178.99,
          237.63,
          font: 'Sora',
          size: 54,
          weight: 800,
          color: Color(0xFFFFFFFF),
          spacing: -1.35,
          align: 0.5,
          width: 91.92,
        );
        c.text(
          'SPM',
          163.16,
          258.63,
          font: 'Sora',
          size: 13,
          weight: 600,
          color: Color(0xBFFFFFFF),
          spacing: 0.65,
          width: 31.67,
        );
        c.text(
          'LOCKED CADENCE',
          136.03,
          276.88,
          font: 'Inter',
          size: 9,
          weight: 600,
          color: Color(0xFFFF765F),
          spacing: 0.23,
          width: 85.91,
        );
        c.box(21, 531, 316, 1, color: Color(0x1AFFFFFF));
        c.box(
          21,
          543.88,
          24,
          24,
          radius: 12,
          color: Color(0x1AFFFFFF),
          borderWidth: 1,
          borderColor: Color(0x26FFFFFF),
        );
        c.path(
          'M31.12 561.5L28.62 561.5Q28.11 561.5 27.74 561.14Q27.38 560.77 27.38 560.25L27.38 555.88Q27.38 554.71 27.82 553.68Q28.27 552.66 29.02 551.9Q29.78 551.15 30.8 550.7Q31.83 550.25 33 550.25Q34.17 550.25 35.2 550.7Q36.22 551.15 36.98 551.9Q37.73 552.66 38.18 553.68Q38.62 554.71 38.62 555.88L38.62 560.25Q38.62 560.77 38.26 561.14Q37.89 561.5 37.38 561.5L34.88 561.5L34.88 556.5L37.38 556.5L37.38 555.88Q37.38 554.05 36.1 552.78Q34.83 551.5 33 551.5Q31.17 551.5 29.9 552.78Q28.62 554.05 28.62 555.88L28.62 556.5L31.12 556.5ZM29.88 557.75L28.62 557.75L28.62 560.25Q28.62 560.25 28.62 560.25Q28.62 560.25 28.62 560.25L29.88 560.25ZM36.12 557.75L36.12 560.25L37.38 560.25Q37.38 560.25 37.38 560.25Q37.38 560.25 37.38 560.25L37.38 557.75ZM29.88 557.75L29.88 557.75L28.62 557.75Q28.62 557.75 28.62 557.75Q28.62 557.75 28.62 557.75L28.62 557.75ZM36.12 557.75L37.38 557.75L37.38 557.75Q37.38 557.75 37.38 557.75Q37.38 557.75 37.38 557.75L36.12 557.75Z',
          fill: Color(0xCCFFFFFF),
        );
        c.text(
          'ADAPTIVE AUDIO MIX',
          53,
          551,
          font: 'Inter',
          size: 9,
          weight: 600,
          color: Color(0x99FFFFFF),
          spacing: 0.45,
          width: 104.3,
        );
        c.text(
          d.pack,
          53,
          565.25,
          font: 'Inter',
          size: 11,
          weight: 600,
          color: Color(0xFFFFFFFF),
          width: 134.56,
          maxWidth: 170,
        );
        c.box(
          246.5,
          545.38,
          90.5,
          21,
          radius: 6,
          color: Color(0x16FFFFFF),
          borderWidth: 1,
          borderColor: Color(0x21FFFFFF),
        );
        c.box(255.5, 552.88, 6, 6, radius: 3, color: Color(0xD9FF765F));
        c.text(
          'stradio.app',
          267.5,
          559.38,
          font: 'Inter',
          size: 10,
          weight: 600,
          color: Color(0xD9FFFFFF),
          spacing: 0.5,
          width: 60.5,
        );
        c.unclip();
      },
    ),
  ],
);

/// minimalStrideScene: generated from the HTML preview, 358 x 546.75.
final ShareCardScene minimalStrideScene = ShareCardScene(
  width: 358,
  height: 546.75,
  layers: [
    ShareCardLayer(
      glass: const ShareGlass(0, 0, 358, 546.75, 32, 22, 1.9, 1),
      paint: (c, d) {
        c.box(
          0,
          0,
          358,
          546.75,
          radius: 32,
          gradient: const ShareGradient.linear(
            -8.33,
            5.84,
            366.33,
            540.91,
            [Color(0xC7222230), Color(0xD6161620)],
            [0, 1],
          ),
          borderWidth: 1,
          borderColor: Color(0x57FFFFFF),
          shadows: const [ShareShadow(Color(0x4C191923), 0, 14, 36, -6)],
          insets: const [
            ShareShadow(Color(0x61FFFFFF), 0, 1.5, 1, 0),
            ShareShadow(Color(0x29A995DB), 0, -1.5, 4, 0),
          ],
        );
        c.clip(0, 0, 358, 546.75, 32);
        c.box(
          1,
          1,
          356,
          544.75,
          gradient: const ShareGradient.linear(
            -71.46,
            109.35,
            427.46,
            435.4,
            [
              Color(0x1AFFFFFF),
              Color(0x00FFFFFF),
              Color(0x0046509E),
              Color(0x3346509E),
            ],
            [0, 0.5, 0.5, 1],
          ),
        );
        c.box(
          -39,
          -47,
          256,
          144,
          radius: 72,
          gradient: const ShareGradient.linear(
            28,
            -28,
            228,
            172,
            [Color(0x98FFFFFF), Color(0x0EFFFFFF), Color(0x00FFFFFF)],
            [0, 0.45, 0.72],
          ),
          rotation: -0.3142,
        );
        c.box(21, 73, 316, 1, color: Color(0x1AFFFFFF));
        c.logo(
          21,
          21,
          32,
          40,
          shadow: const ShareShadow(Color(0x59FF765F), 0, 4, 12, 0),
        );
        c.text(
          'Stradio',
          63,
          40,
          font: 'Sora',
          size: 20,
          weight: 600,
          color: Color(0xFFFFFFFF),
          spacing: -0.5,
          width: 72.7,
        );
        c.text(
          'Rhythm Biometrics',
          63,
          56,
          font: 'Inter',
          size: 11,
          weight: 400,
          color: Color(0xB2FFFFFF),
          width: 97.72,
        );
        c.box(
          222.66,
          27.75,
          114.34,
          26.5,
          radius: 13.25,
          color: Color(0x1AFFFFFF),
          borderWidth: 1,
          borderColor: Color(0x33FFFFFF),
        );
        c.box(233.66, 38, 6, 6, radius: 3, color: Color(0xFFFF765F));
        c.text(
          d.time,
          326,
          44.75,
          font: 'Inter',
          size: 11,
          weight: 400,
          color: Color(0xFFFFFFFF),
          spacing: 0.28,
          align: 1,
          width: 80.34,
          maxWidth: 80,
        );
        c.box(
          21,
          258.5,
          316,
          84.5,
          radius: 42.25,
          color: Color(0x4C000000),
          borderWidth: 1,
          borderColor: Color(0x1AFFFFFF),
        );
        c.text(
          'CADENCE RANGE CONSISTENCY',
          34,
          278.5,
          font: 'Inter',
          size: 10,
          weight: 600,
          color: Color(0x99FFFFFF),
          spacing: 0.5,
          width: 174.28,
        );
        c.text(
          'Δ ${d.zoneSpread} spm',
          324,
          278.5,
          font: 'Sora',
          size: 10,
          weight: 600,
          color: Color(0xE6FFFFFF),
          align: 1,
          width: 39.48,
        );
        c.text(
          d.rangeLow,
          34,
          316.5,
          font: 'monospace',
          size: 9,
          weight: 400,
          color: Color(0x66FFFFFF),
          width: 16.2,
        );
        c.text(
          'Warmup',
          34,
          331,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: Color(0x80FFFFFF),
          width: 31.75,
        );
        c.text(
          d.zone,
          183.68,
          316.5,
          font: 'monospace',
          size: 9,
          weight: 600,
          color: Color(0xFFFF765F),
          align: 0.5,
          width: 37.81,
        );
        c.text(
          'Lock Zone',
          163.8,
          331,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: Color(0xFFFF765F),
          width: 39.75,
        );
        c.text(
          d.rangeHigh,
          324,
          316.5,
          font: 'monospace',
          size: 9,
          weight: 400,
          color: Color(0x66FFFFFF),
          align: 1,
          width: 16.2,
        );
        c.text(
          'Sprint',
          301.59,
          331,
          font: 'Inter',
          size: 8,
          weight: 400,
          color: Color(0x80FFFFFF),
          width: 22.41,
        );
        paintRangeBar(c, d, 290.5);
        c.box(
          21,
          357,
          316,
          118,
          radius: 48,
          color: Color(0x66000000),
          borderWidth: 1,
          borderColor: Color(0x26FFFFFF),
          insets: const [ShareShadow(Color(0x0D000000), 0, 2, 4, 0)],
        );
        c.box(34, 417, 290, 1, color: Color(0x1AFFFFFF));
        c.text(
          d.distance,
          79.66,
          386,
          font: 'Sora',
          size: 19,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.47,
          align: 0.5,
          width: 40.31,
        );
        c.text(
          'Distance (km)',
          46.42,
          403,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xB2FFFFFF),
          width: 66.49,
        );
        c.box(133.33, 370, 1, 37, color: Color(0x1AFFFFFF));
        c.text(
          d.duration,
          179.49,
          386,
          font: 'Sora',
          size: 19,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.47,
          align: 0.5,
          width: 54.09,
        );
        c.text(
          'Duration',
          159.13,
          403,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xB2FFFFFF),
          width: 40.71,
        );
        c.box(232.66, 370, 1, 37, color: Color(0x1AFFFFFF));
        c.text(
          d.pace,
          278.82,
          386,
          font: 'Sora',
          size: 19,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.47,
          align: 0.5,
          width: 35.68,
        );
        c.text(
          'Pace (/km)',
          252.88,
          403,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xB2FFFFFF),
          width: 51.9,
        );
        c.text(
          d.stride,
          97.88,
          441,
          font: 'Sora',
          size: 16,
          weight: 700,
          color: Color(0xFFFFFFFF),
          spacing: -0.4,
          align: 0.5,
          width: 27.14,
        );
        c.text(
          'm',
          114.42,
          441,
          font: 'Sora',
          size: 11,
          weight: 400,
          color: Color(0xB2FFFFFF),
          spacing: -0.4,
          width: 10.25,
          follow: true,
        );
        c.text(
          'Stride Length',
          72.39,
          458,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xB2FFFFFF),
          width: 64.22,
        );
        c.box(183, 428, 1, 34, color: Color(0x1AFFFFFF));
        c.text(
          d.syncExact,
          254,
          441,
          font: 'Sora',
          size: 16,
          weight: 700,
          color: Color(0xFFA995DB),
          spacing: -0.4,
          align: 0.5,
          width: 49.05,
        );
        c.text(
          'Sync Integrity',
          220.69,
          457,
          font: 'Inter',
          size: 10,
          weight: 500,
          color: Color(0xB2FFFFFF),
          width: 66.61,
        );
        c.box(
          90.42,
          94,
          177.16,
          30,
          radius: 15,
          color: Color(0x1AFFFFFF),
          borderWidth: 1,
          borderColor: Color(0x26FFFFFF),
          shadows: const [ShareShadow(Color(0x0D000000), 0, 1, 2, 0)],
        );
        c.path(
          'M113.34 111.92Q112.29 111.92 111.48 111.25Q110.68 110.59 110.48 109.58L107.39 109.58Q107.21 109.98 106.85 110.22Q106.48 110.46 106.05 110.46Q105.43 110.46 105.01 110.04Q104.59 109.61 104.59 109Q104.59 108.39 105.01 107.96Q105.43 107.54 106.05 107.54Q106.48 107.54 106.85 107.78Q107.21 108.02 107.39 108.42L110.48 108.42Q110.68 107.41 111.48 106.75Q112.29 106.08 113.34 106.08Q114.55 106.08 115.4 106.94Q116.25 107.79 116.25 109Q116.25 110.21 115.4 111.06Q114.55 111.92 113.34 111.92ZM113.34 110.75Q114.07 110.75 114.58 110.24Q115.09 109.73 115.09 109Q115.09 108.27 114.58 107.76Q114.07 107.25 113.34 107.25Q112.61 107.25 112.1 107.76Q111.59 108.27 111.59 109Q111.59 109.73 112.1 110.24Q112.61 110.75 113.34 110.75Z',
          fill: Color(0xFFFF765F),
        );
        c.text(
          'Minimal Stride Cadence',
          123.44,
          112.75,
          font: 'Inter',
          size: 11,
          weight: 500,
          color: Color(0xE6FFFFFF),
          spacing: 0.28,
          width: 131.14,
        );
        c.text(
          d.spm,
          156.34,
          193,
          font: 'Sora',
          size: 64,
          weight: 800,
          color: Color(0xFFFFFFFF),
          spacing: -1.6,
          align: 0.5,
          width: 108.93,
        );
        c.text(
          'SPM',
          216.81,
          193,
          font: 'Sora',
          size: 16,
          weight: 700,
          color: Color(0xCCFFFFFF),
          spacing: 0.8,
          width: 39.28,
          follow: true,
        );
        c.box(28.86, 217.25, 6, 6, radius: 3, color: Color(0xFFFF765F));
        c.text(
          'AVERAGE CADENCE LOCK',
          42.86,
          224,
          font: 'Inter',
          size: 11,
          weight: 600,
          color: Color(0xFFFF765F),
          spacing: 0.28,
          width: 146.3,
        );
        c.text(
          '•',
          197.16,
          222.75,
          font: 'Inter',
          size: 10,
          weight: 400,
          color: Color(0x66FFFFFF),
          width: 5.62,
        );
        c.text(
          'Harmonic Sync ${d.syncExact}',
          210.78,
          224,
          font: 'Inter',
          size: 11,
          weight: 500,
          color: Color(0xFFA995DB),
          width: 118.35,
        );
        c.box(21, 487, 316, 1, color: Color(0x1AFFFFFF));
        c.box(
          21,
          499.88,
          24,
          24,
          radius: 12,
          color: Color(0x1AFFFFFF),
          borderWidth: 1,
          borderColor: Color(0x26FFFFFF),
        );
        c.path(
          'M31.12 517.5L28.62 517.5Q28.11 517.5 27.74 517.14Q27.38 516.77 27.38 516.25L27.38 511.88Q27.38 510.71 27.82 509.68Q28.27 508.66 29.02 507.9Q29.78 507.15 30.8 506.7Q31.83 506.25 33 506.25Q34.17 506.25 35.2 506.7Q36.22 507.15 36.98 507.9Q37.73 508.66 38.18 509.68Q38.62 510.71 38.62 511.88L38.62 516.25Q38.62 516.77 38.26 517.14Q37.89 517.5 37.38 517.5L34.88 517.5L34.88 512.5L37.38 512.5L37.38 511.88Q37.38 510.05 36.1 508.78Q34.83 507.5 33 507.5Q31.17 507.5 29.9 508.78Q28.62 510.05 28.62 511.88L28.62 512.5L31.12 512.5ZM29.88 513.75L28.62 513.75L28.62 516.25Q28.62 516.25 28.62 516.25Q28.62 516.25 28.62 516.25L29.88 516.25ZM36.12 513.75L36.12 516.25L37.38 516.25Q37.38 516.25 37.38 516.25Q37.38 516.25 37.38 516.25L37.38 513.75ZM29.88 513.75L29.88 513.75L28.62 513.75Q28.62 513.75 28.62 513.75Q28.62 513.75 28.62 513.75L28.62 513.75ZM36.12 513.75L37.38 513.75L37.38 513.75Q37.38 513.75 37.38 513.75Q37.38 513.75 37.38 513.75L36.12 513.75Z',
          fill: Color(0xCCFFFFFF),
        );
        c.text(
          'ADAPTIVE AUDIO MIX',
          53,
          507,
          font: 'Inter',
          size: 9,
          weight: 600,
          color: Color(0x99FFFFFF),
          spacing: 0.45,
          width: 104.3,
        );
        c.text(
          d.pack,
          53,
          521.25,
          font: 'Inter',
          size: 11,
          weight: 600,
          color: Color(0xFFFFFFFF),
          width: 134.56,
          maxWidth: 170,
        );
        c.box(
          246.5,
          501.38,
          90.5,
          21,
          radius: 6,
          color: Color(0x16FFFFFF),
          borderWidth: 1,
          borderColor: Color(0x21FFFFFF),
        );
        c.box(255.5, 508.88, 6, 6, radius: 3, color: Color(0xD9FF765F));
        c.text(
          'stradio.app',
          267.5,
          515.38,
          font: 'Inter',
          size: 10,
          weight: 600,
          color: Color(0xD9FFFFFF),
          spacing: 0.5,
          width: 60.5,
        );
        c.unclip();
      },
    ),
  ],
);
