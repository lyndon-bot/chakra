import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/domain/sleep_water/local_time.dart';

void main() {
  test('LocalClockTime parses and labels 24-hour HH:MM values', () {
    expect(LocalClockTime.tryParse('07:00'), LocalClockTime(7, 0));
    expect(LocalClockTime.tryParse('7:05'), LocalClockTime(7, 5));
    expect(LocalClockTime.tryParse('23:59'), LocalClockTime(23, 59));
    expect(LocalClockTime.tryParse('00:00'), LocalClockTime(0, 0));
    expect(LocalClockTime.tryParse('24:00'), isNull);
    expect(LocalClockTime.tryParse('07:60'), isNull);
    expect(LocalClockTime.tryParse('7:5'), isNull);
    expect(LocalClockTime.tryParse('noon'), isNull);
    expect(LocalClockTime.tryParse(''), isNull);
    expect(LocalClockTime(7, 5).label, '07:05');
    expect(LocalClockTime(23, 0).isAfter(LocalClockTime(7, 0)), isTrue);
    expect(LocalClockTime(7, 0).isAfter(LocalClockTime(23, 0)), isFalse);
    expect(() => LocalClockTime(24, 0), throwsArgumentError);
    expect(() => LocalClockTime(0, 60), throwsArgumentError);
  });

  test('UTC wall clock converts both directions without local projection', () {
    const wallClock = LocalWallClock('UTC');
    final utc = wallClock.utcAt(
      LocalDate(2026, 12, 30),
      LocalClockTime(23, 30),
    );
    expect(utc, DateTime.utc(2026, 12, 30, 23, 30));
    expect(utc.isUtc, isTrue);
    expect(wallClock.clockTimeAt(utc), LocalClockTime(23, 30));
    expect(wallClock.label, 'UTC');
  });

  test(
    'local wall clock follows the device timezone and round-trips its clock',
    () {
      const wallClock = LocalWallClock('local');
      final time = LocalClockTime(12, 15);
      final utc = wallClock.utcAt(LocalDate(2026, 12, 30), time);
      expect(wallClock.clockTimeAt(utc), time);
      expect(wallClock.label, 'device time zone');
    },
  );

  test('localDateAddDays performs civil date arithmetic across boundaries', () {
    expect(
      localDateAddDays(LocalDate(2026, 12, 30), 0),
      LocalDate(2026, 12, 30),
    );
    expect(
      localDateAddDays(LocalDate(2026, 12, 30), -1),
      LocalDate(2026, 12, 29),
    );
    expect(
      localDateAddDays(LocalDate(2026, 12, 30), -6),
      LocalDate(2026, 12, 24),
    );
    expect(localDateAddDays(LocalDate(2026, 12, 31), 1), LocalDate(2027, 1, 1));
    expect(
      localDateAddDays(LocalDate(2027, 1, 1), -1),
      LocalDate(2026, 12, 31),
    );
    expect(localDateAddDays(LocalDate(2026, 3, 1), -1), LocalDate(2026, 2, 28));
    expect(localDateAddDays(LocalDate(2028, 3, 1), -1), LocalDate(2028, 2, 29));
  });
}
