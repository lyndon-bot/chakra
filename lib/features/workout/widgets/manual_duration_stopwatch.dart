/// Manual per-set duration stopwatch widget (F-030 in-session slice).
///
/// The widget is a reusable presentation shell around [WorkoutTimer]. It owns
/// exactly one periodic ticker while a run is active, derives elapsed time
/// from the wall clock, and notifies the parent when Stop or Reset should
/// populate/clear the existing duration field.
///
/// Integration contract (see the Router handoff):
///
/// * Pass a [ManualDurationStopwatchHandle] from the form and query
///   `handle.runningDurationSeconds` (or `handle.ceilSeconds` /
///   `handle.status`) at Save time to decide whether an empty duration field
///   should use the live stopwatch value.
/// * Use [onStopped] to copy the final ceil seconds (minimum 1) into the
///   duration field. The field remains editable.
/// * Use [onReset] to clear the duration field.
/// * [onChanged] is optional and reports state transitions plus displayed
///   second / ceil-second changes; it is not required for field updates.
/// * Saving, navigating away, or disposing the form never copies the timer
///   automatically; dispose only cancels and discards the unsaved timer.
///
/// All user-facing strings are configurable through
/// [ManualDurationStopwatchLabels] so the Router can pass localized copy
/// without this widget depending on the shared workout vocabulary.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../../theme/zen_tokens.dart';
import '../workout_timers.dart';

/// Configurable labels and tooltips for [ManualDurationStopwatch].
///
/// Defaults are plain English so the widget can be used standalone in tests
/// and previews. The production Router should pass localized values (for
/// example resolved through the workout vocabulary) for every field.
class ManualDurationStopwatchLabels {
  /// Creates a label set.
  const ManualDurationStopwatchLabels({
    this.title = 'Stopwatch',
    this.start = 'Start',
    this.pause = 'Pause',
    this.resume = 'Resume',
    this.stop = 'Stop',
    this.reset = 'Reset',
    this.ready = 'Ready',
    this.running = 'Running',
    this.paused = 'Paused',
    this.stopped = 'Stopped',
    this.elapsedLabel = 'Elapsed time',
    this.hint = 'Stop copies the elapsed seconds into Duration.',
  });

  /// Section heading for the stopwatch.
  final String title;

  /// Start button tooltip and semantic label.
  final String start;

  /// Pause button tooltip and semantic label.
  final String pause;

  /// Resume button tooltip and semantic label.
  final String resume;

  /// Stop button tooltip and semantic label.
  final String stop;

  /// Reset button tooltip and semantic label.
  final String reset;

  /// Visible/semantic label while the timer has not been started.
  final String ready;

  /// Visible/semantic label while the timer is counting.
  final String running;

  /// Visible/semantic label while the timer is paused.
  final String paused;

  /// Visible/semantic label after the timer was stopped.
  final String stopped;

  /// Prefix for the elapsed-time semantics label.
  final String elapsedLabel;

  /// Short explanation shown below the clock.
  final String hint;

  /// Visible/semantic state label for [status].
  String statusLabel(WorkoutTimerStatus status) {
    switch (status) {
      case WorkoutTimerStatus.idle:
        return ready;
      case WorkoutTimerStatus.running:
        return running;
      case WorkoutTimerStatus.paused:
        return paused;
      case WorkoutTimerStatus.stopped:
        return stopped;
    }
  }
}

/// Read-only live handle to a mounted [ManualDurationStopwatch].
///
/// Create one handle in the parent form, pass it to the stopwatch, and read
/// it from the Save callback. The handle delegates to the widget's
/// [WorkoutTimer], so it always reflects the current wall clock at the moment
/// it is read (unlike a callback snapshot, which updates only on tick/state
/// changes).
///
/// The widget attaches in `initState` and detaches in `dispose`. After the
/// stopwatch is disposed, the handle reports the idle snapshot again, so a
/// timer from a closed form cannot be reused. The handle owns no timer and
/// does not notify listeners; it is only a query seam.
class ManualDurationStopwatchHandle {
  WorkoutTimer? _timer;

  void _attach(WorkoutTimer timer) {
    _timer = timer;
  }

  void _detach(WorkoutTimer timer) {
    if (identical(_timer, timer)) _timer = null;
  }

  /// Live snapshot, or the idle snapshot when no stopwatch is mounted.
  WorkoutTimerSnapshot get snapshot {
    return _timer?.snapshot() ?? WorkoutTimerSnapshot.idle;
  }

  /// Current lifecycle state.
  WorkoutTimerStatus get status {
    return _timer?.status ?? WorkoutTimerStatus.idle;
  }

  /// Exact elapsed wall-clock time, or zero when idle/unmounted.
  Duration get elapsed => _timer?.elapsed ?? Duration.zero;

  /// Latest ceil seconds for the duration field, or zero when idle/unmounted.
  int get ceilSeconds => _timer?.ceilSeconds ?? 0;

