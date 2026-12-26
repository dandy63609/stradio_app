import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../theme/stradio_theme.dart';
import 'motion.dart';

/// Choices in a row with one glass lens that slides to the chosen one. The
/// choices keep their own size and look; the lens finds out where they are.
class GlassLensRow extends StatefulWidget {
  const GlassLensRow({
    super.key,
    required this.selected,
    required this.children,
    this.expand = false,
    this.dark = true,
    this.inset = 0,
  });

  final int selected;
  final List<Widget> children;

  /// All choices share the full width evenly.
  final bool expand;
  final bool dark;

  /// How much smaller the lens is than the area that can be tapped.
  final double inset;

  @override
  State<GlassLensRow> createState() => _GlassLensRowState();
}

class _GlassLensRowState extends State<GlassLensRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slide = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );
  final GlobalKey _row = GlobalKey();
  List<GlobalKey> _places = [];
  final _LensSpot _spot = _LensSpot();

  @override
  void didUpdateWidget(GlassLensRow old) {
    super.didUpdateWidget(old);
    if (old.children.length != widget.children.length) {
      // Other choices: there is no way from the old ones to the new ones.
      _spot.from = null;
      _slide.value = 1;
    } else if (old.selected != widget.selected) {
      _spot.from = _spot.now;
      if (StradioMotion.reduced(context)) {
        _slide.value = 1;
      } else {
        _slide
          ..value = 0
          ..animateWith(
            SpringSimulation(
              StradioMotion.glide,
              0,
              1,
              0,
              tolerance: const Tolerance(distance: 0.001, velocity: 0.01),
            ),
          );
      }
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  Rect? _placeOf(int index) {
    final row = _row.currentContext?.findRenderObject() as RenderBox?;
    final place =
        _places[index].currentContext?.findRenderObject() as RenderBox?;
    if (row == null || place == null || !place.hasSize) return null;
    return place.localToGlobal(Offset.zero, ancestor: row) & place.size;
  }

  @override
  Widget build(BuildContext context) {
    if (_places.length != widget.children.length) {
      _places = [for (final _ in widget.children) GlobalKey()];
    }
    return RepaintBoundary(
      child: CustomPaint(
        key: _row,
        painter: _LensPainter(
          slide: _slide,
          spot: _spot,
          target: () => _placeOf(widget.selected),
          dark: widget.dark,
          inset: widget.inset,
        ),
        child: Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (var i = 0; i < widget.children.length; i++)
              Flexible(
                fit: widget.expand ? FlexFit.tight : FlexFit.loose,
                child: KeyedSubtree(key: _places[i], child: widget.children[i]),
              ),
          ],
        ),
      ),
    );
  }
}

/// One choice in a [GlassLensRow]. Only its text colour changes; the lens shows
/// which one is chosen.
class GlassLensChoice extends StatelessWidget {
  const GlassLensChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.height,
    required this.padding,
    this.idleColor = const Color(0xADFFFFFF),
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;
  final double padding;
  final Color idleColor;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    inMutuallyExclusiveGroup: true,
    selected: selected,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: selected
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap();
            },
      child: SizedBox(
        height: height,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: padding),
          child: Center(
            widthFactor: 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AnimatedDefaultTextStyle(
                duration: StradioMotion.swap,
                curve: Curves.easeOut,
                style: StradioTypography.pillBadge(
                  color: selected ? StradioColors.textOnDark : idleColor,
                ).copyWith(fontSize: 12),
                child: Text(label, maxLines: 1),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Where the lens was painted last, and where its current way began.
class _LensSpot {
  Rect? from;
  Rect? now;
}

class _LensPainter extends CustomPainter {
  _LensPainter({
    required this.slide,
    required this.spot,
    required this.target,
    required this.dark,
    required this.inset,
  }) : super(repaint: slide);

  final AnimationController slide;
  final _LensSpot spot;
  final Rect? Function() target;
  final bool dark;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    // The choices are laid out by now, so their places are known.
    final to = target()?.deflate(inset);
    if (to == null) return;
    final rect = Rect.lerp(spot.from ?? to, to, slide.value)!;
    spot.now = rect;
    // Longer and flatter the faster it moves.
    final stretch = slide.isAnimating
        ? math.min(slide.velocity.abs() * 0.012, 0.1)
        : 0.0;
    paintGlassLens(
      canvas,
      Rect.fromCenter(
        center: rect.center,
        width: rect.width * (1 + stretch),
        height: rect.height * (1 - stretch / 2),
      ),
      dark: dark,
    );
  }

  @override
  bool shouldRepaint(_LensPainter old) => true;
}

void paintGlassLens(Canvas canvas, Rect rect, {required bool dark}) {
  final shape = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
  Paint sweep(List<Color> colors) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: const [0, 0.48, 1],
      colors: colors,
    ).createShader(rect);
  canvas
    ..drawRRect(
      shape,
      sweep(
        dark
            ? const [Color(0x57FFFFFF), Color(0x1AFFFFFF), Color(0x4DA995DB)]
            : const [Color(0xFF302E45), Color(0xFF191923), Color(0xFF2A2446)],
      ),
    )
    ..drawRRect(
      shape.deflate(0.6),
      sweep(const [Color(0xCCFFFFFF), Color(0x4DFFFFFF), Color(0x8CFFB5A6)])
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
}

/// On/off switch with a glass bead on a track that lights up.
class GlassSwitch extends StatefulWidget {
  const GlassSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    required this.onWord,
    required this.offWord,
  });

  final bool value;
  final ValueChanged<bool> onChanged;

  /// Read out by screen readers.
  final String label;

  /// Written on the track, so the switch does not depend on colour alone.
  final String onWord;
  final String offWord;

  @override
  State<GlassSwitch> createState() => _GlassSwitchState();
}

