import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../theme/stradio_theme.dart';

/// Strength of a footstep [age] seconds after it landed: quick rise, slow fall.
double _stepEnergy(double age) {
  if (age < 0 || age > 0.62) return 0;
  if (age < 0.09) return Curves.easeOutCubic.transform(age / 0.09);
  return math.pow(1 - (age - 0.09) / 0.53, 2).toDouble();
}

/// Seconds since the widget appeared, updated every frame.
mixin _SecondsTicker<T extends StatefulWidget>
    on State<T>, SingleTickerProviderStateMixin<T> {
  final ValueNotifier<double> seconds = ValueNotifier(0);
  late final Ticker _ticker = createTicker(
    (elapsed) => seconds.value = elapsed.inMicroseconds / 1e6,
  );
  bool still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    still = MediaQuery.disableAnimationsOf(context);
    if (!_ticker.isActive) {
      unawaited(_ticker.start().orCancel.catchError((_) {}));
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    seconds.dispose();
    super.dispose();
  }
}

/// Opening animation: the logo stays where the phone's splash screen left it,
/// lands with two footsteps, then fades into the home screen underneath.
class StradioIntro extends StatefulWidget {
  const StradioIntro({super.key, required this.ready, required this.onDone});

  /// Completes when the home screen can be shown. The logo keeps stepping
  /// until then, but never past [_longestWait].
  final Future<void> ready;
  final VoidCallback onDone;

  @override
  State<StradioIntro> createState() => _StradioIntroState();
}

