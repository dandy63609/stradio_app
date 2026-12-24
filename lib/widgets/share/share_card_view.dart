import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../evaluation/run_metrics_calculator.dart';
import '../../l10n/stradio_strings.dart';
import '../../models/sound_pack.dart';
import 'share_card_canvas.dart';
import 'share_card_scenes.dart';
import 'share_template_models.dart';

/// Run values shown on the share cards. Everything here comes from the run;
/// a value that was not recorded shows as `--`.
class ShareCardData {
  ShareCardData({
    required RunSummaryMetrics metrics,
    required StradioSoundPack soundPack,
    required DateTime completedAt,
    AppLanguage language = AppLanguage.en,
  }) : this._(metrics, soundPack, completedAt, language, _LockZone.of(metrics));

  ShareCardData._(
    this._metrics,
    StradioSoundPack soundPack,
    DateTime completedAt,
    this._language,
    this._zone,
  ) : spm = ShareMetricFormat.avgSpm(_metrics),
      sync = ShareMetricFormat.syncPercentText(_metrics),
      syncExact = _metrics.totalSteps > 0
          ? '${_metrics.rhythmScorePercent.toStringAsFixed(1)}%'
          : '--%',
      distance = ShareMetricFormat.distanceShort(_metrics),
      duration = _metrics.formattedDuration,
      pace = ShareMetricFormat.paceShort(_metrics),
      stride = ShareMetricFormat.strideLengthMeters(_metrics)
          .replaceFirst(' m', ''),
      steps = ShareMetricFormat.formattedSteps(_metrics),
      pack = soundPack.title,
      time = _formatTime(completedAt, _language);

  final RunSummaryMetrics _metrics;
  final AppLanguage _language;
  final _LockZone _zone;

  final String spm;
  final String sync;
  final String syncExact;
  final String distance;
  final String duration;
  final String pace;
  final String stride;
  final String steps;
  final String pack;
  final String time;

  String get zone => _zone.label;
  String get zoneSpread =>
      _zone.low == null ? '--' : '${_zone.high! - _zone.low!}';
  String get peak => _zone.max?.toString() ?? '--';
  String get rangeLow => _zone.scaleLow?.toString() ?? '--';
  String get rangeHigh => _zone.scaleHigh?.toString() ?? '--';

  String get minimum => _zone.min?.toString() ?? '--';

  String tr(String english, String indonesian) =>
      _language == AppLanguage.id ? indonesian : english;

  /// How much cadence varied around its average, in percent.
  double? get _variationPercent {
    final values = _metrics.cadenceBucketsSpm.where((v) => v > 0).toList();
    if (values.length < 2) return null;
    final mean = values.reduce((a, b) => a + b) / values.length;
    final variance =
        values.map((v) => (v - mean) * (v - mean)).reduce((a, b) => a + b) /
        values.length;
    return math.sqrt(variance) / mean * 100;
  }

  String get variation {
    final v = _variationPercent;
    return v == null ? '' : '±${v.round()}%';
  }

  String get stability {
    final v = _variationPercent;
    if (v == null) return '--';
    return v <= 8 ? tr('STABLE', 'STABIL') : tr('VARIED', 'VARIATIF');
  }

  String get consistency {
    final v = _variationPercent;
    return v == null ? '--' : '${(100 - v).clamp(0, 100).round()}%';
  }

  String get grooveLine {
    if (_metrics.averageCadenceSpm <= 0) {
      return tr('No steps recorded', 'Belum ada langkah');
    }
    final mode = _metrics.averageCadenceSpm >= 130
        ? tr('Active', 'Lari')
        : tr('Walking', 'Jalan');
    return '$mode • $sync ${tr('in harmonic groove', 'selaras ritme')}';
  }

  /// Lock zone and average cadence as 0..1 positions between
  /// [rangeLow] and [rangeHigh].
  double get zoneStart => _zone.position(_zone.low?.toDouble());
  double get zoneEnd => _zone.position(_zone.high?.toDouble());
  double get averagePosition => _zone.position(
    _metrics.averageCadenceSpm > 0 ? _metrics.averageCadenceSpm : null,
  );

