/// Pure automatic per-set timing helper (F-027).
///
/// The helper tracks active wall-clock time for one set editor session and is
/// deliberately free of Flutter and database dependencies so it can be tested
/// deterministically with an injected clock. It reuses [WorkoutTimer] for the
/// established timer semantics:
///
/// * active time is derived from wall-clock timestamps, never tick counts;
/// * [pause] freezes time and [resume] excludes the paused interval;
/// * backwards clock jumps never make elapsed time negative or regress below
///   the highest value already observed in the run;
/// * [activeSeconds] rounds up to whole seconds and clamps to a minimum of `1`
///   once a run has started, matching the manual stopwatch's copy rule.
///
/// The caller owns app-lifecycle integration. In the set editor, every
/// non-resumed lifecycle state pauses the helper and `resumed` resumes it, so
/// background time is excluded. Unsaved draft timing is intentionally in
/// memory only: leaving the editor discards it, and completed sets persist it
/// through `WorkoutSetDraft`.
library;

import '../../features/workout/workout_timers.dart';

/// Automatic timing state for one new or incomplete set editor session.
///
/// Before [start], [startedAtUtc] and [activeSeconds] are null. Once started,
/// both are non-null for the lifetime of the run: [startedAtUtc] is the UTC
/// instant of the first start, and [activeSeconds] is the current active time
/// rounded up to whole seconds with a minimum of `1`.
class SetTiming {
  /// Creates an idle tracker using [clock] (defaults to [DateTime.now]).
  SetTiming({WorkoutClock? clock}) : _clock = clock ?? DateTime.now {
    _timer = WorkoutTimer(now: _clock);
  }

  final WorkoutClock _clock;
  late final WorkoutTimer _timer;

  DateTime? _startedAtUtc;

  /// Whether a run has been started and not reset since.
  bool get hasStarted => _timer.hasStarted;

  /// Whether active time is currently accumulating.
  bool get isRunning => _timer.isRunning;

  /// Whether the run is paused and active time is frozen.
  bool get isPaused => _timer.isPaused;

  /// Whether no run has been started (or the run was reset).
  bool get isIdle => _timer.isIdle;

  /// UTC instant at which the run started, or null before [start]/after
  /// [reset]. Pause and resume never change this value.
  DateTime? get startedAtUtc => _startedAtUtc;

  /// Active seconds to persist with a completed set, or null before start.
  ///
  /// The value rounds up to whole seconds and is at least `1` once started,
  /// matching [WorkoutTimer.ceilSeconds]. Paused time and time while the app
  /// is not resumed are excluded by the caller pausing the run.
  int? get activeSeconds => _timer.hasStarted ? _timer.ceilSeconds : null;

  /// Exact active wall-clock time, excluding paused intervals.
  Duration get elapsed => _timer.elapsed;

  /// Starts a fresh run. Returns whether state changed.
  ///
  /// This is a no-op while already running or paused; the original
  /// [startedAtUtc] is kept. Starting from idle records the current UTC instant
  /// as [startedAtUtc].
  bool start() {
    if (_timer.hasStarted) return false;
    _startedAtUtc = _clock().toUtc();
    return _timer.start();
  }

  /// Freezes active time at the current wall clock (for example when the app
  /// leaves the resumed lifecycle state). Returns whether state changed.
  bool pause() => _timer.pause();

  /// Continues a paused run without counting the paused interval. Returns
  /// whether state changed.
  bool resume() => _timer.resume();

  /// Returns to idle with no start timestamp and no active time. Unsaved
  /// timing is discarded. Returns whether state changed.
  bool reset() {
    final changed = _timer.reset();
    if (changed) _startedAtUtc = null;
    return changed;
  }
}