class _StradioIntroState extends State<StradioIntro>
    with SingleTickerProviderStateMixin, _SecondsTicker {
  static const double _firstStep = 0.18;
  static const double _stepGap = 0.44;
  static const double _shortestStay = 1.12;
  static const double _longestWait = 2.0;
  static const double _fade = 0.32;

  static const _logo = AssetImage('assets/images/stradio-logo.png');

  bool _ready = false;
  bool _holdingFirstFrame = false;
  double? _startedAt;
  double? _leavingAt;

  /// Seconds since the logo became visible.
  double get _time =>
      _startedAt == null ? 0 : math.max(0, seconds.value - _startedAt!);

  @override
  void initState() {
    super.initState();
    unawaited(
      widget.ready
          .then((_) => _ready = true, onError: (_) => _ready = true)
          .whenComplete(() {}),
    );
    seconds.addListener(_advance);

    // The phone's splash screen stays until the logo is decoded. Otherwise the
    // logo would vanish for a moment between the two.
    WidgetsBinding.instance.deferFirstFrame();
    _holdingFirstFrame = true;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_holdingFirstFrame) return;
    unawaited(
      precacheImage(_logo, context, onError: (_, _) {})
          .timeout(const Duration(seconds: 1), onTimeout: () {})
          .whenComplete(_showFirstFrame),
    );
  }

  void _showFirstFrame() {
    if (!_holdingFirstFrame) return;
    _holdingFirstFrame = false;
    WidgetsBinding.instance.allowFirstFrame();
    if (mounted) _startedAt = seconds.value;
  }

  @override
  void dispose() {
    _showFirstFrame();
    super.dispose();
  }

  void _advance() {
    final t = _time;
    final stay = still ? 0.3 : _shortestStay;
    if (_leavingAt == null && t >= stay && (_ready || t >= _longestWait)) {
      _leavingAt = t;
    }
    final leavingAt = _leavingAt;
    if (leavingAt != null && t >= leavingAt + _fade) {
      seconds.removeListener(_advance);
      widget.onDone();
    }
  }

  double get _leaving =>
      _leavingAt == null ? 0 : ((_time - _leavingAt!) / _fade).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Stradio',
      child: AbsorbPointer(
        child: ValueListenableBuilder<double>(
          valueListenable: seconds,
          builder: (_, _, child) {
            final t = _time;
            final stepping = still ? 0.0 : t - _firstStep;
            final stepAge = stepping < 0 ? -1.0 : stepping % _stepGap;
            final previousAge = stepping < _stepGap ? -1.0 : stepAge + _stepGap;
            final energy = math.max(
              _stepEnergy(stepAge),
              _stepEnergy(previousAge),
            );
            return Opacity(
              opacity: 1 - _leaving,
              child: ColoredBox(
                color: StradioColors.warmIvory,
                child: CustomPaint(
                  painter: _StepWavePainter(
                    seconds: t,
                    energy: energy,
                    opacity: still ? 0 : ((t - 0.12) / 0.25).clamp(0.0, 1.0),
                    ringAges: [stepAge, previousAge],
                  ),
                  child: Center(
                    child: Transform.scale(
                      scale: 1 + energy * 0.07 + _leaving * 0.12,
                      child: child,
                    ),
                  ),
                ),
              ),
            );
          },
          // Same drawn width as the logo on the phone's own splash screen.
          child: const Image(
            image: _logo,
            width: 74,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
  }
}

/// Shown after swipe to start, only while the sensor and music really load.
class RunLoadingView extends StatefulWidget {
  const RunLoadingView({super.key, required this.title, required this.detail});

  final String title;
  final String detail;

  @override
  State<RunLoadingView> createState() => _RunLoadingViewState();
}

class _RunLoadingViewState extends State<RunLoadingView>
    with SingleTickerProviderStateMixin, _SecondsTicker {
  static const double _stepGap = 0.75;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: StradioColors.warmIvory,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ValueListenableBuilder<double>(
            valueListenable: seconds,
            builder: (_, t, _) {
              final age = still ? -1.0 : t % _stepGap;
              return CustomPaint(
                painter: _StepWavePainter(
                  seconds: still ? 0.6 : t,
                  energy: still ? 0.4 : _stepEnergy(age),
                  opacity: 1,
                  ringAges: [age],
                  showDot: true,
                ),
              );
            },
          ),
          Align(
            alignment: const Alignment(0, 0.34),
            child: Semantics(
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: StradioTypography.headingSmall(fontSize: 20),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.detail,
                    textAlign: TextAlign.center,
                    style: StradioTypography.body(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three brand-coloured waves through the middle of the screen, with a ring
/// spreading from each footstep.
class _StepWavePainter extends CustomPainter {
  const _StepWavePainter({
    required this.seconds,
    required this.energy,
    required this.opacity,
    required this.ringAges,
    this.showDot = false,
  });

  final double seconds;
  final double energy;
  final double opacity;
  final List<double> ringAges;
  final bool showDot;

  static const _waves = [
    (color: StradioColors.sonicCoral, frequency: 1.15, offset: 0.0),
    (color: StradioColors.rhythmViolet, frequency: 0.95, offset: 2.1),
    (color: StradioColors.twilightPlum, frequency: 1.35, offset: 4.2),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0) return;
    final middle = size.height / 2;
    final width = math.min(size.width, 480.0);
    final left = (size.width - width) / 2;
    final height = 6 + energy * 50;

    for (final wave in _waves) {
      final path = Path();
      for (var i = 0; i <= 64; i++) {
        final u = i / 64;
        final angle = u * 2 * math.pi * wave.frequency;
        final y =
            math.sin(angle + seconds * 5 + wave.offset) * 0.7 +
            math.sin(angle * 2.1 - seconds * 3 + wave.offset) * 0.3;
        final x = left + u * width;
        final dy = middle + y * height * math.sin(u * math.pi);
        i == 0 ? path.moveTo(x, dy) : path.lineTo(x, dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 2.2 + energy * 1.4
          ..color = wave.color.withValues(
            alpha: opacity * (0.55 + energy * 0.45),
          ),
      );
    }

    final center = Offset(size.width / 2, middle);
    for (final age in ringAges) {
      if (age < 0 || age > 0.7) continue;
      final spread = Curves.easeOutCubic.transform(age / 0.7);
      canvas.drawCircle(
        center,
        66 + spread * 90,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = StradioColors.sonicCoral.withValues(
            alpha: opacity * (1 - spread) * 0.5,
          ),
      );
    }
    if (showDot) {
      canvas.drawCircle(
        center,
        9 + energy * 5,
        Paint()..color = StradioColors.sonicCoral,
      );
    }
  }

  @override
  bool shouldRepaint(_StepWavePainter old) =>
      old.seconds != seconds || old.opacity != opacity;
}
