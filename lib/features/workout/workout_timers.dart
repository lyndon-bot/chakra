/// Pure wall-clock timer state machine for manual workout timers (F-030).
///
/// The helper is deliberately free of Flutter dependencies so the timer
/// semantics can be unit-tested deterministically with an injected clock.
/// Widgets own any ticker that repaints the display; this class never
/// schedules a timer, and elapsed time is always derived from wall-clock
/// timestamps rather than counted ticks.
///
/// State machine:
///
/// * [WorkoutTimerStatus.idle] — never started, or reset after a run.
/// * [WorkoutTimerStatus.running] — elapsed is measured from the wall clock.
/// * [WorkoutTimerStatus.paused] — elapsed is frozen until
///   [WorkoutTimer.resume].
/// * [WorkoutTimerStatus.stopped] — final elapsed was captured by
///   [WorkoutTimer.stop].
///
/// `start()` begins a fresh run from idle or stopped. It is a no-op while
/// running or paused (use `resume()` to continue a paused timer). `pause()`
/// only applies while running, `resume()` only while paused, and `stop()`
/// applies while running or paused. `reset()` returns any state to idle.
///
/// The reported duration for the existing `duration_seconds` field is
/// [WorkoutTimer.ceilSeconds]: the elapsed time rounded up to whole seconds
/// and clamped to a minimum of 1 once a run has started. `elapsed` itself is
/// exact and may be zero immediately after Start.
///
/// Wall-clock edge cases:
///
/// * A forward clock jump (or a missed tick) is reflected immediately because
///   elapsed is computed from timestamps, not tick counts.
/// * A backwards clock jump during a running segment never makes elapsed
///   negative and never makes the displayed elapsed time regress below the
///   highest value already observed in that run. Once the wall clock passes
///   the old high-water mark, elapsed follows wall time again.
/// * Time spent paused is excluded from elapsed time.
/// * Pausing and resuming uses the device wall clock at each transition; a
///   clock change while paused cannot reduce already banked time.
library;

/// A source of wall-clock timestamps, injectable for deterministic tests.
typedef WorkoutClock = DateTime Function();

/// Lifecycle state of a [WorkoutTimer].
enum WorkoutTimerStatus {
  /// Never started, or reset. No elapsed time has been recorded.
  idle,

  /// Counting elapsed time from the wall clock.
  running,

  /// Started, but time is frozen until [WorkoutTimer.resume].
  paused,

  /// Final elapsed time was captured by [WorkoutTimer.stop].
  stopped,
}

/// Immutable reading of a [WorkoutTimer] at one instant.
class WorkoutTimerSnapshot {
  /// Creates a snapshot.
  const WorkoutTimerSnapshot({
    required this.status,
    required this.elapsed,
    required this.ceilSeconds,
  });

  /// The idle snapshot: zero elapsed, no run started.
  static const WorkoutTimerSnapshot idle = WorkoutTimerSnapshot(
    status: WorkoutTimerStatus.idle,
    elapsed: Duration.zero,
    ceilSeconds: 0,
  );

  /// Current lifecycle state.
  final WorkoutTimerStatus status;

  /// Exact elapsed wall-clock time, excluding paused time.
  final Duration elapsed;

  /// Elapsed time rounded up to whole seconds, with a minimum of 1 after a
  /// start. It is `0` only while [status] is [WorkoutTimerStatus.idle].
  final int ceilSeconds;

  /// Whether the timer has been started and not reset since.
  bool get hasStarted => status != WorkoutTimerStatus.idle;

  /// Whether the timer is actively counting.
  bool get isRunning => status == WorkoutTimerStatus.running;

  /// Whether the timer is paused.
  bool get isPaused => status == WorkoutTimerStatus.paused;

  /// Whether the timer was stopped and its final value captured.
  bool get isStopped => status == WorkoutTimerStatus.stopped;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is WorkoutTimerSnapshot &&
            other.status == status &&
            other.elapsed == elapsed &&
            other.ceilSeconds == ceilSeconds;
  }

  @override
  int get hashCode => Object.hash(status, elapsed, ceilSeconds);

  @override
  String toString() {
    return 'WorkoutTimerSnapshot(status: $status, elapsed: $elapsed, '
        'ceilSeconds: $ceilSeconds)';
  }
}

/// Wall-clock stopwatch state for manual per-set durations.
///
/// This class performs no scheduling. Callers may read [elapsed],
/// [ceilSeconds], or [snapshot] at any time; all values are derived from the
/// injected [WorkoutClock]. A widget ticker only drives visual refresh.
class WorkoutTimer {
  /// Creates an idle timer using [now] (defaults to `DateTime.now`).
  WorkoutTimer({WorkoutClock? now}) : _now = now ?? DateTime.now;

  final WorkoutClock _now;

  WorkoutTimerStatus _status = WorkoutTimerStatus.idle;

  /// Elapsed time banked before the current running segment (or the final
  /// elapsed time while paused/stopped).
  Duration _banked = Duration.zero;

  /// Wall-clock instant at which the current running segment began.
  DateTime? _segmentStartedAt;

  /// Highest elapsed value observed in this run. It keeps a backwards wall
  /// clock from making the displayed elapsed time regress or go negative.
  Duration _highWater = Duration.zero;

  /// Current lifecycle state.
  WorkoutTimerStatus get status => _status;

  /// Whether the timer has been started and not reset since.
  bool get hasStarted => _status != WorkoutTimerStatus.idle;

  /// Whether the timer is actively counting.
  bool get isRunning => _status == WorkoutTimerStatus.running;

