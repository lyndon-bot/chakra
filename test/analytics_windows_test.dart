import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/repositories.dart';

void main() {
  group('local analytics windows', () {
    test('day window and previous-day baseline are complete', () {
      final today = LocalDate(2026, 12, 30);
      final pair = AnalyticsWindows.day(today);
      expect(pair.current.grain, AnalyticsGrain.day);
      expect(pair.current.start, LocalDate(2026, 12, 30));
      expect(pair.current.end, LocalDate(2026, 12, 30));
      expect(pair.current.partial, isFalse);
      expect(pair.current.dayCount, 1);
      expect(pair.baseline.start, LocalDate(2026, 12, 29));
      expect(pair.baseline.end, LocalDate(2026, 12, 29));
      expect(pair.baseline.partial, isFalse);
    });

    test(
      'rolling-7 is seven inclusive local dates with prior seven baseline',
      () {
        final today = LocalDate(2026, 12, 30);
        final pair = AnalyticsWindows.rolling7(today);
        expect(pair.current.grain, AnalyticsGrain.rolling7);
        expect(pair.current.start, LocalDate(2026, 12, 24));
        expect(pair.current.end, LocalDate(2026, 12, 30));
        expect(pair.current.dayCount, 7);
        expect(pair.current.partial, isFalse);
        expect(pair.baseline.start, LocalDate(2026, 12, 17));
        expect(pair.baseline.end, LocalDate(2026, 12, 23));
        expect(pair.baseline.dayCount, 7);
        expect(pair.baseline.partial, isFalse);
      },
    );

    test('current partial week compares to same-length prior-week prefix', () {
      final today = LocalDate(2026, 12, 30); // Wednesday
      final pair = AnalyticsWindows.week(today);
      expect(pair.current.grain, AnalyticsGrain.week);
      expect(pair.current.start, LocalDate(2026, 12, 28)); // Monday
      expect(pair.current.end, today);
      expect(pair.current.partial, isTrue);
      expect(pair.current.dayCount, 3);
      expect(pair.baseline.start, LocalDate(2026, 12, 21));
      expect(pair.baseline.end, LocalDate(2026, 12, 23));
      expect(pair.baseline.partial, isTrue);
      expect(pair.baseline.dayCount, pair.current.dayCount);
    });

    test('complete week compares to prior full Monday-Sunday week', () {
      final sunday = LocalDate(2027, 1, 3);
      final pair = AnalyticsWindows.week(sunday);
      expect(pair.current.start, LocalDate(2026, 12, 28));
      expect(pair.current.end, LocalDate(2027, 1, 3));
      expect(pair.current.partial, isFalse);
      expect(pair.baseline.start, LocalDate(2026, 12, 21));
      expect(pair.baseline.end, LocalDate(2026, 12, 27));
      expect(pair.baseline.partial, isFalse);
    });

    test('week across a year boundary starts Monday in the prior year', () {
      final friday = LocalDate(2027, 1, 1);
      final pair = AnalyticsWindows.week(friday);
      expect(pair.current.start, LocalDate(2026, 12, 28));
      expect(pair.current.end, LocalDate(2027, 1, 1));
      expect(pair.current.partial, isTrue);
      expect(pair.current.dayCount, 5);
      expect(pair.baseline.start, LocalDate(2026, 12, 21));
      expect(pair.baseline.end, LocalDate(2026, 12, 25));
      expect(pair.baseline.partial, isTrue);
      expect(pair.baseline.dayCount, 5);
    });

    test(
      'current partial month compares to same elapsed prior-month prefix',
      () {
        final today = LocalDate(2027, 1, 15);
        final pair = AnalyticsWindows.month(today);
        expect(pair.current.grain, AnalyticsGrain.month);
        expect(pair.current.start, LocalDate(2027, 1, 1));
        expect(pair.current.end, today);
        expect(pair.current.partial, isTrue);
        expect(pair.current.dayCount, 15);
        expect(pair.baseline.start, LocalDate(2026, 12, 1));
        expect(pair.baseline.end, LocalDate(2026, 12, 15));
        expect(pair.baseline.partial, isTrue);
        expect(pair.baseline.dayCount, 15);
      },
    );

    test('complete month compares to prior full month', () {
      final today = LocalDate(2026, 12, 31);
      final pair = AnalyticsWindows.month(today);
      expect(pair.current.start, LocalDate(2026, 12, 1));
      expect(pair.current.end, today);
      expect(pair.current.partial, isFalse);
      expect(pair.baseline.start, LocalDate(2026, 11, 1));
      expect(pair.baseline.end, LocalDate(2026, 11, 30));
      expect(pair.baseline.partial, isFalse);
    });

    test('partial month prefix is capped at the prior month end', () {
      final today = LocalDate(2026, 3, 30);
      final pair = AnalyticsWindows.month(today);
      expect(pair.current.partial, isTrue);
      expect(pair.current.dayCount, 30);
      expect(pair.baseline.start, LocalDate(2026, 2, 1));
      expect(pair.baseline.end, LocalDate(2026, 2, 28));
      expect(pair.baseline.partial, isTrue);
      expect(pair.baseline.dayCount, 28);
    });

    test('leap-year February is handled as a civil month', () {
      final today = LocalDate(2028, 2, 29);
      final pair = AnalyticsWindows.month(today);
      expect(pair.current.partial, isFalse);
      expect(pair.current.dayCount, 29);
      expect(pair.baseline.start, LocalDate(2028, 1, 1));
      expect(pair.baseline.end, LocalDate(2028, 1, 31));
    });

    test('goalPeriod is not a window grain', () {
      expect(
        () => AnalyticsWindows.forGrain(
          AnalyticsGrain.goalPeriod,
          LocalDate(2026, 12, 30),
        ),
        throwsArgumentError,
      );
    });
  });
}
