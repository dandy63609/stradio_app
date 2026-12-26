import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'motion.dart';

/// Opens a page as a circle growing out of [origin], and closes it into the
/// same place. If another page is leaving on top of it, it only fades.
///
/// Only the edge of the circle moves; the page behind it stays as it is.
class RevealPageRoute<T> extends PageRoute<T> {
  RevealPageRoute({required this.builder, required this.origin});

  final WidgetBuilder builder;

  /// Where on the screen the circle starts.
  final Offset origin;

  bool _uncovered = true;

  @override
  bool didPop(T? result) {
    _uncovered = secondaryAnimation?.isDismissed ?? true;
    return super.didPop(result);
  }

  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 320);

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: builder(context),
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) {
      final leaving = animation.status == AnimationStatus.reverse;
      final fades = StradioMotion.reduced(context) || (leaving && !_uncovered);
      // The same fast start and soft end in both directions.
      final open = leaving
          ? 1 - StradioMotion.out.transform(1 - animation.value)
          : StradioMotion.out.transform(animation.value);
      return Opacity(
        opacity: fades ? animation.value : 1,
        child: ClipPath(
          // Costs nothing once the page is open.
          clipBehavior: fades || animation.isCompleted
              ? Clip.none
              : Clip.antiAlias,
          clipper: _CircleClipper(origin, open),
          child: child,
        ),
      );
    },
  );
}

class _CircleClipper extends CustomClipper<Path> {
  const _CircleClipper(this.origin, this.open);

  final Offset origin;
  final double open;

  @override
  Path getClip(Size size) {
    final reach = Offset(
      math.max(origin.dx, size.width - origin.dx),
      math.max(origin.dy, size.height - origin.dy),
    ).distance;
    return Path()
      ..addOval(Rect.fromCircle(center: origin, radius: reach * open));
  }

  @override
  bool shouldReclip(_CircleClipper old) =>
      old.open != open || old.origin != origin;
}