  /// Whether the timer is paused.
  bool get isPaused => _status == WorkoutTimerStatus.paused;

  /// Whether the timer was stopped and its final value captured.
  bool get isStopped => _status == WorkoutTimerStatus.stopped;

  /// Whether the timer is idle (never started or reset).
  bool get isIdle => _status == WorkoutTimerStatus.idle;

  /// Exact elapsed time at the current wall-clock instant.
  ///
  /// While running this is derived from the difference between the injected
  /// clock and the time the run (or resumed segment) began, so missed ticks
  /// and jumps do not lose time. The value never goes negative; a backwards
  /// clock change holds the highest value already observed in this run until
  /// wall time catches up.
  Duration get elapsed {
    if (_status != WorkoutTimerStatus.running) return _banked;
    final segmentStartedAt = _segmentStartedAt;
    if (segmentStartedAt == null) return _banked;
    final delta = _now().difference(segmentStartedAt);
    if (!delta.isNegative) {
      final candidate = _banked + delta;
      if (candidate > _highWater) _highWater = candidate;
    }
    return _highWater > _banked ? _highWater : _banked;
  }

  /// Whole seconds to copy into a duration field, rounded up.
  ///
  /// Returns `0` while idle. Once a run has started (running, paused, or
  /// stopped) the value is at least `1`, even immediately after [start] or if
  /// the user stops before a full second elapses. Exact whole-second values
  /// are unchanged (for example, exactly `1s` yields `1`, while `1s + 1µs`
  /// yields `2`).
  int get ceilSeconds {
    if (!hasStarted) return 0;
    final micros = elapsed.inMicroseconds;
    final seconds =
        (micros + Duration.microsecondsPerSecond - 1) ~/
        Duration.microsecondsPerSecond;
    return seconds < 1 ? 1 : seconds;
  }

  /// Consistent reading of status, elapsed time, and ceil seconds at this
  /// instant.
  WorkoutTimerSnapshot snapshot() {
    final current = elapsed;
    if (!hasStarted) return WorkoutTimerSnapshot.idle;
    return WorkoutTimerSnapshot(
      status: _status,
      elapsed: current,
      ceilSeconds: _ceilFor(current),
    );
  }

  /// Starts a fresh run from idle or stopped.
  ///
  /// Starting from stopped discards the previous run's elapsed value. Returns
  /// whether state changed; it is a no-op while running or paused.
  bool start() {
    if (_status == WorkoutTimerStatus.running ||
        _status == WorkoutTimerStatus.paused) {
      return false;
    }
    _status = WorkoutTimerStatus.running;
    _banked = Duration.zero;
    _highWater = Duration.zero;
    _segmentStartedAt = _now();
    return true;
  }

  /// Freezes elapsed time at the current wall-clock instant.
  ///
  /// Returns whether state changed; it is a no-op unless running.
  bool pause() {
    if (_status != WorkoutTimerStatus.running) return false;
    final current = elapsed;
    _banked = current;
    _highWater = current;
    _segmentStartedAt = null;
    _status = WorkoutTimerStatus.paused;
    return true;
  }

  /// Continues a paused run without counting the paused interval.
  ///
  /// Returns whether state changed; it is a no-op unless paused.
  bool resume() {
    if (_status != WorkoutTimerStatus.paused) return false;
    _status = WorkoutTimerStatus.running;
    _highWater = _banked;
    _segmentStartedAt = _now();
    return true;
  }

  /// Captures the final elapsed time and stops counting.
  ///
  /// Works from running or paused. Returns whether state changed; it is a
  /// no-op while idle or already stopped.
  bool stop() {
    if (_status != WorkoutTimerStatus.running &&
        _status != WorkoutTimerStatus.paused) {
      return false;
    }
    final current = elapsed;
    _banked = current;
    _highWater = current;
    _segmentStartedAt = null;
    _status = WorkoutTimerStatus.stopped;
    return true;
  }

  /// Returns to idle with zero elapsed time and no started run.
  ///
  /// Returns whether state changed; resetting an already-idle timer is a
  /// no-op.
  bool reset() {
    final changed = _status != WorkoutTimerStatus.idle;
    _status = WorkoutTimerStatus.idle;
    _banked = Duration.zero;
    _highWater = Duration.zero;
    _segmentStartedAt = null;
    return changed;
  }

  int _ceilFor(Duration value) {
    final micros = value.isNegative ? 0 : value.inMicroseconds;
    final seconds =
        (micros + Duration.microsecondsPerSecond - 1) ~/
        Duration.microsecondsPerSecond;
    return seconds < 1 ? 1 : seconds;
  }
}

/// Formats an elapsed duration as a stopwatch clock.
///
/// Under one hour the format is `mm:ss`; from one hour onward it is
/// `h:mm:ss` (hours are not zero-padded). The display uses whole elapsed
/// seconds (floor), while the value copied on Stop uses
/// [WorkoutTimer.ceilSeconds]. Negative durations are clamped to `00:00`.
String formatWorkoutTimerClock(Duration elapsed) {
  final totalSeconds = elapsed.isNegative ? 0 : elapsed.inSeconds;
  final hours = totalSeconds ~/ Duration.secondsPerHour;
  final minutes =
      (totalSeconds % Duration.secondsPerHour) ~/ Duration.secondsPerMinute;
  final seconds = totalSeconds % Duration.secondsPerMinute;
  final twoDigitSeconds = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    final twoDigitMinutes = minutes.toString().padLeft(2, '0');
    return '$hours:$twoDigitMinutes:$twoDigitSeconds';
  }
  return '${minutes.toString().padLeft(2, '0')}:$twoDigitSeconds';
}
