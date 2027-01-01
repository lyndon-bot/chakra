import 'dart:ui' show SemanticsAction;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/features/workout/widgets/manual_duration_stopwatch.dart';
import 'package:zen_monkey/features/workout/workout_timers.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

const Key _startKey = ValueKey<String>('workout.stopwatch.start');
const Key _pauseResumeKey = ValueKey<String>('workout.stopwatch.pause_resume');
const Key _stopKey = ValueKey<String>('workout.stopwatch.stop');
const Key _resetKey = ValueKey<String>('workout.stopwatch.reset');
const Key _statusKey = ValueKey<String>('workout.stopwatch.status');
const Key _clockKey = ValueKey<String>('workout.stopwatch.clock');

/// Mutable wall clock shared with the widget under test.
class _TestClock {
  _TestClock([DateTime? start]) : now = start ?? DateTime.utc(2026, 1, 1, 12);

  DateTime now;

  DateTime call() => now;

  void advance(Duration delta) {
    now = now.add(delta);
  }
}

Widget _app({
  required DateTime Function() clock,
  ManualDurationStopwatchHandle? handle,
  ManualDurationStopwatchLabels labels = const ManualDurationStopwatchLabels(),
  ValueChanged<int>? onStopped,
  VoidCallback? onReset,
  ValueChanged<WorkoutTimerSnapshot>? onChanged,
  double textScale = 1,
}) {
  return MaterialApp(
    theme: buildZenTheme(),
    home: Builder(
      builder: (context) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ManualDurationStopwatch(
                clock: clock,
                labels: labels,
                handle: handle,
                onStopped: onStopped,
                onReset: onReset,
                onChanged: onChanged,
              ),
            ),
          ),
        );
      },
    ),
  );
}

IconButton _button(WidgetTester tester, Key key) {
  return tester.widget<IconButton>(find.byKey(key));
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key));
  await tester.pump();
}

Future<void> _tick(
  WidgetTester tester,
  _TestClock clock,
  Duration delta,
) async {
  clock.advance(delta);
  // 200 ms is the widget's default ticker interval. Pumping one interval
  // fires the ticker without pumpAndSettle (which would hang while running).
  await tester.pump(const Duration(milliseconds: 200));
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
}

class _ManualDurationFormHarness extends StatefulWidget {
  const _ManualDurationFormHarness({required this.clock});

  final DateTime Function() clock;

  @override
  State<_ManualDurationFormHarness> createState() =>
      _ManualDurationFormHarnessState();
}

