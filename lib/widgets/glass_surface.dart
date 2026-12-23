import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/stradio_theme.dart';

/// What the glass is standing in front of.
enum GlassBackdrop {
  /// The home screen runner photo. Uses a copy that was blurred ahead of time,
  /// so the phone never has to blur anything while drawing.
  runnerPhoto,

  /// A plain Warm Ivory screen, where blurring would change nothing.
  plain,
}

/// The one glass material used across STRADIO (values from the HTML preview).
///
/// It never uses `BackdropFilter`: a live blur is recomputed on every frame in
/// which anything on screen moves. The panel is drawn once and then reused.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(StradioRadii.tray),
    ),
    this.backdrop = GlassBackdrop.plain,
    this.elevated = true,
    this.padding = EdgeInsets.zero,
  }) : _inset = false;

  /// Tile that sits on top of another [GlassSurface].
  const GlassSurface.inset({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
    this.padding = EdgeInsets.zero,
  }) : _inset = true,
       backdrop = GlassBackdrop.plain,
       elevated = false;

  final Widget child;
  final BorderRadius borderRadius;
  final GlassBackdrop backdrop;
  final bool elevated;
  final EdgeInsetsGeometry padding;
  final bool _inset;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);

    if (MediaQuery.highContrastOf(context)) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: StradioColors.surfaceCard,
          borderRadius: borderRadius,
          border: Border.all(color: StradioColors.borderSubtle),
        ),
        child: ClipRRect(borderRadius: borderRadius, child: content),
      );
    }

    return _GlassPanel(
      borderRadius: borderRadius,
      inset: _inset,
      elevated: elevated,
      frost: !_inset && backdrop == GlassBackdrop.runnerPhoto,
      child: ClipRRect(borderRadius: borderRadius, child: content),
    );
  }
}

/// Loads the pre-blurred runner photo and rebuilds once it is ready.
mixin _FrostImage<T extends StatefulWidget> on State<T> {
  static const _provider = AssetImage('assets/images/runner_frost.png');

  ImageStream? _stream;
  ui.Image? frostImage;
  late final ImageStreamListener _listener = ImageStreamListener((info, _) {
    if (mounted) {
      setState(() {
        frostImage?.dispose();
        frostImage = info.image.clone();
      });
    }
    info.dispose();
  }, onError: (_, _) {});

  void loadFrost() {
    _stream ??= _provider.resolve(ImageConfiguration.empty)
      ..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    frostImage?.dispose();
    super.dispose();
  }
}

/// Draws [image] where the sharp photo sits on the home screen (BoxFit.cover,
/// aligned to the top centre), given the on-screen position of [bounds].
void _paintFrost(
  Canvas canvas,
  ui.Image? image,
  Rect bounds,
  Offset onScreen,
  Size screen,
) {
  canvas.drawRect(bounds, Paint()..color = const Color(0xFFEFE9DF));
  if (image == null) return;
  const maxPhotoWidth = 480.0; // Width of the home screen column.
  final scale = math.max(
    math.min(screen.width, maxPhotoWidth) / image.width,
    screen.height / image.height,
  );
  canvas.drawImageRect(
    image,
    Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
    Rect.fromLTWH(
      bounds.left - onScreen.dx + (screen.width - image.width * scale) / 2,
      bounds.top - onScreen.dy,
      image.width * scale,
      image.height * scale,
    ),
    Paint()..filterQuality = FilterQuality.medium,
  );
}

/// Full-area blurred runner photo, used behind dialogs on the home screen.
class RunnerFrost extends StatefulWidget {
  const RunnerFrost({super.key, this.child});

  final Widget? child;

  @override
  State<RunnerFrost> createState() => _RunnerFrostState();
}

class _RunnerFrostState extends State<RunnerFrost> with _FrostImage {
  @override
  void initState() {
    super.initState();
    loadFrost();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RunnerFrostPainter(frostImage),
    child: widget.child,
  );
}

class _RunnerFrostPainter extends CustomPainter {
  const _RunnerFrostPainter(this.image);

  final ui.Image? image;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _paintFrost(canvas, image, Offset.zero & size, Offset.zero, size);
  }

  @override
  bool shouldRepaint(_RunnerFrostPainter old) => old.image != image;
}

class _GlassPanel extends StatefulWidget {
  const _GlassPanel({
    required this.borderRadius,
    required this.inset,
    required this.elevated,
    required this.frost,
    required this.child,
  });

  final BorderRadius borderRadius;
  final bool inset;
  final bool elevated;
  final bool frost;
  final Widget child;

  @override
  State<_GlassPanel> createState() => _GlassPanelState();
}

class _GlassPanelState extends State<_GlassPanel> with _FrostImage {
  @override
  void initState() {
    super.initState();
    if (widget.frost) loadFrost();
  }

