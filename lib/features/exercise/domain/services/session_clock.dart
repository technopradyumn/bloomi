/// Injectable monotonic clock used by `WorkoutSessionBloc`.
///
/// The session engine computes remaining time from deltas on this clock and
/// never decrements counters by 1 per tick.
abstract class SessionClock {
  /// Monotonically increasing elapsed time.
  Duration get now;

  /// Wall-clock timestamp in epoch milliseconds (for snapshot metadata).
  int get epochMs;
}

class MonotonicSessionClock implements SessionClock {
  final Stopwatch _stopwatch = Stopwatch()..start();

  @override
  Duration get now => _stopwatch.elapsed;

  @override
  int get epochMs => DateTime.now().millisecondsSinceEpoch;
}
