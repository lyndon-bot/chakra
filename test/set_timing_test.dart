import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/domain/workout/set_timing.dart';

/// Mutable monotonic elapsed-time source injected into [SetTiming].
class _FakeMonotonicClock {
  Duration now = Duration.zero;

  Duration call() => now;

  void advance(Duration delta) {
    now += delta;
  }
}

void main() {
  group('SetTiming', () {
    test('stays untimed and idle until Start set is tapped', () {
      final clock = _FakeMonotonicClock();
      final timing = SetTiming(clock: clock.call);

      expect(timing.hasStarted, isFalse);
      expect(timing.isIdle, isTrue);
      expect(timing.isRunning, isFalse);
      expect(timing.isPaused, isFalse);
      expect(timing.isStopped, isFalse);
      expect(timing.timingActiveMs, isNull);
      expect(timing.repMarks, isEmpty);
      expect(timing.markedReps, 0);
      expect(timing.pause(), isFalse);
      expect(timing.resume(), isFalse);
      expect(timing.markRep(), isFalse);
      expect(timing.stop(), isFalse);
      expect(timing.reset(), isFalse);

      // Time passing before an explicit tap must not count.
      clock.advance(const Duration(seconds: 30));
      expect(timing.timingActiveMs, isNull);
      expect(timing.elapsed, Duration.zero);
    });

    test(
      'start requires the tap and records a zero-minimum millisecond value',
      () {
        final clock = _FakeMonotonicClock();
        final timing = SetTiming(clock: clock.call);

        clock.advance(const Duration(seconds: 10));
        expect(timing.start(), isTrue);
        expect(timing.isRunning, isTrue);
        expect(timing.hasStarted, isTrue);
        expect(timing.timingActiveMs, 0);
        expect(timing.start(), isFalse);

        clock.advance(const Duration(milliseconds: 1500));
        expect(timing.timingActiveMs, 1500);
        expect(timing.elapsed, const Duration(milliseconds: 1500));

        clock.advance(const Duration(microseconds: 999));
        expect(
          timing.timingActiveMs,
          1500,
          reason: 'fractional milliseconds truncate to whole milliseconds',
        );
        clock.advance(const Duration(microseconds: 1));
        expect(timing.timingActiveMs, 1501);
      },
    );

    test('pause and resume exclude foreground-inactive time', () {
      final clock = _FakeMonotonicClock();
      final timing = SetTiming(clock: clock.call);
      timing.start();

      clock.advance(const Duration(milliseconds: 1200));
      expect(timing.pause(), isTrue);
      expect(timing.isPaused, isTrue);
      expect(timing.isRunning, isFalse);
      expect(timing.timingActiveMs, 1200);

      clock.advance(const Duration(hours: 2));
      expect(timing.timingActiveMs, 1200);
      expect(timing.pause(), isFalse);
      expect(timing.resume(), isTrue);
      expect(timing.isRunning, isTrue);

      clock.advance(const Duration(milliseconds: 800));
      expect(timing.timingActiveMs, 2000);
    });

    test(
      'Mark rep records between-mark intervals from the same active clock',
      () {
        final clock = _FakeMonotonicClock();
        final timing = SetTiming(clock: clock.call);
        timing.start();

        clock.advance(const Duration(milliseconds: 500));
        expect(timing.markRep(), isTrue);
        expect(timing.markedReps, 1);
        expect(timing.repMarks.single.repIndex, 0);
        expect(timing.repMarks.single.activeMs, 500);

        clock.advance(const Duration(milliseconds: 300));
        expect(timing.markRep(), isTrue);
        expect(timing.repMarks[1].repIndex, 1);
        expect(timing.repMarks[1].activeMs, 300);

        // Background time between marks is excluded from the next interval.
        clock.advance(const Duration(milliseconds: 200));
        expect(timing.pause(), isTrue);
        clock.advance(const Duration(seconds: 45));
        expect(timing.resume(), isTrue);
        clock.advance(const Duration(milliseconds: 400));
        expect(timing.markRep(), isTrue);
        expect(timing.repMarks[2].repIndex, 2);
        expect(timing.repMarks[2].activeMs, 600);

        expect(timing.timingActiveMs, 1400);
        expect(timing.repMarks.map((mark) => mark.activeMs).toList(), [
          500,
          300,
          600,
        ]);
      },
    );

    test(
      'marks are unavailable before Start, while paused, and after stop',
      () {
        final clock = _FakeMonotonicClock();
        final timing = SetTiming(clock: clock.call);
        expect(timing.markRep(), isFalse);

        timing.start();
        clock.advance(const Duration(milliseconds: 100));
        timing.pause();
        expect(timing.markRep(), isFalse);
        expect(timing.repMarks, isEmpty);

        timing.resume();
        clock.advance(const Duration(milliseconds: 200));
        expect(timing.markRep(), isTrue);
        expect(timing.repMarks.single.activeMs, 300);

        expect(timing.stop(), isTrue);
        expect(timing.stop(), isFalse);
        expect(timing.markRep(), isFalse);
        expect(timing.repMarks, hasLength(1));
      },
    );

    test('stop freezes timing and marks at save time', () {
      final clock = _FakeMonotonicClock();
      final timing = SetTiming(clock: clock.call);
      timing.start();
      clock.advance(const Duration(milliseconds: 2500));
      expect(timing.markRep(), isTrue);

      expect(timing.stop(), isTrue);
      expect(timing.isStopped, isTrue);
      expect(timing.isRunning, isFalse);
      expect(timing.timingActiveMs, 2500);

      clock.advance(const Duration(seconds: 30));
      expect(timing.timingActiveMs, 2500);
      expect(timing.pause(), isFalse);
      expect(timing.resume(), isFalse);
    });

    test('set timing is recorded even when no rep marks are tapped', () {
      final clock = _FakeMonotonicClock();
      final timing = SetTiming(clock: clock.call);
      timing.start();
      clock.advance(const Duration(milliseconds: 725));
      expect(timing.repMarks, isEmpty);
      expect(timing.timingActiveMs, 725);
    });

    test('reset discards unsaved timing and returns to idle', () {
      final clock = _FakeMonotonicClock();
      final timing = SetTiming(clock: clock.call);
      timing.start();
      clock.advance(const Duration(milliseconds: 400));
      timing.markRep();
      timing.stop();

      expect(timing.reset(), isTrue);
      expect(timing.isIdle, isTrue);
      expect(timing.hasStarted, isFalse);
      expect(timing.timingActiveMs, isNull);
      expect(timing.repMarks, isEmpty);
      expect(timing.reset(), isFalse);

      clock.advance(const Duration(seconds: 5));
      expect(timing.start(), isTrue);
      expect(timing.timingActiveMs, 0);
    });
  });
}
