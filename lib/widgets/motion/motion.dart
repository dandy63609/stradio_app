import 'package:flutter/material.dart';

/// Shared feel of all small movements. Every widget in this folder
/// - repaints only itself, in a layer of its own,
/// - ends by itself, or together with the task it shows,
/// - can be turned around half way, and
/// - changes at once when the phone asks for less motion.
class StradioMotion {
  const StradioMotion._();

  /// Fast start, long soft end.
  static const Curve out = Curves.easeOutQuart;

  static const Duration press = Duration(milliseconds: 140);
  static const Duration swap = Duration(milliseconds: 180);
  static const Duration unfold = Duration(milliseconds: 220);

  /// Settles in about 0.3 s with a barely visible overshoot.
  static final SpringDescription glide = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 440,
    ratio: 0.8,
  );

  /// For things that were not thrown: about 0.3 s, no overshoot at all.
  static final SpringDescription rest = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 340,
  );

  /// Bottom sheets rise fast and come to rest softly, and leave quicker than
  /// they came. While a finger drags a sheet, it follows the finger.
  static const AnimationStyle sheet = AnimationStyle(
    duration: Duration(milliseconds: 420),
    reverseDuration: Duration(milliseconds: 260),
    curve: Cubic(0.32, 0.72, 0, 1),
    reverseCurve: Cubic(0.32, 0.72, 0, 1),
  );

  /// How far something follows a finger that pulls [beyond] its end: ever less,
  /// so the end feels soft instead of stuck.
  static double rubberBand(double beyond, double size) =>
      beyond * size * 0.55 / (size + 0.55 * beyond.abs());

  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);
}

/// Gives way a little under the finger. Works around any button.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.scale = 0.97,
  });

  final Widget child;
  final bool enabled;

  /// Large surfaces give way less than small ones.
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _set(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    final pressed =
        _pressed && widget.enabled && !StradioMotion.reduced(context);
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: pressed ? widget.scale : 1,
        duration: StradioMotion.press,
        curve: StradioMotion.out,
        child: widget.child,
      ),
    );
  }
}

/// Swaps an icon or a word for another one: the old one shrinks away while the
/// new one grows in. Give each content its own key.
class SwapFade extends StatelessWidget {
  const SwapFade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: StradioMotion.swap,
    // Gone before the new one is readable, so words never lie on each other.
    reverseDuration: const Duration(milliseconds: 100),
    switchInCurve: StradioMotion.out,
    switchOutCurve: Curves.easeIn,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      // With less motion it only fades.
      child: StradioMotion.reduced(context)
          ? child
          : ScaleTransition(
              scale: Tween<double>(begin: 0.9, end: 1).animate(animation),
              child: child,
            ),
    ),
    child: child,
  );
}

/// Opens room for [child] before it fades in, and closes it when [child] is
/// null, so nothing around it jumps.
class UnfoldingSpace extends StatelessWidget {
  const UnfoldingSpace({
    super.key,
    required this.child,
    this.alignment = Alignment.topCenter,
  });

  final Widget? child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    const duration = StradioMotion.unfold;
    final still = StradioMotion.reduced(context);
    final content = AnimatedSwitcher(
      duration: duration,
      reverseDuration: const Duration(milliseconds: 120),
      switchInCurve: StradioMotion.out,
      layoutBuilder: (current, previous) => Stack(
        alignment: alignment,
        children: [
          // Leaving content takes no room any more.
          for (final old in previous)
            Positioned(key: old.key, left: 0, right: 0, top: 0, child: old),
          ?current,
        ],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: AnimatedBuilder(
          animation: animation,
          builder: (_, child) => Transform.translate(
            offset: Offset(0, still ? 0 : 6 * (1 - animation.value)),
            child: child,
          ),
          child: child,
        ),
      ),
      child: child ?? const SizedBox(width: double.infinity),
    );
    // With less motion the room is there at once and the content only fades.
    if (still) return content;
    return AnimatedSize(
      duration: duration,
      curve: StradioMotion.out,
      alignment: alignment,
      child: content,
    );
  }
}
