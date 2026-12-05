import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../evaluation/run_metrics_calculator.dart';
import '../../models/sound_pack.dart';
import '../../theme/stradio_theme.dart';
import 'share_template_models.dart';

/// Renders one of the 3 `Photo Glass` 9:16 P2 overlay templates (`docs/DESIGN.md` §8 & Mockups #01-#03):
/// - `Classic Wave`: Frosted 32px card + 4 outer corner anchor rings + Stradio header + 20 cadence stems
///   + 3 white frosted telemetry pods + bottom dual-layer filled acoustic ribbon crest.
/// - `Orbital Nexus`: Circular frosted orb with concentric dashed radar & 3D harmonic bell-curve mountain crest
///   interlocking with a 3-pod white frosted capsule dock + bottom ribbon wave.
/// - `Topo Shard`: Balanced architectural frosted matrix + 7-layer 3D topographic scanline ridge graph
///   + 3 icon-badged white frosted Bento pods (`DST`, `TIME`, `TEMPO`).
class PhotoGlassOverlayCard extends StatelessWidget {
  const PhotoGlassOverlayCard({
    super.key,
    required this.template,
    required this.metrics,
    required this.soundPack,
    required this.tintSeed,
  });

  final PhotoGlassTemplateId template;
  final RunSummaryMetrics metrics;
  final StradioSoundPack soundPack;
  final Color tintSeed;

  @override
  Widget build(BuildContext context) {
    final highContrast = MediaQuery.highContrastOf(context);
    final fill = buildPhotoGlassFill(
      tintSeed: tintSeed,
      highContrast: highContrast,
    );

    return switch (template) {
      PhotoGlassTemplateId.classicWave => _ClassicWaveGlassCard(
        metrics: metrics,
        soundPack: soundPack,
        fill: fill,
        highContrast: highContrast,
      ),
      PhotoGlassTemplateId.orbitalNexus => _OrbitalNexusGlassCard(
        metrics: metrics,
        soundPack: soundPack,
        fill: fill,
        highContrast: highContrast,
      ),
      PhotoGlassTemplateId.topoShard => _TopoShardGlassCard(
        metrics: metrics,
        soundPack: soundPack,
        fill: fill,
        highContrast: highContrast,
      ),
    };
  }
}

const _glassTextShadow = [
  Shadow(color: Color(0x55000000), blurRadius: 8, offset: Offset(0, 1)),
];

class _FrostedSurface extends StatelessWidget {
  const _FrostedSurface({
    super.key,
    required this.borderRadius,
    required this.fill,
    required this.highContrast,
    required this.padding,
    required this.child,
    this.width,
    this.height,
    this.clearOptical = false,
  });

  final BorderRadius borderRadius;
  final Color fill;
  final bool highContrast;
  final EdgeInsetsGeometry padding;
  final Widget child;
  final double? width;
  final double? height;
  final bool clearOptical;

  @override
  Widget build(BuildContext context) {
    if (highContrast) {
      return Container(
        width: width,
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: clearOptical ? StradioColors.midnight : StradioColors.surfaceCard,
          borderRadius: borderRadius,
          border: Border.all(
            color: clearOptical
                ? Colors.white.withValues(alpha: 0.35)
                : StradioColors.borderSubtle,
            width: 1.0,
          ),
        ),
        child: child,
      );
    }