class _ManualDurationFormHarnessState
    extends State<_ManualDurationFormHarness> {
  final TextEditingController _durationController = TextEditingController();
  final ManualDurationStopwatchHandle _handle = ManualDurationStopwatchHandle();
  int? _saved;

  @override
  void dispose() {
    _durationController.dispose();
    super.dispose();
  }

  int? _resolveDuration() {
    final text = _durationController.text.trim();
    if (text.isNotEmpty) return int.tryParse(text);
    return _handle.runningDurationSeconds;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: buildZenTheme(),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ManualDurationStopwatch(
                clock: widget.clock,
                handle: _handle,
                onStopped: (seconds) => _durationController.text = '$seconds',
                onReset: _durationController.clear,
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey<String>('test.duration'),
                controller: _durationController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Duration (s)'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const ValueKey<String>('test.save'),
                onPressed: () => setState(() => _saved = _resolveDuration()),
                child: const Text('Save'),
              ),
              Text(
                'saved=${_saved ?? 'none'}',
                key: const ValueKey<String>('test.saved'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _durationText(WidgetTester tester) {
  return tester
      .widget<TextField>(find.byKey(const ValueKey<String>('test.duration')))
      .controller!
      .text;
}

void main() {
  testWidgets('idle state shows Ready, disabled actions, and no ticker', (
    tester,
  ) async {
    final clock = _TestClock();
    var clockReads = 0;
    DateTime readClock() {
      clockReads++;
      return clock.now;
    }

    final handle = ManualDurationStopwatchHandle();
    await tester.pumpWidget(_app(clock: readClock, handle: handle));

    expect(find.text('Stopwatch'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
    expect(find.byKey(_clockKey), findsOneWidget);
    expect(
      find.text('Stop copies the elapsed seconds into Duration.'),
      findsOneWidget,
    );

    expect(_button(tester, _startKey).onPressed, isNotNull);
    expect(_button(tester, _pauseResumeKey).onPressed, isNull);
    expect(_button(tester, _stopKey).onPressed, isNull);
    expect(_button(tester, _resetKey).onPressed, isNull);
    expect(find.byTooltip('Start'), findsOneWidget);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(find.byTooltip('Stop'), findsOneWidget);
    expect(find.byTooltip('Reset'), findsOneWidget);

    expect(handle.status, WorkoutTimerStatus.idle);
    expect(handle.isIdle, isTrue);
    expect(handle.hasStarted, isFalse);
    expect(handle.ceilSeconds, 0);

    final readsBeforePump = clockReads;
    await tester.pump(const Duration(seconds: 5));
    expect(
      clockReads,
      readsBeforePump,
      reason: 'idle stopwatch must not keep a periodic ticker',
    );
    expect(find.text('00:00'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('start, pause, resume, and stop update display and callbacks', (
    tester,
  ) async {
    final clock = _TestClock();
    var clockReads = 0;
    DateTime readClock() {
      clockReads++;
      return clock.now;
    }

    final handle = ManualDurationStopwatchHandle();
    final stopped = <int>[];
    final changes = <WorkoutTimerSnapshot>[];
    var resetCount = 0;

    await tester.pumpWidget(
      _app(
        clock: readClock,
        handle: handle,
        onStopped: stopped.add,
        onReset: () => resetCount++,
        onChanged: changes.add,
      ),
    );

    await _tap(tester, _startKey);
    expect(find.text('Running'), findsOneWidget);
    expect(handle.status, WorkoutTimerStatus.running);
    expect(handle.isRunning, isTrue);
    expect(handle.ceilSeconds, 1);
    expect(_button(tester, _startKey).onPressed, isNull);
    expect(_button(tester, _pauseResumeKey).onPressed, isNotNull);
    expect(_button(tester, _stopKey).onPressed, isNotNull);
    expect(_button(tester, _resetKey).onPressed, isNotNull);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(changes.last.status, WorkoutTimerStatus.running);
    expect(changes.last.ceilSeconds, 1);

    // Advance wall time without waiting for ticks: the next tick still
    // derives elapsed from the wall-clock timestamps.
    await _tick(tester, clock, const Duration(milliseconds: 5400));
    expect(find.text('00:05'), findsOneWidget);
    expect(handle.elapsed, const Duration(milliseconds: 5400));
    expect(handle.ceilSeconds, 6);
    expect(changes.last.status, WorkoutTimerStatus.running);
    expect(changes.last.elapsed, const Duration(milliseconds: 5400));
    expect(changes.last.ceilSeconds, 6);

    await _tap(tester, _pauseResumeKey);
    expect(find.text('Paused'), findsOneWidget);
    expect(find.byTooltip('Resume'), findsOneWidget);
    expect(handle.status, WorkoutTimerStatus.paused);
    expect(handle.ceilSeconds, 6);
    expect(changes.last.status, WorkoutTimerStatus.paused);
    expect(_button(tester, _pauseResumeKey).onPressed, isNotNull);
    expect(_button(tester, _stopKey).onPressed, isNotNull);
    expect(_button(tester, _resetKey).onPressed, isNotNull);

    // No ticker may run while paused: 30 seconds of pumping must neither
    // fire the clock nor change the display.
    final pausedReads = clockReads;
    clock.advance(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 30));
    expect(clockReads, pausedReads, reason: 'no ticker while paused');
    expect(find.text('00:05'), findsOneWidget);
    expect(handle.ceilSeconds, 6);

    await _tap(tester, _pauseResumeKey);
    expect(find.text('Running'), findsOneWidget);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(changes.last.status, WorkoutTimerStatus.running);

    await _tick(tester, clock, const Duration(milliseconds: 1100));
    expect(find.text('00:06'), findsOneWidget);
    expect(handle.ceilSeconds, 7);

    await _tap(tester, _stopKey);
    expect(find.text('Stopped'), findsOneWidget);
    expect(stopped, [7]);
    expect(handle.status, WorkoutTimerStatus.stopped);
    expect(handle.isStopped, isTrue);
    expect(handle.ceilSeconds, 7);
    expect(changes.last.status, WorkoutTimerStatus.stopped);
    expect(_button(tester, _startKey).onPressed, isNotNull);
    expect(_button(tester, _pauseResumeKey).onPressed, isNull);
    expect(_button(tester, _stopKey).onPressed, isNull);
    expect(_button(tester, _resetKey).onPressed, isNotNull);

    // No ticker may run while stopped.
    final stoppedReads = clockReads;
    clock.advance(const Duration(seconds: 30));
    await tester.pump(const Duration(seconds: 30));
    expect(clockReads, stoppedReads, reason: 'no ticker while stopped');
    expect(find.text('00:06'), findsOneWidget);
    expect(stopped, [7], reason: 'Stop must not fire again on its own');

    // Start after Stop begins a fresh run; the parent gets the new value only
    // when the user stops again.
    await _tap(tester, _startKey);
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
    expect(handle.ceilSeconds, 1);
    expect(stopped, [7]);
    await _tap(tester, _stopKey);
    expect(stopped, [7, 1]);
    expect(resetCount, 0);
    await _unmount(tester);
  });

  testWidgets('reset clears elapsed and invokes onReset instead of onStopped', (
    tester,
  ) async {
    final clock = _TestClock();
    var clockReads = 0;
    DateTime readClock() {
      clockReads++;
      return clock.now;
    }

    final handle = ManualDurationStopwatchHandle();
    final stopped = <int>[];
    var resetCount = 0;

    await tester.pumpWidget(
      _app(
        clock: readClock,
        handle: handle,
        onStopped: stopped.add,
        onReset: () => resetCount++,
      ),
    );

    await _tap(tester, _startKey);
    await _tick(tester, clock, const Duration(milliseconds: 2300));
    expect(find.text('00:02'), findsOneWidget);
    expect(handle.ceilSeconds, 3);

    await _tap(tester, _resetKey);
    expect(resetCount, 1);
    expect(stopped, isEmpty);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);
    expect(handle.status, WorkoutTimerStatus.idle);
    expect(handle.hasStarted, isFalse);
    expect(handle.ceilSeconds, 0);
    expect(_button(tester, _startKey).onPressed, isNotNull);
    expect(_button(tester, _resetKey).onPressed, isNull);

    final resetReads = clockReads;
    clock.advance(const Duration(seconds: 10));
    await tester.pump(const Duration(seconds: 10));
    expect(clockReads, resetReads, reason: 'no ticker after reset');
    expect(find.text('00:00'), findsOneWidget);

    // Reset also clears a stopped timer.
    await _tap(tester, _startKey);
    await _tick(tester, clock, const Duration(milliseconds: 600));
    await _tap(tester, _stopKey);
    expect(stopped, [1]);
    await _tap(tester, _resetKey);
    expect(resetCount, 2);
    expect(stopped, [1]);
    expect(find.text('00:00'), findsOneWidget);
    expect(handle.ceilSeconds, 0);
    await _unmount(tester);
  });

  testWidgets('stop copies ceil seconds at exact boundaries and minimum one', (
    tester,
  ) async {
    final clock = _TestClock();
    final handle = ManualDurationStopwatchHandle();
    final stopped = <int>[];

    await tester.pumpWidget(
      _app(clock: clock.call, handle: handle, onStopped: stopped.add),
    );

    // Exactly one second -> ceil is 1 (not 2).
    await _tap(tester, _startKey);
    await _tick(tester, clock, const Duration(seconds: 1));
    expect(find.text('00:01'), findsOneWidget);
    expect(handle.ceilSeconds, 1);
    await _tap(tester, _stopKey);
    expect(stopped, [1]);

    // One second plus one microsecond -> ceil is 2.
    await _tap(tester, _startKey);
    clock.advance(const Duration(seconds: 1, microseconds: 1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('00:01'), findsOneWidget);
    expect(handle.ceilSeconds, 2);
    await _tap(tester, _stopKey);
    expect(stopped, [1, 2]);

    // Stopping immediately after Start still yields the minimum of 1.
    await _tap(tester, _startKey);
    expect(handle.ceilSeconds, 1);
    await _tap(tester, _stopKey);
    expect(stopped, [1, 2, 1]);
    await _unmount(tester);
  });

  testWidgets('leaving the form discards a running timer without auto-fill', (
    tester,
  ) async {
    final clock = _TestClock();
    final handle = ManualDurationStopwatchHandle();
    final stopped = <int>[];
    var resetCount = 0;

    await tester.pumpWidget(
      _app(
        clock: clock.call,
        handle: handle,
        onStopped: stopped.add,
        onReset: () => resetCount++,
      ),
    );

    await _tap(tester, _startKey);
    await _tick(tester, clock, const Duration(seconds: 3, milliseconds: 400));
    expect(handle.status, WorkoutTimerStatus.running);
    expect(handle.ceilSeconds, 4);

    // Simulate navigating away / closing the form: the widget is unmounted
    // while the timer is still running.
    await _unmount(tester);
    await tester.pump(const Duration(seconds: 1));

    expect(
      stopped,
      isEmpty,
      reason: 'dispose must not auto-fill the duration field',
    );
    expect(resetCount, 0);
    expect(handle.status, WorkoutTimerStatus.idle);
    expect(handle.hasStarted, isFalse);
    expect(handle.ceilSeconds, 0);
    expect(handle.elapsed, Duration.zero);
    expect(handle.snapshot, WorkoutTimerSnapshot.idle);
  });

  testWidgets('icon buttons have tooltips, semantics, and 48dp targets', (
    tester,
  ) async {
    final clock = _TestClock();
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_app(clock: clock.call, textScale: 2));

    for (final key in [_startKey, _pauseResumeKey, _stopKey, _resetKey]) {
      final size = tester.getSize(find.byKey(key));
      expect(size.width, greaterThanOrEqualTo(48), reason: 'width for $key');
      expect(size.height, greaterThanOrEqualTo(48), reason: 'height for $key');
    }

    final startNode = tester.getSemantics(find.byKey(_startKey));
    expect(startNode.label, contains('Start'));
    expect(startNode.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

    var statusNode = tester.getSemantics(find.byKey(_statusKey));
    expect(statusNode.label, 'Ready');
    expect(
      statusNode.getSemanticsData().flagsCollection.isLiveRegion,
      isTrue,
      reason: 'state changes must be announced through a live region',
    );

    await _tap(tester, _startKey);
    statusNode = tester.getSemantics(find.byKey(_statusKey));
    expect(statusNode.label, 'Running');
    expect(statusNode.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    expect(find.byTooltip('Pause'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(_pauseResumeKey)).label,
      contains('Pause'),
    );

    await _tap(tester, _pauseResumeKey);
    statusNode = tester.getSemantics(find.byKey(_statusKey));
    expect(statusNode.label, 'Paused');
    expect(find.byTooltip('Resume'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(_pauseResumeKey)).label,
      contains('Resume'),
    );

    await _tap(tester, _stopKey);
    statusNode = tester.getSemantics(find.byKey(_statusKey));
    expect(statusNode.label, 'Stopped');
    await _tap(tester, _resetKey);
    statusNode = tester.getSemantics(find.byKey(_statusKey));
    expect(statusNode.label, 'Ready');

    expect(
      find.bySemanticsLabel('Elapsed time: 00:00'),
      findsOneWidget,
      reason: 'clock exposes a descriptive elapsed semantics label',
    );
    await _unmount(tester);
    semantics.dispose();
  });

  testWidgets('renders at 200% text scale in a narrow phone width', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final clock = _TestClock();
    await tester.pumpWidget(_app(clock: clock.call, textScale: 2));
    expect(tester.takeException(), isNull);
    expect(find.text('Stopwatch'), findsOneWidget);
    expect(find.text('00:00'), findsOneWidget);

    await _tap(tester, _startKey);
    await _tick(
      tester,
      clock,
      const Duration(hours: 1, minutes: 2, seconds: 3),
    );
    expect(find.text('1:02:03'), findsOneWidget);
    expect(tester.takeException(), isNull);

    for (final key in [_startKey, _pauseResumeKey, _stopKey, _resetKey]) {
      expect(find.byKey(key), findsOneWidget);
    }
    // The controls remain usable at 200% text scale.
    await _tap(tester, _pauseResumeKey);
    expect(find.text('Paused'), findsOneWidget);
    await _tap(tester, _stopKey);
    expect(find.text('Stopped'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _unmount(tester);
  });

  testWidgets('custom labels and tooltips are used throughout', (tester) async {
    final clock = _TestClock();
    const labels = ManualDurationStopwatchLabels(
      title: 'Cronómetro',
      start: 'Iniciar',
      pause: 'Pausar',
      resume: 'Reanudar',
      stop: 'Detener',
      reset: 'Restablecer',
      ready: 'Listo',
      running: 'En marcha',
      paused: 'En pausa',
      stopped: 'Detenido',
      elapsedLabel: 'Tiempo transcurrido',
      hint: 'Detener copia los segundos en Duración.',
    );

    await tester.pumpWidget(_app(clock: clock.call, labels: labels));
    expect(find.text('Cronómetro'), findsOneWidget);
    expect(find.text('Listo'), findsOneWidget);
    expect(find.byTooltip('Iniciar'), findsOneWidget);
    expect(find.byTooltip('Pausar'), findsOneWidget);
    expect(find.byTooltip('Detener'), findsOneWidget);
    expect(find.byTooltip('Restablecer'), findsOneWidget);
    expect(
      find.text('Detener copia los segundos en Duración.'),
      findsOneWidget,
    );

    await _tap(tester, _startKey);
    expect(find.text('En marcha'), findsOneWidget);
    await _tap(tester, _pauseResumeKey);
    expect(find.text('En pausa'), findsOneWidget);
    expect(find.byTooltip('Reanudar'), findsOneWidget);
    await _tap(tester, _stopKey);
    expect(find.text('Detenido'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('handle exposes running duration seconds only while running', (
    tester,
  ) async {
    final clock = _TestClock();
    final handle = ManualDurationStopwatchHandle();

    await tester.pumpWidget(_app(clock: clock.call, handle: handle));
    expect(handle.runningDurationSeconds, isNull);

    await _tap(tester, _startKey);
    expect(handle.runningDurationSeconds, 1);
    await _tick(tester, clock, const Duration(milliseconds: 3400));
    expect(handle.runningDurationSeconds, 4);

    await _tap(tester, _pauseResumeKey);
    expect(handle.status, WorkoutTimerStatus.paused);
    expect(handle.ceilSeconds, 4);
    expect(
      handle.runningDurationSeconds,
      isNull,
      reason: 'paused timers are not the approved Save fallback',
    );

    await _tap(tester, _pauseResumeKey);
    await _tick(tester, clock, const Duration(milliseconds: 700));
    expect(handle.runningDurationSeconds, 5);

    await _tap(tester, _stopKey);
    expect(handle.ceilSeconds, 5);
    expect(
      handle.runningDurationSeconds,
      isNull,
      reason: 'stopped timers rely on the explicit Stop copy',
    );

    await _tap(tester, _resetKey);
    expect(handle.runningDurationSeconds, isNull);
    await _unmount(tester);
    expect(handle.runningDurationSeconds, isNull);
  });

  testWidgets('handle follows the mounted timer and detaches on swap', (
    tester,
  ) async {
    final clock = _TestClock();
    final first = ManualDurationStopwatchHandle();
    final second = ManualDurationStopwatchHandle();

    await tester.pumpWidget(_app(clock: clock.call, handle: first));
    await _tap(tester, _startKey);
    await _tick(tester, clock, const Duration(milliseconds: 1200));
    expect(first.status, WorkoutTimerStatus.running);
    expect(first.ceilSeconds, 2);

    // Rebuilding with a different handle keeps the run alive and moves the
    // live readout to the new handle.
    await tester.pumpWidget(_app(clock: clock.call, handle: second));
    expect(second.status, WorkoutTimerStatus.running);
    expect(second.ceilSeconds, 2);
    expect(first.status, WorkoutTimerStatus.idle);
    expect(first.hasStarted, isFalse);
    expect(first.ceilSeconds, 0);

    await _tap(tester, _stopKey);
    expect(second.status, WorkoutTimerStatus.stopped);
    expect(second.ceilSeconds, 2);
    await _unmount(tester);
    expect(second.status, WorkoutTimerStatus.idle);
  });

  testWidgets(
    'parent save contract: field wins, running fallback, stop/reset',
    (tester) async {
      final clock = _TestClock();
      await tester.pumpWidget(_ManualDurationFormHarness(clock: clock.call));

      // A non-empty manual field always wins, even while the timer is running.
      await _tap(tester, _startKey);
      await _tick(tester, clock, const Duration(milliseconds: 2200));
      await tester.enterText(
        find.byKey(const ValueKey<String>('test.duration')),
        '12',
      );
      await tester.tap(find.byKey(const ValueKey<String>('test.save')));
      await tester.pump();
      expect(find.text('saved=12'), findsOneWidget);

      // An empty field while running uses the live ceil seconds.
      await tester.enterText(
        find.byKey(const ValueKey<String>('test.duration')),
        '',
      );
      await tester.tap(find.byKey(const ValueKey<String>('test.save')));
      await tester.pump();
      expect(find.text('saved=3'), findsOneWidget);

      // Stop copies the ceil seconds into the editable field; a later Save uses
      // that value.
      await tester.tap(find.byKey(_stopKey));
      await tester.pump();
      expect(_durationText(tester), '3');
      await tester.tap(find.byKey(const ValueKey<String>('test.save')));
      await tester.pump();
      expect(find.text('saved=3'), findsOneWidget);

      // Reset clears the field; saving an empty field after reset has no
      // stopwatch fallback.
      await tester.tap(find.byKey(_resetKey));
      await tester.pump();
      expect(_durationText(tester), '');
      await tester.tap(find.byKey(const ValueKey<String>('test.save')));
      await tester.pump();
      expect(find.text('saved=none'), findsOneWidget);

      // Paused timers are not the approved Save fallback; Stop still supplies
      // the frozen value explicitly.
      await _tap(tester, _startKey);
      await _tick(tester, clock, const Duration(milliseconds: 1400));
      await tester.tap(find.byKey(_pauseResumeKey));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('test.save')));
      await tester.pump();
      expect(find.text('saved=none'), findsOneWidget);
      await tester.tap(find.byKey(_stopKey));
      await tester.pump();
      expect(_durationText(tester), '2');
      await tester.tap(find.byKey(const ValueKey<String>('test.save')));
      await tester.pump();
      expect(find.text('saved=2'), findsOneWidget);
      await _unmount(tester);
    },
  );
}
