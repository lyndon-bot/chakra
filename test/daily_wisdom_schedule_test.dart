import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/domain/milestones/quote_release_gates.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_content.dart';
import 'package:zen_monkey/features/notifications/daily_wisdom_schedule_planner.dart';

import 'support/daily_wisdom_test_support.dart';

void main() {
  test('day index matches the Home DailyQuoteCard UTC-midnight formula', () {
    for (final date in [
      DateTime(1970, 1, 1),
      DateTime(2024, 2, 29),
      DateTime(2026, 12, 31),
      DateTime(2027, 2, 28),
    ]) {
      final expected =
          DateTime.utc(
            date.year,
            date.month,
            date.day,
          ).millisecondsSinceEpoch ~/
          Duration.millisecondsPerDay;
      expect(dailyWisdomDayIndex(date), expected, reason: date.toString());
      expect(
        dailyWisdomNotificationId(date),
        kDailyWisdomNotificationIdBase + expected,
      );
    }
    expect(dailyWisdomDayIndex(DateTime(1970, 1, 1)), 0);
  });

  test('planner keeps today when before 08:00 and schedules 60 days', () {
    final days = planDailyWisdomSchedule(
      nowLocal: DateTime(2026, 12, 31, 7, 59, 59),
      quoteCount: 3,
    );
    expect(days, hasLength(60));
    expect(days.first.date, DateTime.utc(2026, 12, 31));
    expect(days.last.date, DateTime.utc(2027, 2, 28));
    expect(days.map((day) => day.date).toSet(), hasLength(60));
    expect(days.first.quoteIndex, isNotNull);
  });

  test('planner skips today at or after 08:00', () {
    for (final nowLocal in [
      DateTime(2026, 12, 31, 8),
      DateTime(2026, 12, 31, 8, 0, 1),
      DateTime(2026, 12, 31, 23, 59, 59),
    ]) {
      final days = planDailyWisdomSchedule(nowLocal: nowLocal, quoteCount: 3);
      expect(days, hasLength(60));
      expect(days.first.date, DateTime.utc(2027, 1, 1));
      expect(days.last.date, DateTime.utc(2027, 3, 1));
    }
  });

  test('planner uses day-index modulo for quote selection or fallback', () {
    final days = planDailyWisdomSchedule(
      nowLocal: DateTime(2026, 12, 31, 7),
      quoteCount: 62,
    );
    for (final day in days) {
      expect(day.quoteIndex, day.dayIndex % 62);
      expect(day.notificationId, kDailyWisdomNotificationIdBase + day.dayIndex);
    }

    final fallbackDays = planDailyWisdomSchedule(
      nowLocal: DateTime(2026, 12, 31, 7),
      quoteCount: 0,
    );
    expect(fallbackDays, hasLength(60));
    expect(fallbackDays.every((day) => day.quoteIndex == null), isTrue);
  });

  test('planner notification IDs are stable per date across refreshes', () {
    final morning = planDailyWisdomSchedule(
      nowLocal: DateTime(2026, 12, 31, 7),
      quoteCount: 3,
    );
    final sameMorning = planDailyWisdomSchedule(
      nowLocal: DateTime(2026, 12, 31, 7, 30),
      quoteCount: 3,
    );
    expect(
      morning.map((day) => day.notificationId).toList(),
      sameMorning.map((day) => day.notificationId).toList(),
    );

    final afternoon = planDailyWisdomSchedule(
      nowLocal: DateTime(2026, 12, 31, 9),
      quoteCount: 3,
    );
    expect(
      afternoon.take(59).map((day) => day.notificationId).toList(),
      morning.skip(1).map((day) => day.notificationId).toList(),
    );
    expect(
      morning.map((day) => day.notificationId).toSet(),
      hasLength(morning.length),
    );
  });

  test('planner rejects negative quote counts and honors zero horizon', () {
    expect(
      () => planDailyWisdomSchedule(
        nowLocal: DateTime(2026, 12, 31, 7),
        quoteCount: -1,
      ),
      throwsArgumentError,
    );
    expect(
      planDailyWisdomSchedule(
        nowLocal: DateTime(2026, 12, 31, 7),
        quoteCount: 3,
        horizonDays: 0,
      ),
      isEmpty,
    );
  });

  test(
    'quote content includes attribution, source, license, and P1.8 gate',
    () {
      final quote = dailyWisdomTestQuote(
        'Q-001',
        text: 'A synthetic reflection.',
        attribution: 'Synthetic Author',
        source: 'Synthetic Work · Synthetic edition',
        license: 'Synthetic license text.',
      );
      final content = buildDailyWisdomNotificationContent(quote: quote);
      expect(content.title, kDailyWisdomNotificationTitle);
      expect(content.body, contains('“A synthetic reflection.”'));
      expect(content.body, contains('— Synthetic Author'));
      expect(content.body, contains('Synthetic Work · Synthetic edition'));
      expect(content.body, contains('License: Synthetic license text.'));
      expect(content.body, contains(quoteGateNotice(showingSpanish: false)));
      expect(content.body, contains(kQuoteRequiredAttributionLine));
      expect(
        content.body,
        contains('no final legal or Spanish approval is claimed'),
      );
      expect(
        content.body,
        isNot(contains('P1.8 gates are recorded as closed')),
      );
    },
  );

  test('empty or missing quote uses generic local reflection fallback', () {
    expect(
      buildDailyWisdomNotificationContent(quote: null),
      same(kDailyWisdomFallbackContent),
    );
    final emptyText = dailyWisdomTestQuote('Q-002', text: '   ');
    final fallback = buildDailyWisdomNotificationContent(quote: emptyText);
    expect(fallback, same(kDailyWisdomFallbackContent));
    expect(fallback.title, kDailyWisdomNotificationTitle);
    expect(fallback.body, contains('quiet moment'));
    expect(fallback.body, isNot(contains('P1.8')));
    expect(fallback.body, isNot(contains('License:')));
    expect(fallback.body, isNot(contains('—')));
  });

  test('content omits optional attribution and flags fallback text', () {
    final quote = dailyWisdomTestQuote(
      'Q-003',
      attribution: null,
      source: ' ',
      license: ' ',
      usedFallback: true,
    );
    final content = buildDailyWisdomNotificationContent(quote: quote);
    expect(content.body, isNot(contains('—')));
    expect(content.body, isNot(contains('License:')));
    expect(content.body, contains(quoteFallbackNotice(requestedLocale: 'en')));
    expect(content.body, contains(kQuoteRequiredAttributionLine));
  });
}