    if (clearOptical) {
      // Luminous mirror-like optical glassmorphism: bright specular top-left catchlight
      // + clean backdrop-tinted sheen without dark grey muddiness.
      final tint = Color.lerp(Colors.white, fill, 0.35) ?? Colors.white;
      return ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              borderRadius: borderRadius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: const [0.0, 0.38, 0.72, 1.0],
                colors: [
                  Colors.white.withValues(alpha: 0.40),
                  tint.withValues(alpha: 0.16),
                  fill.withValues(alpha: 0.12),
                  Colors.white.withValues(alpha: 0.24),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.78),
                width: 1.35,
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: borderRadius,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: const Alignment(0.45, 0.55),
                          stops: const [0.0, 0.42, 1.0],
                          colors: [
                            Colors.white.withValues(alpha: 0.34),
                            Colors.white.withValues(alpha: 0.08),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(padding: padding, child: child),
              ],
            ),
          ),
        ),
      );
    }

    // Luminous daylight transparent glassmorphism (used by Topo Shard)
    final tint = Color.lerp(Colors.white, fill, 0.22) ?? Colors.white;
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: const [0.0, 0.45, 0.78, 1.0],
              colors: [
                Colors.white.withValues(alpha: 0.62),
                tint.withValues(alpha: 0.44),
                tint.withValues(alpha: 0.36),
                Colors.white.withValues(alpha: 0.54),
              ],
            ),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.80),
              width: 1.35,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: borderRadius,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: const Alignment(0.45, 0.55),
                        stops: const [0.0, 0.45, 1.0],
                        colors: [
                          Colors.white.withValues(alpha: 0.36),
                          Colors.white.withValues(alpha: 0.08),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// 1. Classic Wave (Phase 5 Editorial Clear Optical Glassmorphism):
/// Clear frosted 28px card + 4 outer corner anchor rings + white Stradio header & dark Groove Lock pill
/// + left 156 hero / right coral SPM + 15 rounded cadence bars + borderless 3-metric row
/// + dark smoked audio pill + bottom acoustic wave crest.
class _ClassicWaveGlassCard extends StatelessWidget {
  const _ClassicWaveGlassCard({
    required this.metrics,
    required this.soundPack,
    required this.fill,
    required this.highContrast,
  });

  final RunSummaryMetrics metrics;
  final StradioSoundPack soundPack;
  final Color fill;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final stems = ShareMetricFormat.sampleStems(metrics, count: 15);
    final (minSpm, maxSpm) = ShareMetricFormat.cadenceRange(metrics);
    final lockZoneLabel = (minSpm != null && maxSpm != null)
        ? 'LOCK ZONE $minSpm–$maxSpm SPM'
        : 'LOCK ZONE -- SPM';
    final statusBadgeText = metrics.totalSteps > 0
        ? '${ShareMetricFormat.syncPercentText(metrics)} GROOVE LOCK'
        : ShareMetricFormat.resonanceLabel(metrics);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        _FrostedSurface(
          key: const Key('photo_glass_classic_wave'),
          width: 282,
          borderRadius: BorderRadius.circular(28),
          fill: fill,
          highContrast: highContrast,
          clearOptical: true,
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header: White Stradio Badge + Smoked Groove Lock Pill
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Image.asset(
                                  'assets/images/stradio-logo.png',
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => Container(
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: StradioColors.sonicCoral,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Stradio',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: StradioTypography.headingSmall(
                                    fontSize: 15,
                                    color: Colors.white,
                                  ).copyWith(shadows: _glassTextShadow),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _DarkStatusPill(
                          text: statusBadgeText,
                          dotColor: StradioColors.sonicCoral,
                          uppercase: metrics.totalSteps > 0,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Hero Split Row: Big White SPM left + Coral SPM & Subtitle right
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              ShareMetricFormat.avgSpm(metrics),
                              style: StradioTypography.metricHero(
                                fontSize: 48,
                                color: Colors.white,
                              ).copyWith(
                                height: 0.95,
                                fontWeight: FontWeight.w700,
                                shadows: _glassTextShadow,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'SPM',
                                style: StradioTypography.headingSmall(
                                  fontSize: 15,
                                  color: StradioColors.sonicCoral,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: Text(
                                  'Average Stride Rhythm',
                                  maxLines: 1,
                                  style: StradioTypography.metricLabel(
                                    color: Colors.white.withValues(alpha: 0.85),
                                  ).copyWith(
                                    fontSize: 10.5,
                                    shadows: _glassTextShadow,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // 15 Rounded Vertical Cadence Bars + Zone Labels
                    SizedBox(
                      height: 52,
                      child: stems.isEmpty
                          ? Center(
                              child: Text(
                                'No cadence samples yet',
                                style: StradioTypography.metricLabel(
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                              ),
                            )
                          : _ClassicEditorialStems(stems: stems),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'WARMUP',
                          style: StradioTypography.microCap(
                            color: Colors.white.withValues(alpha: 0.78),
                          ).copyWith(fontSize: 8.5, letterSpacing: 0.5),
                        ),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              lockZoneLabel,
                              style: StradioTypography.microCap(
                                color: const Color(0xFFFF9C87),
                              ).copyWith(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ),
                        Text(
                          'FINISH',
                          style: StradioTypography.microCap(
                            color: Colors.white.withValues(alpha: 0.78),
                          ).copyWith(fontSize: 8.5, letterSpacing: 0.5),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Divider(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                    const SizedBox(height: 10),

                    // Borderless 3-Column Metrics Row
                    Row(
                      children: [
                        Expanded(
                          child: _EditorialMetricColumn(
                            label: 'DISTANCE',
                            value: ShareMetricFormat.distanceShort(metrics),
                            unit: ' km',
                            align: CrossAxisAlignment.start,
                          ),
                        ),
                        Expanded(
                          child: _EditorialMetricColumn(
                            label: 'DURATION',
                            value: metrics.formattedDuration,
                            align: CrossAxisAlignment.center,
                          ),
                        ),
                        Expanded(
                          child: _EditorialMetricColumn(
                            label: 'PACE',
                            value: ShareMetricFormat.paceShort(metrics),
                            unit: ' /km',
                            align: CrossAxisAlignment.end,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Dark Smoked Footer Pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF14141E).withValues(alpha: 0.50),
                        borderRadius: BorderRadius.circular(StradioRadii.full),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: _WhiteGlassFooterRow(soundPack: soundPack),
                    ),
                  ],
                ),
              ),

              // Bottom Dual-Layer Filled Acoustic Ribbon Wave
              const SizedBox(
                height: 22,
                child: CustomPaint(
                  painter: _BottomAcousticWaveCrestPainter(),
                ),
              ),
            ],
          ),
        ),
        const Positioned(top: -3, left: -3, child: _BoundingBoxCornerRing()),
        const Positioned(top: -3, right: -3, child: _BoundingBoxCornerRing()),
        const Positioned(bottom: -3, left: -3, child: _BoundingBoxCornerRing()),
        const Positioned(bottom: -3, right: -3, child: _BoundingBoxCornerRing()),
      ],
    );
  }
}

/// 2. Orbital Nexus (Phase 5 Editorial Clear Optical Glassmorphism):
/// Large circular optical glass orb (STRIDE RESONANCE + hero SPM + Harmonic Lock pill + glowing arc
/// + subtle bottom waves) paired with a detached 3-column clear optical glass bottom capsule
/// and 4 corner anchor circles.
class _OrbitalNexusGlassCard extends StatelessWidget {
  const _OrbitalNexusGlassCard({
    required this.metrics,
    required this.soundPack,
    required this.fill,
    required this.highContrast,
  });

  final RunSummaryMetrics metrics;
  final StradioSoundPack soundPack;
  final Color fill;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final progress = metrics.totalSteps > 0
        ? (metrics.rhythmScorePercent / 100.0).clamp(0.15, 0.96)
        : 0.0;
    final statusBadgeText = metrics.totalSteps > 0
        ? '${ShareMetricFormat.syncPercentText(metrics)} Harmonic Lock'
        : ShareMetricFormat.resonanceLabel(metrics);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        SizedBox(
          key: const Key('photo_glass_orbital_nexus'),
          width: 282,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Circular Clear Optical Glass Orb
              _FrostedSurface(
                width: 226,
                height: 226,
                borderRadius: BorderRadius.circular(StradioRadii.full),
                fill: fill,
                highContrast: highContrast,
                clearOptical: true,
                padding: EdgeInsets.zero,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _OrbitalResonanceRingPainter(
                          progress: progress,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'STRIDE RESONANCE',
                              maxLines: 1,
                              style: StradioTypography.microCap(
                                color: Colors.white.withValues(alpha: 0.86),
                              ).copyWith(
                                fontSize: 9.5,
                                letterSpacing: 1.2,
                                shadows: _glassTextShadow,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  ShareMetricFormat.avgSpm(metrics),
                                  style: StradioTypography.metricHero(
                                    fontSize: 48,
                                    color: Colors.white,
                                  ).copyWith(
                                    height: 0.95,
                                    fontWeight: FontWeight.w700,
                                    shadows: _glassTextShadow,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'SPM',
                                  style: StradioTypography.headingSmall(
                                    fontSize: 13,
                                    color: StradioColors.sonicCoral,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          _DarkStatusPill(
                            text: statusBadgeText,
                            dotColor: StradioColors.sonicCoral,
                            uppercase: false,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),

              // Detached Lower Optical Glass Capsule
              _FrostedSurface(
                width: 282,
                borderRadius: BorderRadius.circular(24),
                fill: fill,
                highContrast: highContrast,
                clearOptical: true,
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        children: [
                          Expanded(
                            child: _EditorialMetricColumn(
                              label: 'KM DIST',
                              value: ShareMetricFormat.distanceShort(metrics),
                              align: CrossAxisAlignment.center,
                              labelFirst: false,
                            ),
                          ),
                          VerticalDivider(
                            width: 12,
                            thickness: 1,
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                          Expanded(
                            child: _EditorialMetricColumn(
                              label: 'DURATION',
                              value: metrics.formattedDuration,
                              align: CrossAxisAlignment.center,
                              labelFirst: false,
                            ),
                          ),
                          VerticalDivider(
                            width: 12,
                            thickness: 1,
                            color: Colors.white.withValues(alpha: 0.22),
                          ),
                          Expanded(
                            child: _EditorialMetricColumn(
                              label: 'AVG /KM',
                              value: ShareMetricFormat.paceShort(metrics),
                              align: CrossAxisAlignment.center,
                              labelFirst: false,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Divider(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                    const SizedBox(height: 8),
                    _WhiteGlassFooterRow(soundPack: soundPack),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Positioned(top: 2, left: -4, child: _BoundingBoxCornerRing()),
        const Positioned(top: 2, right: -4, child: _BoundingBoxCornerRing()),
        const Positioned(bottom: -4, left: -4, child: _BoundingBoxCornerRing()),
        const Positioned(bottom: -4, right: -4, child: _BoundingBoxCornerRing()),
      ],
    );
  }
}

/// 3. Topo Shard (Mockup #03 - Balanced Architectural):
/// Architectural frosted card + Stradio Rhythm Matrix header + Hero SPM + 7-layer 3D Topographic Scanline
/// Ridge Graph (without cluttered Z-INDEX text boxes) + 3 icon-badged white frosted Bento pods (`DST`, `TIME`, `TEMPO`).
class _TopoShardGlassCard extends StatelessWidget {
  const _TopoShardGlassCard({
    required this.metrics,
    required this.soundPack,
    required this.fill,
    required this.highContrast,
  });

  final RunSummaryMetrics metrics;
  final StradioSoundPack soundPack;
  final Color fill;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final series = ShareMetricFormat.sampleStems(metrics, count: 9);

    return _FrostedSurface(
      key: const Key('photo_glass_topo_shard'),
      width: 284,
      borderRadius: BorderRadius.zero,
      fill: fill,
      highContrast: highContrast,
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Lockup: Stradio + TOPO SHARD subtitle + 100 HZ IMU pill
          _GlassBrandHeader(
            subtitle: 'TOPO SHARD',
            badgeText: '100 HZ IMU',
          ),
          const SizedBox(height: 8),
          Divider(
            height: 1,
            color: StradioColors.midnight.withValues(alpha: 0.08),
          ),
          const SizedBox(height: 8),

          // Hero Row: Big SPM on left + 1 clean resonance badge on right
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    ShareMetricFormat.avgSpm(metrics),
                    style: StradioTypography.metricHero(fontSize: 36),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'SPM',
                    style: StradioTypography.microCap(
                      color: StradioColors.textAccentDeep,
                    ),
                  ),
                ],
              ),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: StradioColors.glowVioletSoft,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: StradioColors.twilightPlum.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Text(
                    ShareMetricFormat.resonanceLabel(metrics),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: StradioTypography.microCap(
                      color: StradioColors.twilightPlum,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 7-Layer 3D Topographic Scanline Ridge Graph (clean, no floating Z-INDEX text boxes)
          Container(
            height: 88,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.zero,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.35),
              ),
            ),
            child: CustomPaint(
              painter: _TopoScanlineRidgePainter(series: series),
            ),
          ),
          const SizedBox(height: 10),

          // 3 Icon-Badged White Frosted Bento Metric Pods (DST, TIME, TEMPO)
          Row(
            children: [
              Expanded(
                child: _TopoBentoPod(
                  code: 'DST',
                  codeColor: StradioColors.textAccentDeep,
                  icon: Icons.trending_up_rounded,
                  value: ShareMetricFormat.distanceShort(metrics),
                  subtitle: 'Distance (km)',
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _TopoBentoPod(
                  code: 'TIME',
                  codeColor: StradioColors.twilightPlum,
                  icon: Icons.timer_outlined,
                  value: metrics.formattedDuration,
                  subtitle: 'Duration',
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _TopoBentoPod(
                  code: 'TEMPO',
                  codeColor: StradioColors.rhythmViolet,
                  icon: Icons.speed_rounded,
                  value: ShareMetricFormat.paceShort(metrics),
                  subtitle: 'Pace (/km)',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: StradioColors.midnight.withValues(alpha: 0.08),
          ),
          const SizedBox(height: 8),
          _GlassCardFooter(soundPack: soundPack),
        ],
      ),
    );
  }
}

class _GlassBrandHeader extends StatelessWidget {
  const _GlassBrandHeader({required this.subtitle, required this.badgeText});

  final String subtitle;
  final String badgeText;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/stradio-logo.png',
                height: 22,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: StradioColors.sonicCoral,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stradio',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StradioTypography.headingSmall(fontSize: 16),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StradioTypography.microCap(
                        color: StradioColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(StradioRadii.full),
            border: Border.all(color: Colors.white),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: StradioColors.sonicCoral,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                badgeText,
                style: StradioTypography.microCap(
                  color: StradioColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DarkStatusPill extends StatelessWidget {
  const _DarkStatusPill({
    required this.text,
    required this.dotColor,
    this.uppercase = true,
  });

  final String text;
  final Color dotColor;
  final bool uppercase;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF14141E).withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(StradioRadii.full),
        border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              uppercase ? text.toUpperCase() : text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: StradioTypography.microCap(
                color: Colors.white,
              ).copyWith(fontSize: 9.5, letterSpacing: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorialMetricColumn extends StatelessWidget {
  const _EditorialMetricColumn({
    required this.label,
    required this.value,
    required this.align,
    this.unit,
    this.labelFirst = true,
  });

  final String label;
  final String value;
  final String? unit;
  final CrossAxisAlignment align;
  final bool labelFirst;

  @override
  Widget build(BuildContext context) {
    final labelWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: StradioTypography.microCap(
        color: Colors.white.withValues(alpha: 0.72),
      ).copyWith(fontSize: 8.5, letterSpacing: 0.6, shadows: _glassTextShadow),
    );

    final valueWidget = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: value,
              style: StradioTypography.headingSmall(
                fontSize: 17,
                color: Colors.white,
              ).copyWith(
                fontWeight: FontWeight.w700,
                shadows: _glassTextShadow,
              ),
            ),
            if (unit != null)
              TextSpan(
                text: unit,
                style: StradioTypography.metricLabel(
                  color: Colors.white.withValues(alpha: 0.82),
                ).copyWith(fontSize: 10, shadows: _glassTextShadow),
              ),
          ],
        ),
        maxLines: 1,
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: align,
      children: labelFirst
          ? [labelWidget, const SizedBox(height: 2), valueWidget]
          : [valueWidget, const SizedBox(height: 2), labelWidget],
    );
  }
}

class _WhiteGlassFooterRow extends StatelessWidget {
  const _WhiteGlassFooterRow({required this.soundPack});

  final StradioSoundPack soundPack;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.headphones_rounded,
                size: 13,
                color: Colors.white.withValues(alpha: 0.90),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  soundPack.title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: StradioTypography.microCap(
                    color: Colors.white,
                  ).copyWith(
                    fontSize: 10,
                    letterSpacing: 0.5,
                    shadows: _glassTextShadow,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          'stradio.app',
          style: StradioTypography.metricLabel(
            color: Colors.white.withValues(alpha: 0.78),
          ).copyWith(fontSize: 10, shadows: _glassTextShadow),
        ),
      ],
    );
  }
}

class _TopoBentoPod extends StatelessWidget {
  const _TopoBentoPod({
    required this.code,
    required this.codeColor,
    required this.icon,
    required this.value,
    required this.subtitle,
  });

  final String code;
  final Color codeColor;
  final IconData icon;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.64),
            Colors.white.withValues(alpha: 0.46),
          ],
        ),
        borderRadius: BorderRadius.zero,
        border: Border.all(color: Colors.white.withValues(alpha: 0.78)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  code,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: StradioTypography.microCap(color: codeColor),
                ),
              ),
              Icon(icon, size: 12, color: StradioColors.textSecondary),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: StradioTypography.headingSmall(fontSize: 16),
            ),
          ),
          const SizedBox(height: 1),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              subtitle,
              style: StradioTypography.metricLabel(
                color: const Color(0xFF4A4658),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassCardFooter extends StatelessWidget {
  const _GlassCardFooter({required this.soundPack});

  final StradioSoundPack soundPack;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.82),
                  border: Border.all(color: Colors.white),
                ),
                child: const Icon(
                  Icons.headphones_rounded,
                  size: 13,
                  color: StradioColors.twilightPlum,
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Adaptive Audio Mix',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StradioTypography.microCap(
                        color: const Color(0xFF4A4658),
                      ),
                    ),
                    Text(
                      soundPack.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: StradioTypography.pillBadge(
                        color: StradioColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        const _StradioBrandWatermark(),
      ],
    );
  }
}

