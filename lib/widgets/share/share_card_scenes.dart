import 'package:flutter/material.dart';

import 'share_card_canvas.dart';
import 'share_card_view.dart';

// Coordinates, fonts, colours and icon outlines of Topo Shard, measured from
// `docs/mockups/daylight-minimal-screens.html`. Change the preview first, then
// regenerate, so the app and the preview stay identical.

const _topoGlass = ShareGlass.crystal(0, 0, 356, 399.13, 0);

/// topoShardScene: generated from the HTML preview, 356 x 399.13.
final ShareCardScene topoShardScene = ShareCardScene(
  width: 356,
  height: 399.13,
  layers: [
    ShareCardLayer(
      glass: _topoGlass,
      paint: (c, d) {
        c.glassShadow(_topoGlass);
        c.glass(_topoGlass);
        c.clip(0, 0, 356, 399.13, 0);
        c.verticalText(
          'STRADIO ARCHITECTURAL BIO-RHYTHM // RESONANCE ${d.syncExact}',
          334.5,
          205.23,
          size: 7,
          spacing: 1.68,
          color: Color(0x1F191923),
        );
        c.box(21, 71, 314, 1, color: Color(0x99FFFFFF));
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
          color: Color(0xFF8C2513),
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
          color: Color(0xFF35313F),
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
          color: Color(0xFF35313F),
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
          color: Color(0xFFB8341D),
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
          color: Color(0xFF35313F),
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
        c.box(231.98, 92.63, 4, 4, radius: 2, color: Color(0xFF2F3780));
        c.text(
          'PEAK CADENCE ${d.peak}',
          318,
          95,
          font: 'monospace',
          size: 7.5,
          weight: 500,
          color: Color(0xFF2F3780),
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
          fill: Color(0xFF2F3780),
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
          color: Color(0xFF35313F),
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
          color: Color(0xFF8C2513),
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
          color: Color(0xFF35313F),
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
          color: Color(0x24FFFFFF),
          borderWidth: 1,
          borderColor: Color(0x73FFFFFF),
          insets: const [ShareShadow(Color(0x3817122B), 0, 2, 7, 0)],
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
        c.grid(28, 139.5, 300, 110, 24, 14, Color(0x2E2B2348));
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
          color: Color(0xFF8C2513),
          spacing: -0.17,
          width: 80.52,
        );
        c.unclip();
        c.glassTile(21, 281.75, 99.33, 61.38, 6);
        c.text(
          'DST',
          30,
          297,
          font: 'monospace',
          size: 7,
          weight: 600,
          color: Color(0xFF8C2513),
          spacing: 0.35,
          width: 13.66,
        );
        c.path(
          'M101.87 299L101.23 298.36L104.62 294.94L106.45 296.78L108.84 294.42L107.64 294.42L107.64 293.5L110.39 293.5L110.39 296.25L109.48 296.25L109.48 295.06L106.45 298.08L104.62 296.25Z',
          fill: Color(0xFF35313F),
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
          color: Color(0xFF2C2836),
          spacing: 0.38,
          width: 64.36,
        );
        c.unclip();
        c.glassTile(128.33, 281.75, 99.33, 61.38, 6);
        c.text(
          'TIME',
          137.33,
          297,
          font: 'monospace',
          size: 7,
          weight: 600,
          color: Color(0xFF2F3780),
          spacing: 0.35,
          width: 18.2,
        );
        c.path(
          'M211.76 292.12L211.76 291.21L214.51 291.21L214.51 292.12ZM212.68 297.17L213.6 297.17L213.6 294.42L212.68 294.42ZM213.14 292.58Q213.85 292.58 214.5 292.81Q215.16 293.04 215.73 293.48L216.37 292.84L217.01 293.48L216.37 294.12Q216.81 294.69 217.04 295.34Q217.26 296 217.26 296.71Q217.26 297.56 216.94 298.31Q216.61 299.06 216.05 299.62Q215.49 300.18 214.74 300.51Q213.99 300.83 213.14 300.83Q212.29 300.83 211.54 300.51Q210.79 300.18 210.23 299.62Q209.67 299.06 209.34 298.31Q209.01 297.56 209.01 296.71Q209.01 295.86 209.34 295.11Q209.67 294.36 210.23 293.8Q210.79 293.24 211.54 292.91Q212.29 292.58 213.14 292.58ZM213.14 299.92Q214.47 299.92 215.41 298.98Q216.35 298.04 216.35 296.71Q216.35 295.38 215.41 294.44Q214.47 293.5 213.14 293.5Q211.81 293.5 210.87 294.44Q209.93 295.38 209.93 296.71Q209.93 298.04 210.87 298.98Q211.81 299.92 213.14 299.92ZM213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Q213.14 296.71 213.14 296.71Z',
          fill: Color(0xFF35313F),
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
          color: Color(0xFF2C2836),
          spacing: 0.38,
          width: 36.53,
        );
        c.unclip();
        c.glassTile(235.66, 281.75, 99.34, 61.38, 6);
        c.text(
          'TEMPO',
          244.66,
          297,
          font: 'monospace',
          size: 7,
          weight: 600,
          color: Color(0xFF4B3590),
          spacing: 0.35,
          width: 22.76,
        );
        c.path(
          'M321.12 297.81L323.69 293.96L319.84 296.52Q319.53 296.73 319.51 297.16Q319.49 297.58 319.77 297.85Q320.04 298.13 320.48 298.12Q320.92 298.12 321.12 297.81ZM320.48 292.58Q321.16 292.58 321.78 292.77Q322.41 292.96 322.96 293.34L322.08 293.89Q321.71 293.69 321.3 293.6Q320.89 293.5 320.48 293.5Q318.96 293.5 317.88 294.57Q316.81 295.64 316.81 297.17Q316.81 297.65 316.95 298.12Q317.08 298.59 317.32 299L323.64 299Q323.91 298.56 324.03 298.09Q324.15 297.62 324.15 297.12Q324.15 296.71 324.05 296.32Q323.95 295.93 323.76 295.56L324.31 294.69Q324.65 295.23 324.85 295.84Q325.05 296.44 325.06 297.1Q325.07 297.75 324.91 298.35Q324.75 298.94 324.44 299.48Q324.32 299.69 324.1 299.8Q323.88 299.92 323.64 299.92L317.32 299.92Q317.08 299.92 316.86 299.8Q316.64 299.69 316.52 299.48Q316.22 298.97 316.06 298.39Q315.9 297.81 315.9 297.17Q315.9 296.22 316.26 295.38Q316.62 294.55 317.24 293.93Q317.87 293.31 318.7 292.94Q319.54 292.58 320.48 292.58ZM320.56 296.17L320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17L320.56 296.17L320.56 296.17L320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Q320.56 296.17 320.56 296.17Z',
          fill: Color(0xFF35313F),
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
          color: Color(0xFF2C2836),
          spacing: 0.38,
          width: 43.84,
        );
        c.unclip();
        c.box(21, 351.13, 314, 1, color: Color(0x99FFFFFF));
        c.box(21, 358.13, 20, 20, radius: 10, color: Color(0x0D000000));
        c.path(
          'M28.48 371.13L28.48 365.13L29.48 365.13L29.48 371.13ZM30.48 373.13L30.48 363.13L31.48 363.13L31.48 373.13ZM26.48 369.13L26.48 367.13L27.48 367.13L27.48 369.13ZM32.48 371.13L32.48 365.13L33.48 365.13L33.48 371.13ZM34.48 369.13L34.48 367.13L35.48 367.13L35.48 369.13Z',
          fill: Color(0xFF2F3780),
        );
        c.text(
          'ADAPTIVE MIX // ${d.spm} SPM',
          47,
          363.44,
          font: 'monospace',
          size: 7,
          weight: 600,
          color: Color(0xFF2C2836),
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
          color: Color(0xFF35313F),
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
