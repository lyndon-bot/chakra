import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/domain/workout/set_timing.dart';

/// Mutable wall clock injected into [SetTiming] for deterministic tests.
class _FakeClock {
  _FakeClock([DateTime? start]) : now = start ?? DateTime.utc(2027, 1, 1, 12);

  DateTime now;

  DateTime call() => now;

  void advance(Duration delta) {
    now = now.add(delta);
  }
}

void main() {
  group('SetTiming', () {
    test('starts idle with no timing fields and no-op transitions', () {
      final clock = _FakeClock();
      final timing = SetTiming(clock: clock.call);

      expect(timing.hasStarted, isFalse);
      expect(timing.isIdle, isTrue);
      expect(timing.isRunning, isFalse);
      expect(timing.isPaused, isFalse);
      expect(timing.startedAtUtc, isNull);
      expect(timing.activeSeconds, isNull);
      expect(timing.elapsed, Duration.zero);
      expect(timing.pause(), isFalse);
      expect(timing.resume(), isFalse);
      expect(timing.reset(), isFalse);
      expect(timing.activeSeconds, isNull);
    });

    test(
      'start records UTC start and clamps active seconds to at least one',
      () {
        final start = DateTime.utc(2027, 1, 1, 12);
        final clock = _FakeClock(start);
        final timing = SetTiming(clock: clock.call);

        expect(timing.start(), isTrue);
        expect(timing.isRunning, isTrue);
        expect(timing.hasStarted, isTrue);
        expect(timing.startedAtUtc, start);
        expect(timing.elapsed, Duration.zero);
        expect(
          timing.activeSeconds,
          1,
          reason: 'a started set has a minimum of one active second',
        );

        // Starting again never restarts the run or replaces the start instant.
        clock.advance(const Duration(seconds: 2));
        expect(timing.start(), isFalse);
        expect(timing.startedAtUtc, start);
        expect(timing.elapsed, const Duration(seconds: 2));
        expect(timing.activeSeconds, 2);
      },
    );

    test('active seconds round up at whole-second boundaries', () {
      const cases = <(Duration, int)>[
        (Duration.zero, 1),
        (Duration(microseconds: 1), 1),
        (Duration(milliseconds: 999), 1),
        (Duration(seconds: 1), 1),
        (Duration(seconds: 1, microseconds: 1), 2),
        (Duration(milliseconds: 1500), 2),
        (Duration(seconds: 2), 2),
        (Duration(seconds: 2, microseconds: 1), 3),
      ];

      for (final (elapsed, expected) in cases) {
        final clock = _FakeClock();
        final timing = SetTiming(clock: clock.call);
        timing.start();
        clock.advance(elapsed);
        expect(timing.activeSeconds, expected, reason: 'active for $elapsed');
        expect(timing.elapsed, elapsed, reason: 'exact elapsed for $elapsed');
      }
    });

    test('pause and resume exclude background time from active seconds', () {
      final start = DateTime.utc(2027, 1, 1, 12);
      final clock = _FakeClock(start);
      final timing = SetTiming(clock: clock.call);
      timing.start();

      clock.advance(const Duration(milliseconds: 1400));
      expect(timing.pause(), isTrue);
      expect(timing.isPaused, isTrue);
      expect(timing.isRunning, isFalse);
      expect(timing.startedAtUtc, start);
      expect(timing.activeSeconds, 2);

      // A long interval away from the app is excluded.
      clock.advance(const Duration(hours: 2));
      expect(timing.elapsed, const Duration(milliseconds: 1400));
      expect(timing.activeSeconds, 2);
      expect(timing.pause(), isFalse);
      expect(timing.resume(), isTrue);
      expect(timing.isRunning, isTrue);
      expect(timing.startedAtUtc, start);

      clock.advance(const Duration(milliseconds: 600));
      expect(timing.elapsed, const Duration(seconds: 2));
      expect(timing.activeSeconds, 2);
      clock.advance(const Duration(milliseconds: 100));
      expect(timing.activeSeconds, 3);
      expect(timing.startedAtUtc, start);
    });

    test('backwards clock never goes negative or regresses active time', () {
      final start = DateTime.utc(2027, 1, 1, 12);
      final clock = _FakeClock(start);
      final timing = SetTiming(clock: clock.call);
      timing.start();
      clock.advance(const Duration(seconds: 5));
      expect(timing.elapsed, const Duration(seconds: 5));
      expect(timing.activeSeconds, 5);
      expect(timing.startedAtUtc, start);

      // Clock jumps before the start instant: high-water time is held.
      clock.now = start.subtract(const Duration(seconds: 10));
      expect(timing.elapsed, const Duration(seconds: 5));
      expect(timing.activeSeconds, 5);
      expect(timing.startedAtUtc, start);

      // Once wall time catches up past the old high-water mark, it follows it.
      clock.now = start.add(const Duration(seconds: 6));
      expect(timing.elapsed, const Duration(seconds: 6));
      expect(timing.activeSeconds, 6);
    });

    test('reset discards unsaved draft timing and allows a fresh start', () {
      final start = DateTime.utc(2027, 1, 1, 12);
      final clock = _FakeClock(start);
      final timing = SetTiming(clock: clock.call);
      timing.start();
      clock.advance(const Duration(seconds: 4));
      expect(timing.activeSeconds, 4);

      expect(timing.reset(), isTrue);
      expect(timing.isIdle, isTrue);
      expect(timing.startedAtUtc, isNull);
      expect(timing.activeSeconds, isNull);
      expect(timing.elapsed, Duration.zero);

      clock.advance(const Duration(minutes: 5));
      expect(timing.start(), isTrue);
      expect(
        timing.startedAtUtc,
        start.add(const Duration(minutes: 5, seconds: 4)),
        reason: 'a fresh run captures a fresh start time',
      );
      expect(timing.activeSeconds, 1);
    });
  });
}