  /// Value to use on Save when the duration field is empty and the stopwatch
  /// is currently running; otherwise `null`.
  ///
  /// This encodes the approved F-030 rule: a non-empty field always wins, an
  /// empty field falls back to the live ceil seconds only while the timer is
  /// running, and paused/stopped values are left to the explicit Stop/Reset
  /// actions. The parent remains free to inspect [status] directly if a later
  /// approved scope adds paused-save capture.
  int? get runningDurationSeconds => isRunning ? ceilSeconds : null;

  /// Whether a run was started and not reset since.
  bool get hasStarted => _timer?.hasStarted ?? false;

  /// Whether the stopwatch is counting.
  bool get isRunning => _timer?.isRunning ?? false;

  /// Whether the stopwatch is paused.
  bool get isPaused => _timer?.isPaused ?? false;

  /// Whether the stopwatch was stopped and its final value captured.
  bool get isStopped => _timer?.isStopped ?? false;

  /// Whether the stopwatch is idle (never started or reset).
  bool get isIdle => _timer?.isIdle ?? true;
}

/// Manual duration stopwatch for timed holds and exercises.
///
/// Displays elapsed time as `mm:ss` (or `h:mm:ss`), state text, and accessible
/// Start / Pause-Resume / Stop / Reset icon buttons. Stop calls [onStopped]
/// with the ceil elapsed seconds (minimum 1 after a start); Reset calls
/// [onReset] so the parent can clear the duration field. The widget never
/// writes the field itself and never auto-fills on dispose.
class ManualDurationStopwatch extends StatefulWidget {
  /// Creates a manual duration stopwatch.
  const ManualDurationStopwatch({
    super.key,
    this.clock,
    this.tickInterval = const Duration(milliseconds: 200),
    this.labels = const ManualDurationStopwatchLabels(),
    this.handle,
    this.onStopped,
    this.onReset,
    this.onChanged,
  });

  /// Wall-clock source. Defaults to `DateTime.now`; tests inject a fake clock.
  final WorkoutClock? clock;

  /// Ticker interval while running. Must be positive; invalid values fall
  /// back to 200 ms. The ticker only refreshes the display and never feeds
  /// elapsed time (which always comes from [clock]).
  final Duration tickInterval;

  /// Localizable labels and tooltips.
  final ManualDurationStopwatchLabels labels;

  /// Optional live read handle for the parent's Save callback.
  final ManualDurationStopwatchHandle? handle;

  /// Called when the user stops the timer with the final ceil elapsed seconds
  /// (minimum 1). The parent should place this value in the duration field.
  final ValueChanged<int>? onStopped;

  /// Called when the user resets the timer. The parent should clear the
  /// duration field.
  final VoidCallback? onReset;

  /// Called on state transitions and whenever the displayed second or the
  /// reported ceil seconds changes. Not called on every ticker tick. The
  /// parent should not overwrite a non-empty duration field from this
  /// callback; use [onStopped] for the explicit copy.
  final ValueChanged<WorkoutTimerSnapshot>? onChanged;

  @override
  State<ManualDurationStopwatch> createState() =>
      _ManualDurationStopwatchState();
}

class _ManualDurationStopwatchState extends State<ManualDurationStopwatch> {
  static const Duration _fallbackTickInterval = Duration(milliseconds: 200);

  late final WorkoutTimer _timer;
  Timer? _ticker;
  late WorkoutTimerSnapshot _snapshot;
  late WorkoutTimerSnapshot _lastReported;

  @override
  void initState() {
    super.initState();
    _timer = WorkoutTimer(now: () => (widget.clock ?? DateTime.now)());
    _snapshot = _timer.snapshot();
    _lastReported = _snapshot;
    widget.handle?._attach(_timer);
  }

