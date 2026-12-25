import 'dart:async';

/// Counts run time in whole seconds.
///
/// When the phone is busy or the screen is off, some timer calls are skipped.
/// [Timer.tick] still counts them, so [start] reports how many seconds really
/// passed since the last call and the total stays right.
class RunClock {
  RunClock({this.second = const Duration(seconds: 1)});

  /// Length of one counted second. Tests use a shorter one.
  final Duration second;
  Timer? _timer;

  void start(void Function(int secondsPassed) onTick) {
    stop();
    var counted = 0;
    _timer = Timer.periodic(second, (timer) {
      final passed = timer.tick - counted;
      counted = timer.tick;
      if (passed > 0) onTick(passed);
    });
  }

  /// Whether the phone had put the app to sleep: a long gap in which the motion
  /// sensor (100 readings per second) delivered next to nothing.
  static bool wasAsleep({required int secondsPassed, required int readings}) =>
      secondsPassed > 5 && readings < secondsPassed * 10;

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
