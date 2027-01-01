/// Pure per-set timing helper for explicit Start set / Mark rep taps (F-027).
///
/// The helper is deliberately free of Flutter and database dependencies. It
/// measures active time from an injected monotonic clock, never from wall-clock
/// timestamps or tick counts:
///
/// * active time is only accumulated between an explicit [start] and [stop],
///   with [pause]/[resume] excluding foreground-inactive intervals;
/// * [timingActiveMs] is `null` before [start] (untimed), `0` when a timed set
///   has recorded zero active milliseconds, and otherwise the active elapsed
///   milliseconds;
/// * [markRep] records the active interval since the previous mark (or since
///   [start] for the first mark) as one rep row, not a tempo or sensor value;
/// * set total and rep intervals are derived from the same monotonic active
///   clock and exclude paused (background) intervals.
///
/// The caller owns app-lifecycle integration: the set editor pauses this
/// helper on every non-resumed lifecycle state and resumes it only if it was
/// running when resumed. Back/cancel discards the in-memory timing; a save
/// stops it and only completed new sets persist the result. There is no
/// automatic start on editor open and no manual pause control.
library;

/// Monotonic elapsed-time source, injectable for deterministic tests.
typedef SetTimingClock = Duration Function();

/// One recorded rep interval from [SetTiming.markRep].
final class SetTimingRep {
  /// Creates a recorded rep interval.
  const SetTimingRep({required this.repIndex, required this.activeMs});

  /// Zero-based rep index, in tap order.
  final int repIndex;

  /// Active milliseconds between the previous mark (or Start) and this mark.
  final int activeMs;
}

/// Active timing state for one new set editor session.
///
/// The helper stays idle until [start]. [pause] and [resume] are lifecycle
/// controls (there is no manual pause UI). [stop] freezes the result on save.
class SetTiming {
  /// Creates an idle tracker using [clock] (defaults to a monotonic
  /// [Stopwatch]).
  SetTiming({SetTimingClock? clock}) : _now = clock ?? _systemClock();

  static SetTimingClock _systemClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsed;
  }

  final SetTimingClock _now;

  bool _started = false;
  bool _stopped = false;
  Duration _banked = Duration.zero;
  Duration? _segmentStartedAt;
  final List<SetTimingRep> _repMarks = [];
  int _lastMarkCumulativeMs = 0;

  /// Whether [start] has been called and [reset] has not cleared it.
  bool get hasStarted => _started;

  /// Whether active time is currently accumulating.
  bool get isRunning => _started && !_stopped && _segmentStartedAt != null;

  /// Whether the run was started and is currently paused by the lifecycle.
  bool get isPaused => _started && !_stopped && _segmentStartedAt == null;

  /// Whether [stop] froze the run.
  bool get isStopped => _stopped;

  /// Whether no run has been started (or [reset] returned to idle).
  bool get isIdle => !_started;

  /// Exact active time measured by the monotonic clock, excluding pauses.
  Duration get elapsed {
    if (!_started) return Duration.zero;
    final segmentStartedAt = _segmentStartedAt;
    if (segmentStartedAt == null) return _banked;
    final delta = _now() - segmentStartedAt;
    if (delta.isNegative) return _banked;
    return _banked + delta;
  }

  /// Milliseconds to persist for the completed set.
  ///
  /// `null` means Start set was never tapped (untimed). Once started, a timed
  /// set has at least a recorded zero value; fractional milliseconds are
  /// truncated to whole milliseconds.
  int? get timingActiveMs => _started ? elapsed.inMilliseconds : null;

  /// Number of rep marks recorded after Start.
  int get markedReps => _repMarks.length;

  /// Recorded rep intervals in tap order, unmodifiable.
  List<SetTimingRep> get repMarks => List.unmodifiable(_repMarks);

  /// Starts active timing on the explicit Start set tap.
  ///
  /// This is a no-op after [start] or [stop]. A fresh run begins from the
  /// current monotonic instant, so time before the tap is never counted.
  bool start() {
    if (_started) return false;
    _started = true;
    _stopped = false;
    _banked = Duration.zero;
    _segmentStartedAt = _now();
    _repMarks.clear();
    _lastMarkCumulativeMs = 0;
    return true;
  }

  /// Pauses active timing when the app leaves the resumed lifecycle state.
  bool pause() {
    if (!isRunning) return false;
    _banked = elapsed;
    _segmentStartedAt = null;
    return true;
  }

  /// Resumes a paused run when the app returns to the resumed state.
  bool resume() {
    if (!isPaused) return false;
    _segmentStartedAt = _now();
    return true;
  }

  /// Records the active interval since the previous mark, or since [start]
  /// for the first mark. Only available while a run is actively running.
  bool markRep() {
    if (!isRunning) return false;
    final cumulativeMs = elapsed.inMilliseconds;
    final interval = cumulativeMs - _lastMarkCumulativeMs;
    _repMarks.add(
      SetTimingRep(
        repIndex: _repMarks.length,
        activeMs: interval < 0 ? 0 : interval,
      ),
    );
    _lastMarkCumulativeMs = cumulativeMs;
    return true;
  }

  /// Stops timing on save and freezes [timingActiveMs] and the recorded marks.
  bool stop() {
    if (!_started || _stopped) return false;
    _banked = elapsed;
    _segmentStartedAt = null;
    _stopped = true;
    return true;
  }

  /// Returns to idle, discarding the run and all unsaved timing. Back/cancel
  /// can call this; widget disposal also discards the helper in memory.
  bool reset() {
    final changed =
        _started ||
        _stopped ||
        _banked != Duration.zero ||
        _segmentStartedAt != null ||
        _repMarks.isNotEmpty;
    _started = false;
    _stopped = false;
    _banked = Duration.zero;
    _segmentStartedAt = null;
    _repMarks.clear();
    _lastMarkCumulativeMs = 0;
    return changed;
  }
}