  @override
  Widget build(BuildContext context) => _GlassPanelPaint(
    look: (
      radius: widget.borderRadius,
      inset: widget.inset,
      elevated: widget.elevated,
      frost: widget.frost,
      image: frostImage,
      screen: widget.frost ? MediaQuery.sizeOf(context) : Size.zero,
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    ),
    child: widget.child,
  );
}

typedef _GlassLook = ({
  BorderRadius radius,
  bool inset,
  bool elevated,
  bool frost,
  ui.Image? image,
  Size screen,
  double pixelRatio,
});

class _GlassPanelPaint extends SingleChildRenderObjectWidget {
  const _GlassPanelPaint({required this.look, super.child});

  final _GlassLook look;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderGlassPanel(look);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderGlassPanel renderObject,
  ) => renderObject.look = look;
}

/// Renders shadow, fill and rim into one picture the first time, then reuses
/// that picture. Soft shadows and edge glows are expensive, and without this
/// they would be recomputed on every frame of any animation on screen.
///
/// The frosted photo depends on where the panel is, so it is drawn separately
/// underneath. That is one small image, which stays cheap while a sheet slides.
class _RenderGlassPanel extends RenderProxyBox {
  _RenderGlassPanel(this._look);

  static const double _shadowRoom = 48;

  _GlassLook _look;
  set look(_GlassLook value) {
    if (_look == value) return;
    _look = value;
    _dropCache();
    markNeedsPaint();
  }

  ui.Image? _cache;
  Size? _cachedSize;

  double get _room => _look.elevated ? _shadowRoom : 0;

  void _dropCache() {
    _cache?.dispose();
    _cache = null;
  }

  @override
  void dispose() {
    _dropCache();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!size.isEmpty) {
      if (_cache == null || _cachedSize != size) {
        _dropCache();
        _cache = _render();
        _cachedSize = size;
      }
      if (_look.frost) {
        final bounds = offset & size;
        context.canvas
          ..save()
          ..clipRRect(_look.radius.toRRect(bounds));
        _paintFrost(
          context.canvas,
          _look.image,
          bounds,
          localToGlobal(Offset.zero),
          _look.screen,
        );
        context.canvas.restore();
      }
      final image = _cache!;
      context.canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        Rect.fromLTWH(
          offset.dx - _room,
          offset.dy - _room,
          image.width / _look.pixelRatio,
          image.height / _look.pixelRatio,
        ),
        Paint()..filterQuality = FilterQuality.low,
      );
    }
    super.paint(context, offset);
  }

  ui.Image _render() {
    final ratio = _look.pixelRatio;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(ratio)
      ..translate(_room, _room);
    final rect = Offset.zero & size;
    final shape = _look.radius.toRRect(rect);

    if (_look.elevated) _paintShadow(canvas, shape);
    canvas
      ..save()
      ..clipRRect(shape);
    if (!_look.frost && !_look.inset) {
      canvas.drawRect(rect, Paint()..color = StradioColors.warmIvory);
    }
    _paintFill(canvas, rect);
    _paintTopLight(canvas, rect, shape);
    canvas.restore();
    canvas.drawRRect(
      shape.deflate(0.6),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.77),
    );

    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      ((size.width + _room * 2) * ratio).ceil(),
      ((size.height + _room * 2) * ratio).ceil(),
    );
    picture.dispose();
    return image;
  }

  /// Kept outside the shape so it never shows through the glass.
  void _paintShadow(Canvas canvas, RRect shape) {
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(shape.outerRect.inflate(_room))
          ..addRRect(shape),
      )
      ..drawRRect(
        shape.deflate(6).shift(const Offset(0, 16)),
        Paint()
          ..color = StradioColors.midnight.withValues(alpha: 0.16)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
      )
      ..drawRRect(
        shape.shift(const Offset(0, 3)),
        Paint()
          ..color = StradioColors.midnight.withValues(alpha: 0.07)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      )
      ..restore();
  }

  void _paintFill(Canvas canvas, Rect rect) {
    final fill = _look.inset
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0, 0.55, 1],
            colors: [Color(0x80FFFEFA), Color(0x4DF9F6F0), Color(0x6BFAF7F2)],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0, 0.46, 1],
            colors: [Color(0x7AFFFCF7), Color(0x42F5F0E8), Color(0x8AF5F0E8)],
          );
    canvas.drawRect(rect, Paint()..shader = fill.createShader(rect));
    if (_look.inset) return;
    const sheen = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: [0, 0.24, 0.48],
      colors: [Color(0x70FFFFFF), Color(0x1AFFFFFF), Color(0x00FFFFFF)],
    );
    canvas.drawRect(rect, Paint()..shader = sheen.createShader(rect));
  }

  void _paintTopLight(Canvas canvas, Rect rect, RRect shape) {
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(rect.inflate(20))
        ..addRRect(shape.deflate(1.2).shift(const Offset(0, 1.5))),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1),
    );
  }
}