  double get syncFraction => _metrics.totalSteps > 0
      ? (_metrics.rhythmScorePercent / 100).clamp(0.0, 1.0)
      : 0.0;

  /// Cadence over the run as [count] bars.
  ///
  /// `level` (0..1) sets the height: half from the cadence itself, half from
  /// how it ranks within the run, so one slow warm-up does not flatten the
  /// rest. A faster part is never drawn lower than a slower one.
  /// `rank` (0..1) sets the colour, which keeps the preview's mix of accents
  /// even on a very steady run. Equal parts rank higher near the middle.
  List<({double level, double rank})> bars(int count) {
    final stems = ShareMetricFormat.sampleStems(_metrics, count: count);
    if (stems.isEmpty) return const [];
    final last = math.max(1, stems.length - 1);
    final low = stems.reduce(math.min);
    final high = stems.reduce(math.max);

    double fromMiddle(int i) => (i - (stems.length - 1) / 2).abs();
    final order = [for (var i = 0; i < stems.length; i++) i]
      ..sort((a, b) {
        final bySpeed = stems[a].compareTo(stems[b]);
        return bySpeed != 0 ? bySpeed : fromMiddle(b).compareTo(fromMiddle(a));
      });
    final ranks = List<double>.filled(stems.length, 0);
    for (var place = 0; place < order.length; place++) {
      ranks[order[place]] = place / last;
    }

    double level(double v) {
      if (high - low < 1) return 0.7;
      final slower = stems.where((s) => s < v).length;
      final equal = stems.where((s) => s == v).length;
      return 0.5 * (v - low) / (high - low) +
          0.5 * (slower + (equal - 1) / 2) / last;
    }

    return [
      for (var i = 0; i < stems.length; i++)
        (level: level(stems[i]), rank: ranks[i]),
    ];
  }

  static String _formatTime(DateTime t, AppLanguage language) {
    final now = DateTime.now();
    final isToday =
        t.year == now.year && t.month == now.month && t.day == now.day;
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final clock =
        '$hour:${t.minute.toString().padLeft(2, '0')} ${t.hour < 12 ? 'am' : 'pm'}';
    final today = language == AppLanguage.id ? 'Hari ini' : 'Today';
    return isToday ? '$today, $clock' : '${t.day}/${t.month}, $clock';
  }
}

/// Cadence band holding the middle half of the run.
class _LockZone {
  const _LockZone(this.low, this.high, this.min, this.max);

  factory _LockZone.of(RunSummaryMetrics m) {
    final sorted = m.cadenceBucketsSpm.where((v) => v > 0).toList()..sort();
    if (sorted.isEmpty) {
      if (m.averageCadenceSpm <= 0) {
        return const _LockZone(null, null, null, null);
      }
      final average = m.averageCadenceSpm.round();
      return _LockZone(average, average, average, average);
    }
    int at(double q) => sorted[((sorted.length - 1) * q).round()].round();
    return _LockZone(at(0.25), at(0.75), at(0), at(1));
  }

  final int? low;
  final int? high;
  final int? min;
  final int? max;

  String get label =>
      low == null ? '--' : (low == high ? '$low' : '$low–$high');

  /// Scale with a little room on both sides so the zone never fills the bar.
  int? get scaleLow => min == null ? null : min! - _margin;
  int? get scaleHigh => max == null ? null : max! + _margin;
  int get _margin => math.max(4, ((max! - min!) * 0.15).round());

  double position(double? spm) {
    final lo = scaleLow;
    final hi = scaleHigh;
    if (spm == null || lo == null || hi == null) return 0;
    return ((spm - lo) / (hi - lo)).clamp(0.0, 1.0);
  }
}

class ShareCardLayer {
  const ShareCardLayer({required this.paint, this.glass});