class _GlassSwitchState extends State<GlassSwitch>
    with SingleTickerProviderStateMixin {
  static const Size _size = Size(84, 40);
  static const double _travel = 44;

  late final AnimationController _slide = AnimationController.unbounded(
    vsync: this,
    value: widget.value ? 1 : 0,
  );

  @override
  void didUpdateWidget(GlassSwitch old) {
    super.didUpdateWidget(old);
    _settle(0);
  }

  void _settle(double velocity) {
    final end = widget.value ? 1.0 : 0.0;
    if (_slide.value == end && !_slide.isAnimating) return;
    if (StradioMotion.reduced(context)) {
      _slide.value = end;
      return;
    }
    _slide.animateWith(
      SpringSimulation(
        StradioMotion.glide,
        _slide.value,
        end,
        velocity == 0 && _slide.isAnimating ? _slide.velocity : velocity,
        tolerance: const Tolerance(distance: 0.002, velocity: 0.02),
      ),
    );
  }

  void _change(bool value) {
    if (value == widget.value) return;
    HapticFeedback.selectionClick();
    widget.onChanged(value);
  }

  void _drop(DragEndDetails details) {
    final velocity = (details.primaryVelocity ?? 0) / _travel;
    final on = velocity.abs() > 6 ? velocity > 0 : _slide.value > 0.5;
    if (on == widget.value) {
      _settle(velocity);
    } else {
      _change(on);
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: widget.value,
    label: widget.label,
    onTap: () => _change(!widget.value),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: () => _change(!widget.value),
      onHorizontalDragUpdate: (details) => _slide.value =
          (_slide.value + details.delta.dx / _travel).clamp(0.0, 1.0),
      onHorizontalDragEnd: _drop,
      onHorizontalDragCancel: () => _settle(0),
      // At least 48 high for the finger.
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        child: RepaintBoundary(
          child: CustomPaint(
            size: _size,
            painter: _SwitchPainter(
              _slide,
              onWord: widget.onWord,
              offWord: widget.offWord,
            ),
          ),
        ),
      ),
    ),
  );
}

class _SwitchPainter extends CustomPainter {
  _SwitchPainter(this.slide, {required this.onWord, required this.offWord})
    : super(repaint: slide);

  final AnimationController slide;
  final String onWord;
  final String offWord;

  void _word(Canvas canvas, String word, double x, Color color, Size size) {
    if (color.a == 0) return;
    final text = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: word,
        style: StradioTypography.pillBadge(color: color).copyWith(fontSize: 12),
      ),
    )..layout();
    text
      ..paint(
        canvas,
        Offset(x - text.width / 2, (size.height - text.height) / 2),
      )
      ..dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final track = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.height / 2),
    );
    final on = slide.value.clamp(0.0, 1.0);
    canvas
      ..drawRRect(track, Paint()..color = const Color(0xFFD5CDC2))
      ..drawRRect(
        track,
        Paint()
          ..shader = LinearGradient(
            colors: [
              for (final color in const [
                StradioColors.twilightPlum,
                StradioColors.rhythmViolet,
                StradioColors.sonicCoral,
              ])
                color.withValues(alpha: on),
            ],
          ).createShader(rect),
      );
    final knob = size.height;
    _word(
      canvas,
      onWord,
      (size.width - knob) / 2 + 2,
      Colors.white.withValues(alpha: (on * 2 - 1).clamp(0.0, 1.0)),
      size,
    );
    _word(
      canvas,
      offWord,
      (size.width + knob) / 2 - 2,
      StradioColors.textSecondary.withValues(
        alpha: (1 - on * 2).clamp(0.0, 1.0),
      ),
      size,
    );
    final stretch = slide.isAnimating
        ? math.min(slide.velocity.abs() * 0.014, 0.14)
        : 0.0;
    final radius = size.height / 2 + 2;
    final bead = Rect.fromCenter(
      center: Offset(
        size.height / 2 + (size.width - size.height) * slide.value,
        size.height / 2,
      ),
      width: radius * 2 * (1 + stretch),
      height: radius * 2 * (1 - stretch * 0.4),
    );
    canvas
      ..drawOval(
        bead.shift(const Offset(0, 2)).inflate(0.5),
        Paint()..color = StradioColors.midnight.withValues(alpha: 0.14),
      )
      ..drawOval(
        bead,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFFFF), Color(0xC4FFFFFF), Color(0xE6FFFFFF)],
          ).createShader(bead),
      )
      ..drawOval(
        bead.deflate(0.6),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = Colors.white,
      );
  }

  @override
  bool shouldRepaint(_SwitchPainter old) =>
      old.slide != slide || old.onWord != onWord || old.offWord != offWord;
}