  @override
  void didUpdateWidget(covariant ManualDurationStopwatch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.handle != widget.handle) {
      oldWidget.handle?._detach(_timer);
      widget.handle?._attach(_timer);
    }
    if (oldWidget.tickInterval != widget.tickInterval && _timer.isRunning) {
      _startTicker();
    }
  }

  @override
  void dispose() {
    // Leaving the form cancels and discards the unsaved timer. Callbacks are
    // intentionally not invoked: there is no auto-fill on dispose.
    _cancelTicker();
    widget.handle?._detach(_timer);
    super.dispose();
  }

  Duration get _tickInterval => widget.tickInterval > Duration.zero
      ? widget.tickInterval
      : _fallbackTickInterval;

  void _startTicker() {
    _cancelTicker();
    if (!_timer.isRunning) return;
    _ticker = Timer.periodic(_tickInterval, _onTick);
  }

  void _cancelTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _onTick(Timer timer) {
    if (!mounted) {
      timer.cancel();
      if (identical(_ticker, timer)) _ticker = null;
      return;
    }
    final next = _timer.snapshot();
    if (!_timer.isRunning) {
      // Defensive: pause/stop/reset cancel the ticker, but if a tick was
      // already queued, drop it and stop listening.
      timer.cancel();
      if (identical(_ticker, timer)) _ticker = null;
      return;
    }
    final displayChanged =
        next.elapsed.inSeconds != _snapshot.elapsed.inSeconds;
    final reportChanged = _hasReportChanged(next);
    if (!displayChanged && !reportChanged) return;
    setState(() => _snapshot = next);
    if (reportChanged) _report(next);
  }

  bool _hasReportChanged(WorkoutTimerSnapshot next) {
    return next.status != _lastReported.status ||
        next.elapsed.inSeconds != _lastReported.elapsed.inSeconds ||
        next.ceilSeconds != _lastReported.ceilSeconds;
  }

  void _report(WorkoutTimerSnapshot next) {
    _lastReported = next;
    widget.onChanged?.call(next);
  }

  void _handleStart() {
    if (!_timer.start()) return;
    final next = _timer.snapshot();
    setState(() => _snapshot = next);
    _startTicker();
    _report(next);
  }

  void _handlePause() {
    if (!_timer.pause()) return;
    _cancelTicker();
    final next = _timer.snapshot();
    setState(() => _snapshot = next);
    _report(next);
  }

  void _handleResume() {
    if (!_timer.resume()) return;
    final next = _timer.snapshot();
    setState(() => _snapshot = next);
    _startTicker();
    _report(next);
  }

  void _handleStop() {
    if (!_timer.stop()) return;
    _cancelTicker();
    final next = _timer.snapshot();
    setState(() => _snapshot = next);
    _report(next);
    widget.onStopped?.call(next.ceilSeconds);
  }

  void _handleReset() {
    if (!_timer.reset()) return;
    _cancelTicker();
    final next = _timer.snapshot();
    setState(() => _snapshot = next);
    _report(next);
    widget.onReset?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labels = widget.labels;
    final status = _snapshot.status;
    final statusLabel = labels.statusLabel(status);
    final clockText = formatWorkoutTimerClock(_snapshot.elapsed);
    final canStart =
        status == WorkoutTimerStatus.idle ||
        status == WorkoutTimerStatus.stopped;
    final isPaused = status == WorkoutTimerStatus.paused;
    final canPauseOrResume = status == WorkoutTimerStatus.running || isPaused;
    final canStop = canPauseOrResume;
    final canReset = status != WorkoutTimerStatus.idle;
    final pauseResumeLabel = isPaused ? labels.resume : labels.pause;
    final pauseResumeIcon = isPaused
        ? Icons.play_arrow_rounded
        : Icons.pause_rounded;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: ZenColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ZenColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    labels.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: ZenColors.brandDeep,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Semantics(
                  key: const ValueKey('workout.stopwatch.status'),
                  container: true,
                  liveRegion: true,
                  excludeSemantics: true,
                  label: statusLabel,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: ZenColors.surfaceWarm,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: ZenColors.line),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      child: Text(
                        statusLabel,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: ZenColors.brandDeep,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Semantics(
              label: '${labels.elapsedLabel}: $clockText',
              excludeSemantics: true,
              child: Text(
                clockText,
                key: const ValueKey('workout.stopwatch.clock'),
                style: theme.textTheme.headlineMedium?.copyWith(
                  color: ZenColors.ink,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (labels.hint.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                labels.hint,
                key: const ValueKey('workout.stopwatch.hint'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.35,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _actionButton(
                  key: const ValueKey('workout.stopwatch.start'),
                  tooltip: labels.start,
                  icon: Icons.play_arrow_rounded,
                  onPressed: canStart ? _handleStart : null,
                  emphasized: canStart,
                ),
                _actionButton(
                  key: const ValueKey('workout.stopwatch.pause_resume'),
                  tooltip: pauseResumeLabel,
                  icon: pauseResumeIcon,
                  onPressed: canPauseOrResume
                      ? (isPaused ? _handleResume : _handlePause)
                      : null,
                  emphasized: canPauseOrResume,
                ),
                _actionButton(
                  key: const ValueKey('workout.stopwatch.stop'),
                  tooltip: labels.stop,
                  icon: Icons.stop_rounded,
                  onPressed: canStop ? _handleStop : null,
                ),
                _actionButton(
                  key: const ValueKey('workout.stopwatch.reset'),
                  tooltip: labels.reset,
                  icon: Icons.restart_alt_rounded,
                  onPressed: canReset ? _handleReset : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required Key key,
    required String tooltip,
    required IconData icon,
    required VoidCallback? onPressed,
    bool emphasized = false,
  }) {
    return Semantics(
      label: tooltip,
      button: true,
      enabled: onPressed != null,
      excludeSemantics: true,
      onTap: onPressed,
      child: IconButton(
        key: key,
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon),
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: emphasized ? ZenColors.brandDeep : ZenColors.ink,
          backgroundColor: emphasized
              ? ZenColors.surfaceWarm
              : ZenColors.surfaceSoft,
          disabledForegroundColor: ZenColors.muted.withValues(alpha: 0.55),
          disabledBackgroundColor: ZenColors.surfaceSoft.withValues(alpha: 0.6),
          side: const BorderSide(color: ZenColors.line),
        ),
      ),
    );
  }
}