  final ShareGlass? glass;
  final void Function(ShareCardCanvas canvas, ShareCardData data) paint;
}

class ShareCardScene {
  const ShareCardScene({
    required this.width,
    required this.height,
    required this.layers,
    this.bleed = 90,
  });

  final double width;
  final double height;

  /// Room around the card for shadows that fall outside it.
  final double bleed;
  final List<ShareCardLayer> layers;
}

ShareCardScene stickerScene(StickerTemplateId id) => switch (id) {
  StickerTemplateId.auraWave => auraWaveScene,
  StickerTemplateId.sonicDial => sonicDialScene,
  StickerTemplateId.minimalStride => minimalStrideScene,
};

ShareCardScene photoGlassScene(PhotoGlassTemplateId id) => switch (id) {
  PhotoGlassTemplateId.classicWave => classicWaveScene,
  PhotoGlassTemplateId.orbitalNexus => orbitalNexusScene,
  PhotoGlassTemplateId.topoShard => topoShardScene,
};

/// Paints a [ShareCardScene] at its design size. Wrap it in a `FittedBox` to
/// scale it for other screens.
class ShareCardView extends StatefulWidget {
  const ShareCardView({
    super.key,
    required this.scene,
    required this.data,
    required this.semanticLabel,
    this.frosted = true,
    this.hasBackdrop = true,
    this.reusePicture = true,
  });

  final ShareCardScene scene;
  final ShareCardData data;
  final String semanticLabel;

  /// Turn off when nothing is behind the card (transparent export).
  final bool frosted;

  /// False when the card is saved without a photo. Photo Glass then gets a
  /// fill of its own.
  final bool hasBackdrop;

  /// Draws each layer once and reuses the picture while the card moves. Turn
  /// off while exporting, so the file is drawn at full resolution.
  final bool reusePicture;

  @override
  State<ShareCardView> createState() => _ShareCardViewState();
}

class _ShareCardViewState extends State<ShareCardView> {
  static const _logo = AssetImage('assets/images/stradio-logo.png');
  static const _ribbon = ResizeImage(
    AssetImage('assets/design/ribbon_tight_corner.png'),
    width: 640,
  );

  static const _orb = AssetImage('assets/images/harmonic_orb.jpg');

  final Map<ImageProvider, ui.Image> _images = {};
  final Map<ImageStream, ImageStreamListener> _streams = {};

  late final SnapshotController _pictures = SnapshotController(
    allowSnapshotting: widget.reusePicture,
  );

  @override
  void didUpdateWidget(ShareCardView old) {
    super.didUpdateWidget(old);
    _pictures.allowSnapshotting = widget.reusePicture;
    if (old.scene != widget.scene ||
        old.data != widget.data ||
        old.hasBackdrop != widget.hasBackdrop ||
        old.frosted != widget.frosted) {
      _pictures.clear();
    }
  }

  @override
  void initState() {
    super.initState();
    _load(_logo);
    _load(_ribbon);
    _load(_orb);
  }

  void _load(ImageProvider provider) {
    final stream = provider.resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener((info, _) {
      if (!mounted) {
        info.dispose();
        return;
      }
      setState(() {
        _images[provider]?.dispose();
        _images[provider] = info.image.clone();
      });
      _pictures.clear();
      info.dispose();
    }, onError: (_, _) {});
    _streams[stream] = listener;
    stream.addListener(listener);
  }

