import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../evaluation/run_metrics_calculator.dart';
import '../../theme/stradio_theme.dart';

/// Top-level export modes in `ShareStudioScreen` (`docs/DESIGN.md` §8).
enum ShareExportMode { transparentSticker, photoGlass }

/// 3 Transparent Sticker templates (Format A: transparent PNG cutout).
/// Shown as Pace Wave, Split Dial and Full Stride; the ids are their old names.
enum StickerTemplateId { auraWave, sonicDial, minimalStride }

/// 3 Photo Glass 9:16 templates (Format B: 1080x1920 vertical canvas + auto-tint).
enum PhotoGlassTemplateId { classicWave, orbitalNexus, topoShard }

extension StickerTemplateLabel on StickerTemplateId {
  String get label => switch (this) {
    StickerTemplateId.auraWave => 'Pace Wave',
    StickerTemplateId.sonicDial => 'Split Dial',
    StickerTemplateId.minimalStride => 'Full Stride',
  };
}

extension PhotoGlassTemplateLabel on PhotoGlassTemplateId {
  String get label => switch (this) {
    PhotoGlassTemplateId.classicWave => 'Classic Wave',
    PhotoGlassTemplateId.orbitalNexus => 'Orbital Nexus',
    PhotoGlassTemplateId.topoShard => 'Topo Shard',
  };
}

/// Curated procedural ambient backdrops for `Photo Glass` (0 KB raster bloat).
class PhotoBackdropPreset {
  const PhotoBackdropPreset({
    required this.id,
    required this.label,
    required this.gradientColors,
    required this.tintSeed,
    this.icon = Icons.gradient_rounded,
    this.isNone = false,
    this.assetImagePath,
  });

  final String id;
  final String label;
  final List<Color> gradientColors;
  final Color tintSeed;
  final IconData icon;
  final bool isNone;
  final String? assetImagePath;

  static const PhotoBackdropPreset none = PhotoBackdropPreset(
    id: 'none',
    label: 'None',
    icon: Icons.layers_clear_outlined,
    gradientColors: [Colors.transparent, Colors.transparent],
    tintSeed: StradioColors.surfaceCard,
    isNone: true,
  );

  /// 12 curated brand & ambient swatches for custom 2-color gradient picking.
  static const List<Color> customPaletteColors = [
    StradioColors.midnight,
    Color(0xFF2D274B),
    StradioColors.twilightPlum,
    StradioColors.rhythmViolet,
    StradioColors.sonicCoral,
    StradioColors.textAccentDeep,
    Color(0xFF283A33),
    Color(0xFF4F6F60),
    Color(0xFF1E3C4C),
    Color(0xFF3A7385),
    Color(0xFFDFD5C8),
    StradioColors.surfaceCard,
  ];

  static const List<PhotoBackdropPreset> presets = [
    PhotoBackdropPreset(
      id: 'forest_trail',
      label: 'Trail',
      icon: Icons.park_rounded,
      gradientColors: [Color(0xFF283A33), Color(0xFF4F6F60), Color(0xFF9EB5A5)],
      tintSeed: Color(0xFF5A7352),
      assetImagePath: 'assets/images/forest_trail_backdrop.jpg',
    ),
    PhotoBackdropPreset(
      id: 'runner_icm',
      label: 'Runner',
      icon: Icons.directions_run_rounded,
      gradientColors: [Color(0xFFF3EDE3), Color(0xFFD8D0C4), Color(0xFF423E3B)],
      tintSeed: Color(0xFF8C847C),
      assetImagePath: 'assets/images/runner_bw_artsy_icm.jpg',
    ),
    PhotoBackdropPreset(
      id: 'morning_trail',
      label: 'Morning',
      icon: Icons.wb_twilight_rounded,
      gradientColors: [Color(0xFFDFD5C8), Color(0xFFC5B9D6), Color(0xFFE7B6A9)],
      tintSeed: Color(0xFFE7B6A9),
    ),
    PhotoBackdropPreset(
      id: 'forest_mist',
      label: 'Forest',
      icon: Icons.terrain_rounded,
      gradientColors: [Color(0xFF283A33), Color(0xFF4F6F60), Color(0xFF9EB5A5)],
      tintSeed: Color(0xFF6B8F7C),
    ),
    PhotoBackdropPreset(
      id: 'golden_dusk',
      label: 'Dusk',
      icon: Icons.nights_stay_rounded,
      gradientColors: [Color(0xFF2D2B4E), Color(0xFF5D538C), Color(0xFFD98773)],
      tintSeed: Color(0xFF9A7EC0),
    ),
    PhotoBackdropPreset(
      id: 'midnight_neon',
      label: 'Midnight',
      icon: Icons.dark_mode_rounded,
      gradientColors: [Color(0xFF151520), Color(0xFF2D274B), Color(0xFF46509E)],
      tintSeed: Color(0xFF6D74B8),
    ),
    PhotoBackdropPreset(
      id: 'ocean_breeze',
      label: 'Ocean',
      icon: Icons.water_drop_outlined,
      gradientColors: [Color(0xFF1E3C4C), Color(0xFF3A7385), Color(0xFFA4CED4)],
      tintSeed: Color(0xFF6BA6B5),
    ),
    PhotoBackdropPreset(
      id: 'solar_flare',
      label: 'Solar',
      icon: Icons.wb_sunny_outlined,
      gradientColors: [Color(0xFF4A2024), Color(0xFFB53D28), Color(0xFFFF7A59)],
      tintSeed: Color(0xFFFF7A59),
    ),
    PhotoBackdropPreset(
      id: 'alpine_frost',
      label: 'Alpine',
      icon: Icons.ac_unit_rounded,
      gradientColors: [Color(0xFFDCE6EE), Color(0xFFB8CADB), Color(0xFF8AA2BE)],
      tintSeed: Color(0xFFB8CADB),
    ),
    PhotoBackdropPreset(
      id: 'cyber_violet',
      label: 'Violet',
      icon: Icons.auto_awesome_rounded,
      gradientColors: [Color(0xFF2A1F4A), Color(0xFF6A56A8), Color(0xFFD0BCFF)],
      tintSeed: Color(0xFFA995DB),
    ),
  ];
}

