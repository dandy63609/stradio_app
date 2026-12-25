import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../evaluation/run_metrics_calculator.dart';
import '../../l10n/stradio_strings.dart';
import '../../models/sound_pack.dart';
import 'photo_glass_scenes.dart';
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
  String get peak => _zone.max?.toString() ?? '--';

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

  int? get variationPercent => _variationPercent?.round();

  bool get isSteady {
    final v = _variationPercent;
    return v != null && v <= 8;
  }

  double get seconds => _metrics.activeDurationSeconds;

  /// Cadence at [count] evenly spaced moments of the run. Empty without steps.
  List<double> cadence(int count) =>
      ShareMetricFormat.sampleStems(_metrics, count: count);

  /// Pace of the fastest split. Null when there are no splits to compare.
  String? get bestPace => splits.length < 2
      ? null
      : clock(splits.map((s) => s.secondsPerKm).reduce(math.min));

  /// How steady the rhythm was, in one short sentence.
  String get rhythmLine {
    if (_metrics.averageCadenceSpm <= 0) {
      return tr('No steps recorded', 'Belum ada langkah');
    }
    final v = _variationPercent;
    if (v == null) return tr('Run too short to compare', 'Lari terlalu singkat');
    final rhythm = isSteady
        ? tr('Steady rhythm, varied by', 'Ritme stabil, variasi')
        : tr('Changing rhythm, varied by', 'Ritme berubah, variasi');
    return '$rhythm ±${v.round()}%';
  }

  String get stepsLine {
    final count = '$steps ${tr('steps', 'langkah')}';
    return stride == '--'
        ? count
        : '$count, $stride ${tr('m stride', 'm/langkah')}';
  }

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
  List<({double level, double rank})> bars(int count) => chart(count).bars;

  /// [bars] with the average cadence and the lock zone on the same height
  /// scale, so they can be drawn as lines behind the bars.
  ({
    List<({double level, double rank})> bars,
    double? average,
    ({double low, double high})? zone,
  })
  chart(int count) {
    final stems = ShareMetricFormat.sampleStems(_metrics, count: count);
    if (stems.isEmpty) return (bars: const [], average: null, zone: null);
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
      return (0.5 * (v - low) / (high - low) +
              0.5 * (slower + (equal - 1) / 2) / last)
          .clamp(0.0, 1.0);
    }

    final average = _metrics.averageCadenceSpm;
    final zoneLow = _zone.low?.toDouble();
    final zoneHigh = _zone.high?.toDouble();
    return (
      bars: [
        for (var i = 0; i < stems.length; i++)
          (level: level(stems[i]), rank: ranks[i]),
      ],
      average: average > 0 ? level(average) : null,
      zone: zoneLow == null || zoneHigh == null || zoneHigh - zoneLow < 1
          ? null
          : (low: level(zoneLow), high: level(zoneHigh)),
    );
  }

  /// Rows of the split tables. A run without splits becomes one row.
  late final List<ShareSplit> splits = [
    for (final split in _metrics.splits) _row(split),
    if (_metrics.splits.isEmpty &&
        _metrics.totalSteps > 0 &&
        _metrics.distanceKm > 0.01)
      _row(
        RunSplit(
          endKm: _metrics.distanceKm,
          lengthKm: _metrics.distanceKm,
          seconds: _metrics.activeDurationSeconds,
          steps: _metrics.totalSteps,
        ),
      ),
  ];

  ShareSplit _row(RunSplit split) => ShareSplit(
    km: split.lengthKm >= 1 && split.endKm == split.endKm.roundToDouble()
        ? '${split.endKm.round()}'
        : split.endKm.toStringAsFixed(_metrics.splits.isEmpty ? 2 : 1),
    secondsPerKm: split.secondsPerKm,
    quarterPaces: split.quarterPaces,
    pace: clock(split.secondsPerKm),
    time: clock(split.seconds),
    spm: '${split.cadenceSpm.round()}',
    sync:
        '${RunMetricsCalculator.calculateRhythmScore(actualSpm: split.cadenceSpm, targetBpm: _metrics.targetBpm).round()}%',
  );

  /// Duration as `32:40`, or `1:04:50` from one hour.
  String get totalTime => clock(_metrics.activeDurationSeconds);

  /// The distance as a headline: `10.98 kilometers`, or `340 meters`.
  (String, String) get headline {
    final km = _metrics.totalSteps > 0 ? _metrics.distanceKm : 0.0;
    return km < 1
        ? ('${(km * 1000).floor()}', tr('meters', 'meter'))
        : (distance, tr('kilometers', 'kilometer'));
  }

  static String clock(double seconds) {
    final total = seconds.round();
    String two(int value) => value.toString().padLeft(2, '0');
    final minutes = total ~/ 60;
    return minutes < 60
        ? '$minutes:${two(total % 60)}'
        : '${minutes ~/ 60}:${two(minutes % 60)}:${two(total % 60)}';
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

/// One row of a split table, ready to print.
class ShareSplit {
  const ShareSplit({
    required this.km,
    required this.secondsPerKm,
    required this.quarterPaces,
    required this.pace,
    required this.time,
    required this.spm,
    required this.sync,
  });

  final String km;
  final double secondsPerKm;
  final List<double> quarterPaces;
  final String pace;
  final String time;
  final String spm;
  final String sync;
}

/// Cadence band holding the middle half of the run.
class _LockZone {
  const _LockZone(this.low, this.high, this.max);

  factory _LockZone.of(RunSummaryMetrics m) {
    final sorted = m.cadenceBucketsSpm.where((v) => v > 0).toList()..sort();
    if (sorted.isEmpty) {
      if (m.averageCadenceSpm <= 0) {
        return const _LockZone(null, null, null);
      }
      final average = m.averageCadenceSpm.round();
      return _LockZone(average, average, average);
    }
    int at(double q) => sorted[((sorted.length - 1) * q).round()].round();
    return _LockZone(at(0.25), at(0.75), at(1));
  }

  final int? low;
  final int? high;
  final int? max;

  String get label =>
      low == null ? '--' : (low == high ? '$low' : '$low–$high');
}

class ShareCardLayer {
  const ShareCardLayer({
    required this.paint,
    this.glass,
    this.panes = const [],
  });

  /// One thick slab with a polished edge.
  final ShareGlass? glass;

  /// Thin panes that all frost the photo in the same way. They share a single
  /// blur, however many there are.
  final List<ShareGlass> panes;
  final void Function(ShareCardCanvas canvas, ShareCardData data) paint;
}

class ShareCardScene {
  const ShareCardScene({
    required this.width,
    required this.height,
    required this.layers,
    this.bleed = 90,
    this.usesPhoto = false,
  });

  final double width;
  final double height;

  /// Room around the card for shadows that fall outside it.
  final double bleed;

  /// True when the card is drawn on the app's runner photo.
  final bool usesPhoto;
  final List<ShareCardLayer> layers;
}

ShareCardScene photoGlassScene(PhotoGlassTemplateId id) => switch (id) {
  PhotoGlassTemplateId.classicWave => classicWaveScene,
  PhotoGlassTemplateId.orbitalNexus => orbitalNexusScene,
  PhotoGlassTemplateId.topoShard => topoShardScene,
};

/// Pictures used inside the scenes.
class ShareCardImages {
  const ShareCardImages._();

  static const logo = AssetImage('assets/images/stradio-logo.png');
  static const photo = AssetImage('assets/images/runner_bw_artsy_icm.jpg');

  /// Loaded at full size: Full Stride shows it as wide as the whole report.
  static const ribbon = AssetImage('assets/design/ribbon_tight_corner.png');
}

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
    this.pictureScale = 1,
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

  /// How much larger or smaller than its own size the scene is shown, so the
  /// stored picture gets exactly as many pixels as the screen needs.
  final double pictureScale;

  @override
  State<ShareCardView> createState() => _ShareCardViewState();
}

