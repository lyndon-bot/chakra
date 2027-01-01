import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/features/workout/workout_timers.dart';

/// Mutable wall clock injected into [WorkoutTimer] for deterministic tests.
class _FakeClock {
  _FakeClock([DateTime? start]) : now = start ?? DateTime.utc(2026, 1, 1, 12);

  DateTime now;

  DateTime call() => now;

  void advance(Duration delta) {
    now = now.add(delta);
  }
}

void main() {
  group('WorkoutTimer', () {
    test('starts idle with zero elapsed and no-op transitions', () {
      final clock = _FakeClock();
      final timer = WorkoutTimer(now: clock.call);

      expect(timer.status, WorkoutTimerStatus.idle);
      expect(timer.isIdle, isTrue);
      expect(timer.hasStarted, isFalse);
      expect(timer.elapsed, Duration.zero);
      expect(timer.ceilSeconds, 0);
      expect(timer.snapshot(), WorkoutTimerSnapshot.idle);
      expect(timer.snapshot().hasStarted, isFalse);

      expect(timer.pause(), isFalse);
      expect(timer.resume(), isFalse);
      expect(timer.stop(), isFalse);
      expect(timer.reset(), isFalse);
      expect(timer.status, WorkoutTimerStatus.idle);
      expect(timer.elapsed, Duration.zero);
      expect(timer.ceilSeconds, 0);
    });

    test('start begins a run with ceil seconds clamped to at least 1', () {
      final clock = _FakeClock();
      final timer = WorkoutTimer(now: clock.call);

      expect(timer.start(), isTrue);
      expect(timer.status, WorkoutTimerStatus.running);
      expect(timer.isRunning, isTrue);
      expect(timer.hasStarted, isTrue);
      expect(timer.elapsed, Duration.zero);
      expect(timer.ceilSeconds, 1);

      final snapshot = timer.snapshot();
      expect(snapshot.status, WorkoutTimerStatus.running);
      expect(snapshot.elapsed, Duration.zero);
      expect(snapshot.ceilSeconds, 1);
      expect(snapshot.hasStarted, isTrue);
      expect(snapshot.isRunning, isTrue);

      // Starting again while active is a no-op and does not restart the run.
      clock.advance(const Duration(seconds: 2));
      expect(timer.start(), isFalse);
      expect(timer.elapsed, const Duration(seconds: 2));
      expect(timer.ceilSeconds, 2);
    });

    test('pause, resume, stop, and reset move through explicit states', () {
      final clock = _FakeClock();
      final timer = WorkoutTimer(now: clock.call);
      timer.start();

      clock.advance(const Duration(milliseconds: 2400));
      expect(timer.elapsed, const Duration(milliseconds: 2400));
      expect(timer.ceilSeconds, 3);

      expect(timer.pause(), isTrue);
      expect(timer.status, WorkoutTimerStatus.paused);
      expect(timer.isPaused, isTrue);
      expect(timer.elapsed, const Duration(milliseconds: 2400));
      expect(timer.ceilSeconds, 3);

      // Time while paused is excluded from elapsed time.
      clock.advance(const Duration(seconds: 10));
      expect(timer.elapsed, const Duration(milliseconds: 2400));
      expect(timer.pause(), isFalse);

      expect(timer.resume(), isTrue);
      expect(timer.status, WorkoutTimerStatus.running);
      expect(timer.isRunning, isTrue);
      clock.advance(const Duration(milliseconds: 1100));
      expect(timer.elapsed, const Duration(milliseconds: 3500));
      expect(timer.ceilSeconds, 4);

      expect(timer.stop(), isTrue);
      expect(timer.status, WorkoutTimerStatus.stopped);
      expect(timer.isStopped, isTrue);
      expect(timer.elapsed, const Duration(milliseconds: 3500));
      expect(timer.ceilSeconds, 4);

      // Stopped time does not advance, and invalid transitions are no-ops.
      clock.advance(const Duration(seconds: 5));
      expect(timer.elapsed, const Duration(milliseconds: 3500));
      expect(timer.ceilSeconds, 4);
      expect(timer.pause(), isFalse);
      expect(timer.resume(), isFalse);
      expect(timer.stop(), isFalse);
      expect(timer.start(), isTrue);
      expect(timer.status, WorkoutTimerStatus.running);
      expect(timer.elapsed, Duration.zero);
      expect(timer.ceilSeconds, 1);

      expect(timer.reset(), isTrue);
      expect(timer.status, WorkoutTimerStatus.idle);
      expect(timer.hasStarted, isFalse);
      expect(timer.elapsed, Duration.zero);
      expect(timer.ceilSeconds, 0);
      expect(timer.reset(), isFalse);
    });

    test('stop from paused preserves the frozen elapsed time', () {
      final clock = _FakeClock();
      final timer = WorkoutTimer(now: clock.call);
      timer.start();
      clock.advance(const Duration(milliseconds: 2200));
      timer.pause();
      clock.advance(const Duration(seconds: 30));

      expect(timer.stop(), isTrue);
      expect(timer.status, WorkoutTimerStatus.stopped);
      expect(timer.elapsed, const Duration(milliseconds: 2200));
      expect(timer.ceilSeconds, 3);

      clock.advance(const Duration(seconds: 30));
      expect(timer.elapsed, const Duration(milliseconds: 2200));
    });

    test('ceil rounds up and respects exact whole-second boundaries', () {
      const cases = <(Duration, int)>[
        (Duration.zero, 1),
        (Duration(microseconds: 1), 1),
        (Duration(microseconds: 999999), 1),
        (Duration(seconds: 1), 1),
        (Duration(seconds: 1, microseconds: 1), 2),
        (Duration(milliseconds: 1500), 2),
        (Duration(seconds: 2), 2),
        (Duration(seconds: 2, microseconds: 1), 3),
        (Duration(seconds: 59, microseconds: 1), 60),
        (Duration(hours: 1), 3600),
        (Duration(hours: 1, microseconds: 1), 3601),
      ];

      for (final (elapsed, expected) in cases) {
        final clock = _FakeClock();
        final timer = WorkoutTimer(now: clock.call);
        timer.start();
        clock.advance(elapsed);

        expect(timer.ceilSeconds, expected, reason: 'ceil for $elapsed');
        expect(
          timer.snapshot().ceilSeconds,
          expected,
          reason: 'snapshot ceil for $elapsed',
        );
        expect(
          timer.elapsed,
          elapsed,
          reason: 'elapsed should stay exact for $elapsed',
        );
      }
    });

    test('missing ticks and forward clock jumps do not lose elapsed time', () {
      final clock = _FakeClock();
      final timer = WorkoutTimer(now: clock.call);
      timer.start();

      // No ticker exists in the helper; a large wall-clock jump is reflected
      // immediately on the next read.
      clock.advance(const Duration(seconds: 42, milliseconds: 250));
      expect(timer.elapsed, const Duration(seconds: 42, milliseconds: 250));
      expect(timer.ceilSeconds, 43);
      expect(timer.snapshot().ceilSeconds, 43);

      timer.stop();
      expect(timer.ceilSeconds, 43);
      expect(timer.elapsed, const Duration(seconds: 42, milliseconds: 250));
    });

    test('pause and resume exclude paused wall time exactly', () {
      final clock = _FakeClock();
      final timer = WorkoutTimer(now: clock.call);
      timer.start();
      clock.advance(const Duration(seconds: 3));
      timer.pause();

      // A long paused interval plus reading the timer repeatedly must not
      // accumulate time.
      clock.advance(const Duration(minutes: 20));
      expect(timer.elapsed, const Duration(seconds: 3));
      expect(timer.ceilSeconds, 3);

      timer.resume();
      clock.advance(const Duration(seconds: 2));
      expect(timer.elapsed, const Duration(seconds: 5));
      expect(timer.ceilSeconds, 5);
      timer.stop();
      expect(timer.elapsed, const Duration(seconds: 5));
    });

    test(
      'backwards clock changes never go negative or regress the display',
      () {
        final start = DateTime.utc(2026, 1, 1, 12);
        final clock = _FakeClock(start);
        final timer = WorkoutTimer(now: clock.call);
        timer.start();
        clock.advance(const Duration(seconds: 5));
        expect(timer.elapsed, const Duration(seconds: 5));
        expect(timer.ceilSeconds, 5);

        // Wall clock jumps ten seconds before the start.
        clock.now = start.subtract(const Duration(seconds: 10));
        expect(timer.elapsed, const Duration(seconds: 5));
        expect(timer.ceilSeconds, 5);

        // Time moving while still behind the start does not regress or go
        // negative.
        clock.advance(const Duration(seconds: 2));
        expect(timer.elapsed, const Duration(seconds: 5));
        expect(timer.elapsed.isNegative, isFalse);

        // Once wall time passes the previous high-water mark it advances again.
        clock.now = start.add(const Duration(seconds: 6));
        expect(timer.elapsed, const Duration(seconds: 6));
        expect(timer.ceilSeconds, 6);

        // Stopping immediately after a backwards jump holds elapsed rather than
        // capturing a negative or reduced value.
        clock.now = start.subtract(const Duration(minutes: 5));
        expect(timer.stop(), isTrue);
        expect(timer.elapsed, const Duration(seconds: 6));
        expect(timer.ceilSeconds, 6);
        expect(timer.stop(), isFalse);
      },
    );

    test('a clock rollback while paused and resume still start cleanly', () {
      final start = DateTime.utc(2026, 1, 1, 12);
      final clock = _FakeClock(start);
      final timer = WorkoutTimer(now: clock.call);
      timer.start();
      clock.advance(const Duration(seconds: 4));
      timer.pause();

      clock.now = start.subtract(const Duration(minutes: 1));
      expect(timer.elapsed, const Duration(seconds: 4));
      timer.resume();
      clock.advance(const Duration(seconds: 2));
      expect(timer.elapsed, const Duration(seconds: 6));
      expect(timer.ceilSeconds, 6);
      timer.stop();
      expect(timer.elapsed, const Duration(seconds: 6));
    });

    test('start, pause, and resume reject invalid transitions', () {
      final clock = _FakeClock();
      final timer = WorkoutTimer(now: clock.call);
      timer.start();
      clock.advance(const Duration(seconds: 1));
      timer.pause();

      // Start must not silently discard a paused run.
      expect(timer.start(), isFalse);
      expect(timer.status, WorkoutTimerStatus.paused);
      expect(timer.elapsed, const Duration(seconds: 1));

      timer.resume();
      expect(timer.start(), isFalse);
      expect(timer.status, WorkoutTimerStatus.running);

      timer.resume();
      expect(timer.status, WorkoutTimerStatus.running);
      clock.advance(const Duration(seconds: 1));
      expect(timer.elapsed, const Duration(seconds: 2));
      expect(timer.pause(), isTrue);
      expect(timer.pause(), isFalse);
      expect(timer.stop(), isTrue);
      expect(timer.stop(), isFalse);
    });

    test('starting after stop begins a fresh run', () {
      final clock = _FakeClock();
      final timer = WorkoutTimer(now: clock.call);
      timer.start();
      clock.advance(const Duration(seconds: 5));
      timer.stop();
      expect(timer.ceilSeconds, 5);

      expect(timer.start(), isTrue);
      expect(timer.status, WorkoutTimerStatus.running);
      expect(timer.elapsed, Duration.zero);
      expect(timer.ceilSeconds, 1);

      clock.advance(const Duration(seconds: 1));
      timer.stop();
      expect(timer.ceilSeconds, 1);
    });

    test('snapshots compare by value', () {
      const snapshot = WorkoutTimerSnapshot(
        status: WorkoutTimerStatus.paused,
        elapsed: Duration(seconds: 2),
        ceilSeconds: 2,
      );
      const same = WorkoutTimerSnapshot(
        status: WorkoutTimerStatus.paused,
        elapsed: Duration(seconds: 2),
        ceilSeconds: 2,
      );
      const different = WorkoutTimerSnapshot(
        status: WorkoutTimerStatus.paused,
        elapsed: Duration(seconds: 2),
        ceilSeconds: 3,
      );

      expect(snapshot, same);
      expect(snapshot.hashCode, same.hashCode);
      expect(snapshot, isNot(different));
      expect(snapshot.isPaused, isTrue);
      expect(snapshot.isRunning, isFalse);
      expect(snapshot.hasStarted, isTrue);
      expect(snapshot.toString(), contains('paused'));
    });
  });

  group('formatWorkoutTimerClock', () {
    test('formats minutes and seconds under one hour', () {
      expect(formatWorkoutTimerClock(Duration.zero), '00:00');
      expect(
        formatWorkoutTimerClock(const Duration(milliseconds: 999)),
        '00:00',
      );
      expect(formatWorkoutTimerClock(const Duration(seconds: 1)), '00:01');
      expect(formatWorkoutTimerClock(const Duration(seconds: 59)), '00:59');
      expect(
        formatWorkoutTimerClock(const Duration(seconds: 59, milliseconds: 999)),
        '00:59',
      );
      expect(formatWorkoutTimerClock(const Duration(minutes: 1)), '01:00');
      expect(formatWorkoutTimerClock(const Duration(minutes: 59)), '59:00');
      expect(formatWorkoutTimerClock(const Duration(seconds: 3599)), '59:59');
    });

    test('adds an unpadded hour from one hour onward', () {
      expect(formatWorkoutTimerClock(const Duration(hours: 1)), '1:00:00');
      expect(
        formatWorkoutTimerClock(
          const Duration(hours: 1, minutes: 1, seconds: 1),
        ),
        '1:01:01',
      );
      expect(formatWorkoutTimerClock(const Duration(hours: 25)), '25:00:00');
    });

    test('clamps negative durations to 00:00', () {
      expect(formatWorkoutTimerClock(const Duration(seconds: -5)), '00:00');
    });
  });
}