/// 4 outer bounding-box corner rings shown on Classic Wave & Orbital Nexus.
class _BoundingBoxCornerRing extends StatelessWidget {
  const _BoundingBoxCornerRing();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 11,
      height: 11,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.black.withValues(alpha: 0.22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.85),
          width: 1.6,
        ),
      ),
    );
  }
}

/// Dual-layer filled coral-violet wave crest along the bottom edge of Classic Wave & Orbital Nexus.
class _BottomAcousticWaveCrestPainter extends CustomPainter {
  const _BottomAcousticWaveCrestPainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final pathA = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.58)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.15,
        size.width * 0.48,
        size.height * 0.82,
        size.width * 0.72,
        size.height * 0.30,
      )
      ..quadraticBezierTo(
        size.width * 0.88,
        size.height * 0.05,
        size.width,
        size.height * 0.22,
      )
      ..lineTo(size.width, size.height)
      ..close();

    final paintA = Paint()
      ..shader = const LinearGradient(
        colors: [
          StradioColors.sonicCoral,
          Color(0xFFFC745D),
          StradioColors.rhythmViolet,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(pathA, paintA);

    final pathB = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.74)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.42,
        size.width * 0.56,
        size.height * 0.92,
        size.width * 0.80,
        size.height * 0.50,
      )
      ..quadraticBezierTo(
        size.width * 0.92,
        size.height * 0.32,
        size.width,
        size.height * 0.46,
      )
      ..lineTo(size.width, size.height)
      ..close();

    final paintB = Paint()
      ..shader = LinearGradient(
        colors: [
          StradioColors.twilightPlum.withValues(alpha: 0.82),
          StradioColors.rhythmViolet.withValues(alpha: 0.78),
          StradioColors.sonicCoral.withValues(alpha: 0.85),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(pathB, paintB);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Paints the luminous orbital progress arc, top coral apex node, and bottom acoustic
/// ribbon waves inside Orbital Nexus.
class _OrbitalResonanceRingPainter extends CustomPainter {
  const _OrbitalResonanceRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final ringRadius = size.width * 0.455;
    final ringRect = Rect.fromCircle(center: center, radius: ringRadius);

    // 1. Subtle orbit track
    canvas.drawCircle(
      center,
      ringRadius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // 2. Luminous Coral -> Violet -> White progress arc
    if (progress > 0) {
      final sweep = 2 * math.pi * progress;
      final arcPaint = Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: 2 * math.pi,
          transform: const GradientRotation(-math.pi / 2),
          colors: [
            StradioColors.sonicCoral,
            StradioColors.rhythmViolet,
            Colors.white.withValues(alpha: 0.85),
            StradioColors.sonicCoral,
          ],
          stops: const [0.0, 0.45, 0.78, 1.0],
        ).createShader(ringRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(ringRect, -math.pi / 2, sweep, false, arcPaint);
    }

    // 3. Glowing Sonic Coral node at 12 o'clock apex
    final apex = Offset(center.dx, center.dy - ringRadius);
    canvas.drawCircle(
      apex,
      6.5,
      Paint()..color = StradioColors.sonicCoral.withValues(alpha: 0.30),
    );
    canvas.drawCircle(apex, 4.5, Paint()..color = StradioColors.sonicCoral);

    // 4. Dual translucent acoustic wave ribbons along the lower orb edge
    void drawRibbon(double ampFactor, double phase, Color color, double strokeW) {
      final path = Path();
      const steps = 44;
      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final x = t * size.width;
        final y =
            size.height * 0.87 +
            math.sin(t * 2.6 * math.pi + phase) * (size.height * ampFactor);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round
          ..isAntiAlias = true,
      );
    }

    drawRibbon(0.022, 0.3, StradioColors.rhythmViolet.withValues(alpha: 0.78), 1.8);
    drawRibbon(0.018, 2.2, StradioColors.sonicCoral.withValues(alpha: 0.88), 1.6);
  }

  @override
  bool shouldRepaint(covariant _OrbitalResonanceRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Paints the 7-layer 3D Topographic Scanline Ridge Graph over a subtle technical grid (Mockup #03).
class _TopoScanlineRidgePainter extends CustomPainter {
  const _TopoScanlineRidgePainter({required this.series});

  final List<double> series;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    // 1. Subtle technical background grid
    final gridPaint = Paint()
      ..color = StradioColors.textSecondary.withValues(alpha: 0.14)
      ..strokeWidth = 0.7;
    for (var c = 1; c < 6; c++) {
      final x = (c / 6) * size.width;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var r = 1; r < 5; r++) {
      final y = (r / 5) * size.height;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Normalize cadence profile with a prominent center ridge peak
    final profile = series.isEmpty
        ? const [0.12, 0.15, 0.34, 0.68, 0.96, 0.74, 0.42, 0.18, 0.14]
        : [
            for (var i = 0; i < series.length; i++)
              ((series[i] - 90.0) / 100.0).clamp(0.15, 0.96),
          ];

    var apexIndex = 0;
    var maxVal = -1.0;
    for (var i = 0; i < profile.length; i++) {
      if (profile[i] > maxVal) {
        maxVal = profile[i];
        apexIndex = i;
      }
    }

    // 2. Draw 7 stacked topographic ridge lines
    const ridgeCount = 7;
    const mainRidge = 3;
    Offset? mainApexPoint;

    for (var r = 0; r < ridgeCount; r++) {
      final baseY = size.height * (0.20 + r * 0.115);
      final liftScale = size.height * (0.18 + (1.0 - (r - mainRidge).abs() * 0.18) * 0.16);
      final path = Path();
      final points = <Offset>[];

      for (var i = 0; i < profile.length; i++) {
        final t = i / math.max(1, profile.length - 1);
        final x = t * size.width;
        final bellWeight = math.sin(t * math.pi);
        final y = (baseY - profile[i] * liftScale * bellWeight).clamp(
          4.0,
          size.height - 3.0,
        );
        final pt = Offset(x, y);
        points.add(pt);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      if (r == mainRidge) {
        mainApexPoint = points[apexIndex];
        // Shaded gradient underbody beneath dominant coral ridge
        final fillPath = Path.from(path)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(
          fillPath,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                StradioColors.sonicCoral.withValues(alpha: 0.22),
                StradioColors.rhythmViolet.withValues(alpha: 0.08),
                Colors.transparent,
              ],
            ).createShader(Offset.zero & size),
        );
      }

      final isMain = r == mainRidge;
      final strokePaint = Paint()
        ..color = isMain
            ? StradioColors.sonicCoral
            : StradioColors.twilightPlum.withValues(
                alpha: (0.68 - (r - mainRidge).abs() * 0.14).clamp(0.24, 0.68),
              )
        ..style = PaintingStyle.stroke
        ..strokeWidth = isMain ? 2.3 : 1.1
        ..strokeJoin = StrokeJoin.miter
        ..isAntiAlias = true;
      canvas.drawPath(path, strokePaint);
    }

    // 3. Dashed vertical drop-line & apex coordinate dot
    if (mainApexPoint != null) {
      final dropPaint = Paint()
        ..color = StradioColors.sonicCoral.withValues(alpha: 0.75)
        ..strokeWidth = 1.0;
      var y = mainApexPoint.dy + 4;
      while (y < size.height - 2) {
        canvas.drawLine(
          Offset(mainApexPoint.dx, y),
          Offset(mainApexPoint.dx, math.min(y + 3, size.height - 2)),
          dropPaint,
        );
        y += 6;
      }

      canvas.drawCircle(
        mainApexPoint,
        3.5,
        Paint()..color = Colors.white,
      );
      canvas.drawCircle(
        mainApexPoint,
        3.5,
        Paint()
          ..color = StradioColors.sonicCoral
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TopoScanlineRidgePainter oldDelegate) =>
      oldDelegate.series != series;
}

/// Promotional STRADIO logo & wordmark stamp embedded on exported Photo Glass cards.
class _StradioBrandWatermark extends StatelessWidget {
  const _StradioBrandWatermark();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(StradioRadii.full),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.90),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/stradio-logo.png',
            height: 11,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: StradioColors.sonicCoral,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            'STRADIO',
            style: StradioTypography.microCap(
              color: StradioColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassicEditorialStems extends StatelessWidget {
  const _ClassicEditorialStems({required this.stems});

  final List<double> stems;

  @override
  Widget build(BuildContext context) {
    final maxVal = math.max(180.0, stems.reduce(math.max));
    final startIdx = stems.length >= 6 ? 2 : 0;
    final endIdx = stems.length >= 6 ? stems.length - 2 : stems.length;
    var peakIdx = startIdx;
    for (var i = startIdx + 1; i < endIdx; i++) {
      if (stems[i] > stems[peakIdx]) peakIdx = i;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < stems.length; i++)
          Builder(
            builder: (context) {
              final ratio = (stems[i] / maxVal).clamp(0.24, 1.0);
              final isEdge = i < 2 || i >= stems.length - 2;
              final isTransition = i == 2 || i == stems.length - 3;
              final Color barColor;
              if (i == peakIdx) {
                barColor = Colors.white.withValues(alpha: 0.94);
              } else if (isEdge || stems[i] < 115) {
                barColor = Colors.white.withValues(alpha: 0.52);
              } else if (isTransition || stems[i] < 152) {
                barColor = StradioColors.rhythmViolet.withValues(alpha: 0.88);
              } else {
                barColor = StradioColors.sonicCoral.withValues(alpha: 0.92);
              }

              return Container(
                width: 9.5,
                height: 50 * ratio,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(5),
                ),
              );
            },
          ),
      ],
    );
  }
}
