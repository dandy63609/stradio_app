import 'package:flutter/material.dart';

import 'motion.dart';

enum BusyPhase { idle, busy, done }

/// Icon and words of a button that is working on something, then shows a tick.
/// The button itself has an `EdgeLight` around it meanwhile.
class BusyLabel extends StatelessWidget {
  const BusyLabel({
    super.key,
    required this.phase,
    required this.icon,
    required this.label,
    required this.busyLabel,
    this.doneLabel = '',
    required this.style,
  });

  final BusyPhase phase;
  final IconData icon;
  final String label;
  final String busyLabel;
  final String doneLabel;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final color = style.color;
    return SwapFade(
      child: Row(
        key: ValueKey(phase),
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          switch (phase) {
            BusyPhase.idle => Icon(icon, size: 18, color: color),
            // The light around the button says enough, unless it stands still.
            BusyPhase.busy =>
              StradioMotion.reduced(context)
                  ? SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    )
                  : const SizedBox.shrink(),
            BusyPhase.done => _DrawnTick(color: color!),
          },
          if (phase != BusyPhase.busy || StradioMotion.reduced(context))
            const SizedBox(width: 7),
          Flexible(
            child: Text(
              switch (phase) {
                BusyPhase.idle => label,
                BusyPhase.busy => busyLabel,
                BusyPhase.done => doneLabel,
              },
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ],
      ),
    );
  }
}

/// A tick that draws itself.
class _DrawnTick extends StatelessWidget {
  const _DrawnTick({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: StradioMotion.reduced(context)
        ? Duration.zero
        : const Duration(milliseconds: 260),
    curve: StradioMotion.out,
    builder: (_, drawn, _) => CustomPaint(
      size: const Size.square(18),
      painter: _TickPainter(drawn, color),
    ),
  );
}

class _TickPainter extends CustomPainter {
  const _TickPainter(this.drawn, this.color);

  final double drawn;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (drawn == 0) return;
    final tick = Path()
      ..moveTo(3.5, 9.5)
      ..lineTo(7.5, 13.5)
      ..lineTo(14.5, 5);
    final metric = tick.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * drawn),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) =>
      old.drawn != drawn || old.color != color;
}