/// Shared honest metric formatting helpers reused across all 6 share templates.
class ShareMetricFormat {
  const ShareMetricFormat._();

  static String avgSpm(RunSummaryMetrics m) =>
      m.averageCadenceSpm > 0 ? '${m.averageCadenceSpm.round()}' : '--';

  static String formattedSteps(RunSummaryMetrics m) {
    final raw = m.totalSteps.toString();
    final buf = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) buf.write(',');
      buf.write(raw[i]);
    }
    return buf.toString();
  }

  static String stepsPillLabel(RunSummaryMetrics m) =>
      '${formattedSteps(m)} steps';

  static String strideLengthMeters(RunSummaryMetrics m) {
    if (m.totalSteps <= 0 || m.distanceKm <= 0.0001) return '-- m';
    final meters = (m.distanceKm * 1000.0) / m.totalSteps;
    return '${meters.toStringAsFixed(2)} m';
  }

  static String cadenceDeltaSpm(RunSummaryMetrics m) {
    final (minSpm, maxSpm) = cadenceRange(m);
    if (minSpm == null || maxSpm == null) return '-- spm';
    return 'Δ ${(maxSpm - minSpm).abs()} spm';
  }

  static String syncPercentText(RunSummaryMetrics m) =>
      m.totalSteps > 0 ? '${m.rhythmScorePercent.round()}%' : '--%';

  static String distanceKm(RunSummaryMetrics m) =>
      '${m.distanceKm.toStringAsFixed(2)} km';

  static String distanceShort(RunSummaryMetrics m) =>
      m.distanceKm.toStringAsFixed(2);

  static String pace(RunSummaryMetrics m) {
    if (m.distanceKm <= 0.01 || m.activeDurationSeconds <= 0) return '--';
    final secPerKm = (m.activeDurationSeconds / m.distanceKm).round();
    final mins = secPerKm ~/ 60;
    final secs = (secPerKm % 60).toString().padLeft(2, '0');
    return '$mins:$secs /km';
  }

  static String paceShort(RunSummaryMetrics m) {
    if (m.distanceKm <= 0.01 || m.activeDurationSeconds <= 0) return '--';
    final secPerKm = (m.activeDurationSeconds / m.distanceKm).round();
    final mins = secPerKm ~/ 60;
    final secs = (secPerKm % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  static (int? minSpm, int? maxSpm) cadenceRange(RunSummaryMetrics m) {
    final valid = m.cadenceBucketsSpm.where((v) => v > 0).toList();
    if (valid.isEmpty) return (null, null);
    return (valid.reduce(math.min).round(), valid.reduce(math.max).round());
  }

  static String resonanceLabel(RunSummaryMetrics m) {
    if (m.averageCadenceSpm <= 0) return 'Ready to stride';
    if (m.averageCadenceSpm >= 130) return 'Stride Resonance Lock';
    return 'Steady Walking Flow';
  }

  /// Normalizes cadence buckets into a fixed bar count (returns empty list when no real steps).
  static List<double> sampleStems(RunSummaryMetrics m, {int count = 20}) {
    if (m.totalSteps <= 0) return const [];
    final valid = m.cadenceBucketsSpm.where((v) => v > 0).toList();
    if (valid.isEmpty) {
      if (m.averageCadenceSpm <= 0) return const [];
      // Short run before first 10s bucket closes: derive bars cleanly from real average cadence.
      return [
        for (var i = 0; i < count; i++)
          m.averageCadenceSpm *
              (0.92 + 0.08 * math.sin((i / math.max(1, count - 1)) * math.pi)),
      ];
    }
    if (valid.length == count) return valid;
    return [
      for (var i = 0; i < count; i++)
        _valueAt(valid, (i / math.max(1, count - 1)) * (valid.length - 1)),
    ];
  }

  /// Value at a fractional [position], blended from its two neighbours.
  static double _valueAt(List<double> values, double position) {
    final before = position.floor();
    final after = math.min(before + 1, values.length - 1);
    return values[before] +
        (values[after] - values[before]) * (position - before);
  }
}