class _ShareCardViewState extends State<ShareCardView> {
  final Map<ImageProvider, ui.Image> _images = {};
  final Map<ImageStream, ImageStreamListener> _streams = {};

  late final SnapshotController _pictures = SnapshotController(
    allowSnapshotting: widget.reusePicture,
  );

  @override
  void didUpdateWidget(ShareCardView old) {
    super.didUpdateWidget(old);
    if (widget.scene.usesPhoto && !old.scene.usesPhoto) {
      _load(ShareCardImages.photo);
    }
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
    _load(ShareCardImages.logo);
    _load(ShareCardImages.ribbon);
    if (widget.scene.usesPhoto) _load(ShareCardImages.photo);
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
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        devicePixelRatio: media.devicePixelRatio * widget.pictureScale,
      ),
      child: _buildScene(context),
    );
  }

  Widget _buildScene(BuildContext context) {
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
              if (layer.panes.isNotEmpty && hasBackdrop)
                Positioned.fill(
                  child: ClipPath(
                    clipper: _PanesClipper(layer.panes),
                    child: BackdropFilter(
                      filter: layer.panes.first.filter,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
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
                      logo: _images[ShareCardImages.logo],
                      ribbon: _images[ShareCardImages.ribbon],
                      photo: _images[ShareCardImages.photo],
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

/// Keeps only what lies behind the panes of a card.
class _PanesClipper extends CustomClipper<Path> {
  const _PanesClipper(this.panes);

  final List<ShareGlass> panes;

  @override
  Path getClip(Size size) {
    final path = Path();
    for (final pane in panes) {
      path.addRRect(
        RRect.fromRectAndRadius(
          pane.rect,
          Radius.circular(pane.cornerRadius),
        ),
      );
    }
    return path;
  }

  @override
  bool shouldReclip(_PanesClipper old) => old.panes != panes;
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
    required this.photo,
  });

  final ShareCardLayer layer;
  final ShareCardData data;
  final double bleed;
  final bool hasBackdrop;
  final ui.Image? logo;
  final ui.Image? ribbon;
  final ui.Image? photo;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(bleed, bleed);
    layer.paint(
      ShareCardCanvas(
        canvas,
        logoImage: logo,
        ribbonImage: ribbon,
        photoImage: photo,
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
      old.photo != photo;
}
