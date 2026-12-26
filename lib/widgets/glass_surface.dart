import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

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
/// Built like a thick slab: a bevelled edge that bends the photo behind it,
/// light from the top left, and a tinted shadow underneath.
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
///
/// [bend] magnifies the photo around the middle of [bounds], so that its edges
/// show what lies that many pixels further in, as the rim of a lens does.
void _paintFrost(
  Canvas canvas,
  ui.Image? image,
  Rect bounds,
  Offset onScreen,
  Size screen, {
  double bend = 0,
}) {
  if (image == null) {
    canvas.drawRect(bounds, Paint()..color = const Color(0xFFEFE9DF));
    return;
  }
  const maxPhotoWidth = 480.0; // Width of the home screen column.
  final scale = math.max(
    math.min(screen.width, maxPhotoWidth) / image.width,
    screen.height / image.height,
  );
  if (bend > 0) {
    // At most half way in, or small buttons would show a single colour.
    final x = 1 / (1 - math.min(bend / bounds.width, 0.25) * 2);
    final y = 1 / (1 - math.min(bend / bounds.height, 0.25) * 2);
    canvas
      ..translate(bounds.center.dx, bounds.center.dy)
      ..scale(x, y)
      ..translate(-bounds.center.dx, -bounds.center.dy);
  }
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

/// Draws the whole panel into one picture and then reuses it. Soft shadows and
/// bent edges are expensive, and without this they would be recomputed on every
/// frame of any animation on screen.
///
/// The frosted photo depends on where the panel is. While a sheet slides, only
/// the photo is redrawn under a ready-made picture of everything else. Once the
/// panel rests, both are merged.
class _RenderGlassPanel extends RenderProxyBox {
  _RenderGlassPanel(this._look);

  static const double _shadowRoom = 56;
  static const double _tileShadowRoom = 20;

  _GlassLook _look;
  set look(_GlassLook value) {
    if (_look == value) return;
    _look = value;
    _dropPictures();
    markNeedsPaint();
  }

  /// Everything except the photo.
  ui.Image? _material;

  /// Photo and material together, valid at [_mergedAt].
  ui.Image? _merged;
  Offset? _mergedAt;
  Offset? _lastPosition;
  Size? _drawnSize;

  double get _room => _look.elevated
      ? _shadowRoom
      : _look.inset
      ? _tileShadowRoom
      : 0;

  /// Width of the rounded edge. Small buttons get a thinner one.
  double get _edge => (size.shortestSide * 0.12).clamp(4.0, 11.0);

  void _dropPictures() {
    _material?.dispose();
    _merged?.dispose();
    _material = null;
    _merged = null;
    _mergedAt = null;
  }

  @override
  void dispose() {
    _dropPictures();
    super.dispose();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!size.isEmpty) {
      if (_drawnSize != size) {
        _dropPictures();
        _drawnSize = size;
      }
      _paintPanel(context.canvas, offset);
    }
    super.paint(context, offset);
  }

  void _paintPanel(Canvas canvas, Offset offset) {
    if (!_look.frost) {
      _drawPicture(canvas, _material ??= _record(_paintMaterial), offset);
      return;
    }

    final position = localToGlobal(Offset.zero);
    final resting = position == _lastPosition;
    _lastPosition = position;

    if (_merged != null && _mergedAt != position) {
      _merged!.dispose();
      _merged = null;
    }
    if (_merged == null && resting) {
      _merged = _record((canvas) {
        _paintPhoto(canvas, Offset.zero & size, position, bendSteps: 24);
        _paintMaterial(canvas);
      });
      _mergedAt = position;
      _material?.dispose();
      _material = null;
    }
    if (_merged != null) {
      _drawPicture(canvas, _merged!, offset);
      return;
    }

    _paintPhoto(canvas, offset & size, position, bendSteps: 2);
    _drawPicture(canvas, _material ??= _record(_paintMaterial), offset);
    // Look again next frame, and merge if the panel has stopped moving.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) markNeedsPaint();
    });
  }

  void _drawPicture(Canvas canvas, ui.Image picture, Offset offset) {
    canvas.drawImageRect(
      picture,
      Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
      Rect.fromLTWH(
        offset.dx - _room,
        offset.dy - _room,
        picture.width / _look.pixelRatio,
        picture.height / _look.pixelRatio,
      ),
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  ui.Image _record(void Function(Canvas canvas) draw) {
    final ratio = _look.pixelRatio;
    final recorder = ui.PictureRecorder();
    draw(
      Canvas(recorder)
        ..scale(ratio)
        ..translate(_room, _room),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      ((size.width + _room * 2) * ratio).ceil(),
      ((size.height + _room * 2) * ratio).ceil(),
    );
    picture.dispose();
    return image;
  }

  /// The blurred photo, bent more and more towards the edge.
  void _paintPhoto(
    Canvas canvas,
    Rect bounds,
    Offset position, {
    required int bendSteps,
  }) {
    final shape = _look.radius.toRRect(bounds);
    for (var step = 0; step <= bendSteps; step++) {
      final depth = step / bendSteps;
      canvas
        ..save()
        ..clipRRect(shape.deflate(_edge * depth));
      _paintFrost(
        canvas,
        _look.image,
        bounds,
        position,
        _look.screen,
        bend: 72 * math.pow(1 - depth, 2).toDouble(),
      );
      canvas.restore();
    }
  }

  void _paintMaterial(Canvas canvas) {
    final rect = Offset.zero & size;
    final shape = _look.radius.toRRect(rect);
    if (_look.elevated || _look.inset) _paintShadow(canvas, shape);
    canvas
      ..save()
      ..clipRRect(shape);
    if (!_look.frost && !_look.inset) {
      canvas.drawRect(rect, Paint()..color = StradioColors.warmIvory);
    }
    _paintBody(canvas, rect);
    if (!_look.inset) _paintEdgeLight(canvas, rect, shape);
    canvas.restore();
    _paintRim(canvas, rect, shape);
  }

  /// Kept outside the shape so it never shows through the glass. Tinted plum,
  /// because a grey shadow makes the glass look dusty.
  void _paintShadow(Canvas canvas, RRect shape) {
    const tint = Color(0xFF2B2348);
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(shape.outerRect.inflate(_room))
          ..addRRect(shape),
      )
      ..drawRRect(
        _look.inset
            ? shape.deflate(5).shift(const Offset(0, 7))
            : shape.deflate(8).shift(const Offset(0, 20)),
        Paint()
          ..color = tint.withValues(alpha: _look.inset ? 0.13 : 0.24)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            _look.inset ? 5 : 15,
          ),
      )
      ..drawRRect(
        shape.shift(const Offset(0, 2)),
        Paint()
          ..color = tint.withValues(alpha: _look.inset ? 0.05 : 0.14)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..restore();
  }

  void _paintBody(Canvas canvas, Rect rect) {
    void wash(Gradient gradient) =>
        canvas.drawRect(rect, Paint()..shader = gradient.createShader(rect));
    const begin = Alignment.topLeft;
    const end = Alignment.bottomRight;

    if (_look.inset) {
      wash(
        const LinearGradient(
          begin: begin,
          end: end,
          stops: [0, 0.5, 1],
          colors: [Color(0x99FFFEFB), Color(0x52FBF8F4), Color(0x70FAF7F2)],
        ),
      );
      return;
    }
    // Large panels are made of thicker glass: they carry small text, and the
    // dark runner behind them must not swallow it.
    final thick = size.height > 300;
    wash(
      LinearGradient(
        begin: begin,
        end: end,
        stops: const [0, 0.42, 1],
        colors: thick
            ? const [Color(0xC2FFFDF9), Color(0xB0F9F5EF), Color(0xC2F7F2EB)]
            : const [Color(0x7AFFFDF9), Color(0x5EF7F2EB), Color(0x7AF7F2EB)],
      ),
    );
    // A breath of violet and rose, as light splits inside thick glass.
    wash(
      const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        stops: [0, 0.34, 0.66, 1],
        colors: [
          Color(0x1CA995DB),
          Color(0x00A995DB),
          Color(0x00E9A9B8),
          Color(0x12E9A9B8),
        ],
      ),
    );
  }

  /// Light caught inside the rounded edge. It fades inwards, strongest at the
  /// top left and, reflected, at the bottom right.
  void _paintEdgeLight(Canvas canvas, Rect rect, RRect shape) {
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(rect.inflate(_edge * 3))
        ..addRRect(shape),
      Paint()
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, _edge * 0.32)
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0, 0.3, 0.68, 1],
          colors: [
            Color(0xFFFFFFFF),
            Color(0x85FFFFFF),
            Color(0x1FFFFFFF),
            Color(0xF2FFFFFF),
          ],
        ).createShader(rect),
    );
  }

  /// Sharp outline: a hairline of light on top of a hairline of shade.
  void _paintRim(Canvas canvas, Rect rect, RRect shape) {
    canvas
      ..drawRRect(
        shape.inflate(0.3),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.6
          ..color = Color(_look.inset ? 0x142B2348 : 0x242B2348),
      )
      ..drawRRect(
        shape.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0, 0.32, 0.6, 1],
            colors: [
              Color(0xFFFFFFFF),
              Color(0xCCFFFFFF),
              Color(0x73FFFFFF),
              Color(0xF2FFFFFF),
            ],
          ).createShader(rect),
      );
  }
}
