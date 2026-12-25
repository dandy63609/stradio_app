import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'motion.dart';

/// A number whose changed digits roll to their new value, the last one first.
/// Standing still it is an ordinary [Text].
class RollingNumber extends StatefulWidget {
  const RollingNumber(
    this.value, {
    super.key,
    required this.style,
    this.delay = Duration.zero,
  });

  final String value;
  final TextStyle style;

  /// Waits, for example until a sheet on top of it has gone.
  final Duration delay;

  @override
  State<RollingNumber> createState() => _RollingNumberState();
}

class _RollingNumberState extends State<RollingNumber>
    with SingleTickerProviderStateMixin {
  static const Duration _each = Duration(milliseconds: 320);
  static const Duration _gap = Duration(milliseconds: 50);

  late final AnimationController _roll = AnimationController(
    vsync: this,
    value: 1,
  );
  double _start = 0;
  late String _from = widget.value;

  @override
  void didUpdateWidget(RollingNumber old) {
    super.didUpdateWidget(old);
    if (old.value == widget.value) return;
    _from = old.value;
    if (StradioMotion.reduced(context)) {
      _roll.value = 1;
    } else {
      final digits = _digit.allMatches(widget.value).length;
      final total = widget.delay + _each + _gap * math.max(0, digits - 1);
      _start = widget.delay.inMicroseconds / total.inMicroseconds;
      _roll
        ..duration = total
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _roll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _roll,
    builder: (context, _) {
      final rolling = _roll.isAnimating;
      final text = Text(
        widget.value,
        style: rolling
            ? widget.style.copyWith(color: Colors.transparent)
            : widget.style,
      );
      if (!rolling) return text;
      return CustomPaint(
        foregroundPainter: _RollPainter(
          from: _from,
          to: widget.value,
          style: DefaultTextStyle.of(context).style.merge(widget.style),
          scaler: MediaQuery.textScalerOf(context),
          progress: math.max(0, (_roll.value - _start) / (1 - _start)),
          gap: _gap.inMilliseconds / _each.inMilliseconds,
        ),
        child: text,
      );
    },
  );
}

class _RollPainter extends CustomPainter {
  const _RollPainter({
    required this.from,
    required this.to,
    required this.style,
    required this.scaler,
    required this.progress,
    required this.gap,
  });

  final String from;
  final String to;
  final TextStyle style;
  final TextScaler scaler;
  final double progress;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) => paintRollingDigits(
    canvas,
    Offset.zero,
    from: from,
    to: to,
    style: style,
    scaler: scaler,
    progress: progress,
    gap: gap,
    lastFirst: true,
  );

  @override
  bool shouldRepaint(_RollPainter old) => old.progress != progress;
}

final RegExp _digit = RegExp('[0-9]');

/// Paints [to] with its top left corner at [origin], every digit on its way
/// from [from]. Each digit starts [gap] after its neighbour, measured in the
/// time one digit takes. With [fullTurn] a digit that stays the same turns once
/// around.
void paintRollingDigits(
  Canvas canvas,
  Offset origin, {
  required String from,
  required String to,
  required TextStyle style,
  required double progress,
  required double gap,
  TextScaler scaler = TextScaler.noScaling,
  bool lastFirst = false,
  bool fullTurn = false,
}) {
  TextPainter layout(String text) => TextPainter(
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    text: TextSpan(text: text, style: style),
  )..layout();

  final whole = layout(to);
  if (progress >= 1) {
    whole
      ..paint(canvas, origin)
      ..dispose();
    return;
  }
  final height = whole.height;
  final padded = from.padLeft(to.length, '0');
  final old = padded.substring(padded.length - to.length);
  final glyphs = <String, TextPainter>{};
  TextPainter glyph(String text) => glyphs[text] ??= layout(text);

  // Digits differ in width, so their places move from the old to the new ones.
  final before = layout(old);
  double middle(TextPainter text, int i) {
    double at(int offset) => offset == to.length
        ? text.width
        : text.getOffsetForCaret(TextPosition(offset: offset), Rect.zero).dx;
    return (at(i) + at(i + 1)) / 2;
  }

  // The last digit keeps its distance to the unit behind the number.
  final shift = fullTurn ? whole.width - before.width : 0.0;
  // Only digits take their turn, not the letters of a unit.
  final last = _digit.allMatches(to).length - 1;
  var order = lastFirst ? last : 0;
  final each = 1 / (1 + gap * math.max(0, last));
  final area = Rect.fromLTRB(
    origin.dx - height * 0.4,
    origin.dy - height * 0.1,
    origin.dx + whole.width + height * 0.4,
    origin.dy + height * 1.1,
  );
  // Fades the digits at the top and bottom, as on a wheel.
  canvas.saveLayer(area, Paint());
  for (var i = 0; i < to.length; i++) {
    final start = int.tryParse(old[i]);
    final end = int.tryParse(to[i]);
    final turns = start == null || end == null
        ? 0
        : (end - start) % 10 == 0
        ? (fullTurn ? 10 : 0)
        : (end - start) % 10;
    final delay = gap * each * order;
    if (end != null) order += lastFirst ? -1 : 1;
    final t = StradioMotion.out.transform(
      ((progress - delay) / each).clamp(0.0, 1.0),
    );
    final center =
        origin.dx +
        ui.lerpDouble(shift + middle(before, i), middle(whole, i), t)!;
    void put(String text, double steps) {
      final painter = glyph(text);
      painter.paint(
        canvas,
        Offset(center - painter.width / 2, origin.dy + steps * height),
      );
    }

    if (turns == 0) {
      put(to[i], 0);
      continue;
    }
    final at = turns * t;
    final below = at.floor();
    put('${(start! + below) % 10}', below - at);
    if (below < turns) put('${(start + below + 1) % 10}', below + 1 - at);
  }
  const edge = 0.18;
  canvas
    ..drawRect(
      // Past the edges, or a thin line of the digits stays there.
      area.inflate(2),
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(
          area.topCenter,
          area.bottomCenter,
          const [
            Color(0x00000000),
            Color(0xFF000000),
            Color(0xFF000000),
            Color(0x00000000),
          ],
          const [0, edge, 1 - edge, 1],
        ),
    )
    ..restore();
  for (final painter in glyphs.values) {
    painter.dispose();
  }
  before.dispose();
  whole.dispose();
}