  @override
  void dispose() {
    _streams.forEach((stream, listener) => stream.removeListener(listener));
    for (final image in _images.values) {
      image.dispose();
    }
    _pictures.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = widget.scene;
    final bleed = scene.bleed;
    final hasBackdrop = widget.frosted && widget.hasBackdrop;
    return Semantics(
      image: true,
      label: widget.semanticLabel,
      child: SizedBox(
        width: scene.width,
        height: scene.height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final layer in scene.layers) ...[
              // Photo Glass (bevel > 0) without a photo is filled instead
              if (layer.glass case final glass?
                  when widget.frosted && (hasBackdrop || glass.bevel == 0)) ...[
                Positioned.fromRect(
                  rect: glass.rect,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(glass.radius),
                    child: BackdropFilter(
                      filter: glass.filter,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                if (glass.bevel > 0)
                  Positioned.fromRect(
                    rect: glass.rect,
                    child: ClipPath(
                      clipper: _BevelClipper(glass),
                      child: _BentPhoto(glass: glass),
                    ),
                  ),
              ],
              Positioned(
                left: -bleed,
                top: -bleed,
                right: -bleed,
                bottom: -bleed,
                child: SnapshotWidget(
                  controller: _pictures,
                  mode: SnapshotMode.permissive,
                  child: CustomPaint(
                    painter: _LayerPainter(
                      layer: layer,
                      data: widget.data,
                      bleed: bleed,
                      hasBackdrop: hasBackdrop,
                      logo: _images[_logo],
                      ribbon: _images[_ribbon],
                      orb: _images[_orb],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Keeps only the polished edge of a glass slab.
class _BevelClipper extends CustomClipper<Path> {
  const _BevelClipper(this.glass);

  final ShareGlass glass;

  @override
  Path getClip(Size size) {
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(glass.cornerRadius),
    );
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(shape)
      ..addRRect(shape.deflate(glass.bevel));
  }

  @override
  bool shouldReclip(_BevelClipper old) => old.glass != glass;
}

/// The photo behind the polished edge, bent as by the rim of a lens. Works like
/// Flutter's own `RawMagnifier`: the filter needs to know where it is painted,
/// which a `BackdropFilter` widget cannot tell it.
class _BentPhoto extends LeafRenderObjectWidget {
  const _BentPhoto({required this.glass});

  final ShareGlass glass;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBentPhoto(glass);

  @override
  void updateRenderObject(BuildContext context, _RenderBentPhoto renderObject) {
    renderObject.glass = glass;
  }
}

class _RenderBentPhoto extends RenderProxyBox {
  _RenderBentPhoto(this._glass);

  ShareGlass _glass;
  set glass(ShareGlass value) {
    if (_glass == value) return;
    _glass = value;
    markNeedsPaint();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void performLayout() {}

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  BackdropFilterLayer? get layer => super.layer as BackdropFilterLayer?;

  @override
  void paint(PaintingContext context, Offset offset) {
    final filter = _glass.edgeFilter(size.center(offset));
    final bent = layer ?? BackdropFilterLayer();
    bent.filter = filter;
    layer = bent;
    context.pushLayer(bent, super.paint, offset);
  }
}

class _LayerPainter extends CustomPainter {
  const _LayerPainter({
    required this.layer,
    required this.data,
    required this.bleed,
    required this.hasBackdrop,
    required this.logo,
    required this.ribbon,
    required this.orb,
  });

  final ShareCardLayer layer;
  final ShareCardData data;
  final double bleed;
  final bool hasBackdrop;
  final ui.Image? logo;
  final ui.Image? ribbon;
  final ui.Image? orb;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(bleed, bleed);
    layer.paint(
      ShareCardCanvas(
        canvas,
        logoImage: logo,
        ribbonImage: ribbon,
        orbImage: orb,
        hasBackdrop: hasBackdrop,
      ),
      data,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LayerPainter old) =>
      old.layer != layer ||
      old.data != data ||
      old.hasBackdrop != hasBackdrop ||
      old.logo != logo ||
      old.ribbon != ribbon ||
      old.orb != orb;
}

const _coral = Color(0xFFFF765F);
const _violet = Color(0xFFA995DB);

/// Chunky 15-bar equalizer of Classic Wave.
void paintClassicBars(ShareCardCanvas c, ShareCardData d) {
  const unit = 0.9444;
  final bars = d.bars(15);
  const left = 31.33;
  const top = 146.36;
  for (var i = 0; i < bars.length; i++) {
    final (:level, :rank) = bars[i];
    final h = (26 + 42 * level) * unit;
    final color = rank >= 0.68
        ? _coral
        : rank >= 0.3
        ? (i.isEven ? Colors.white.withValues(alpha: 0.86) : _violet)
        : Colors.white.withValues(alpha: 0.34 + 0.7 * rank);
    c.box(
      left + i * 20 * unit,
      top + 72 * unit - h,
      12 * unit,
      h,
      radius: 5 * unit,
      color: color,
    );
  }
}

/// Thin stems shared by Aura Wave (light) and Sonic Dial (dark).
void paintStems(
  ShareCardCanvas c,
  ShareCardData d, {
  required int count,
  required double left,
  required double step,
  required double bottom,
  required double minHeight,
  required double maxHeight,
  required bool dark,
}) {
  final bars = d.bars(count);
  for (var i = 0; i < bars.length; i++) {
    final (:level, :rank) = bars[i];
    final h = minHeight + (maxHeight - minHeight) * level;
    final accent = rank >= 0.85 ? _coral : (rank >= 0.55 ? _violet : null);
    final x = left + i * step;
    if (dark) {
      c.box(
        x,
        bottom - h,
        3.5,
        h,
        radius: 1.75,
        color: accent ?? Colors.white.withValues(alpha: 0.2),
        shadows: accent == null
            ? const []
            : [ShareShadow(accent.withValues(alpha: 0.55), 0, 0, 9, 0)],
      );
    } else {
      c.box(
        x,
        bottom - h,
        3.5,
        h,
        radius: 1.75,
        color: accent == null ? const Color(0xFFDFD9CE) : null,
        gradient: accent == null
            ? null
            : ShareGradient.linear(
                0,
                0,
                0,
                h,
                [accent, accent.withValues(alpha: 0.35)],
                const [0, 1],
              ),
      );
    }
  }
}

/// Minimal Stride cadence bar: lock zone plus a marker at the average.
void paintRangeBar(ShareCardCanvas c, ShareCardData d, double y) {
  const left = 34.0;
  const width = 290.0;
  final start = left + width * d.zoneStart;
  final end = math.max(start + 12, left + width * d.zoneEnd);
  c.clip(left, y, width, 12, 6);
  c.box(left, y, width, 12, color: Colors.white.withValues(alpha: 0.235));
  if (d.zoneEnd > 0) {
    c.box(
      start,
      y,
      end - start,
      12,
      radius: 6,
      gradient: ShareGradient.linear(
        0,
        0,
        end - start,
        0,
        const [_coral, Color(0xFFFC745D), _violet],
        const [0, 0.5, 1],
      ),
      shadows: const [ShareShadow(Color(0x99FF765F), 0, 0, 10, 0)],
    );
    c.box(
      left + width * d.averagePosition - 3,
      y,
      6,
      12,
      radius: 3,
      color: Colors.white,
      shadows: const [ShareShadow(Color(0x1A000000), 0, 4, 6, -1)],
    );
  }
  c.unclip();
}

/// Coral, violet, plum and sand in the proportions of the preview's chart.
Color summaryBarColor(double rank) => rank >= 0.74
    ? _coral
    : rank >= 0.42
    ? _violet
    : rank >= 0.15
    ? const Color(0xFF46509E)
    : const Color(0xFFDFD9CE);

/// 12 stems of the Cadence Summary chart.
void paintSummaryStems(ShareCardCanvas c, ShareCardData d) {
  final bars = d.bars(12);
  for (var i = 0; i < bars.length; i++) {
    final (:level, :rank) = bars[i];
    final h = 39.2 + 72.8 * level;
    final color = summaryBarColor(rank);
    c.box(
      53 + i * 25.5,
      385 - h,
      3.5,
      h,
      radius: 1.75,
      color: color,
      shadows: color == _coral
          ? const [ShareShadow(Color(0x66FF765F), 0, 0, 8, 0)]
          : const [],
    );
  }
}
