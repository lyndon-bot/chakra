/// Pure schedule planning for F-022 opt-in local daily-wisdom reminders.
///
/// The schedule is deterministic and device-local: one reminder per day at
/// 08:00 device local time for the next 60 days. Quote selection uses the same
/// local-date day-index formula as the Home [DailyQuoteCard] so the reminder
/// and the card agree for a given local calendar date. No network or platform
/// APIs are used here.
library;

/// Fixed local delivery hour (08:00 device local time).
const int kDailyWisdomHour = 8;

/// Fixed local delivery minute.
const int kDailyWisdomMinute = 0;

/// Number of upcoming local days scheduled on each refresh.
const int kDailyWisdomHorizonDays = 60;

/// Base Android notification ID for daily-wisdom reminders.
const int kDailyWisdomNotificationIdBase = 50000;

/// Local-date day index used by [DailyQuoteCard].
///
/// The local calendar date's year/month/day are interpreted as UTC midnight
/// and converted to whole days since the Unix epoch.
int dailyWisdomDayIndex(DateTime localDate) {
  return DateTime.utc(
        localDate.year,
        localDate.month,
        localDate.day,
      ).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
}

/// Stable Android notification ID for a local calendar date.
///
/// The ID is the fixed base plus the date's day index, so a date always maps
/// to the same ID across refreshes and time zones.
int dailyWisdomNotificationId(DateTime localDate) {
  return kDailyWisdomNotificationIdBase + dailyWisdomDayIndex(localDate);
}

/// One planned reminder day.
final class DailyWisdomPlannedDay {
  /// Creates a planned reminder day.
  const DailyWisdomPlannedDay({
    required this.date,
    required this.dayIndex,
    required this.notificationId,
    required this.quoteIndex,
  });

  /// Local calendar date at UTC midnight (year/month/day are the local date).
  final DateTime date;

  /// Local-date day index.
  final int dayIndex;

  /// Stable notification ID for [date].
  final int notificationId;

  /// Accepted-quote list index for [date], or null when the library is empty.
  final int? quoteIndex;
}

/// Plans the next [horizonDays] reminders at 08:00 device local time.
///
/// If [nowLocal] is before 08:00 the first reminder is today; at or after
/// 08:00 it is tomorrow. [nowLocal] must carry the device-local calendar/time
/// fields (a TZDateTime in production). [quoteCount] is the number of accepted
/// local quotes; zero selects the generic local reflection fallback.
List<DailyWisdomPlannedDay> planDailyWisdomSchedule({
  required DateTime nowLocal,
  required int quoteCount,
  int horizonDays = kDailyWisdomHorizonDays,
}) {
  if (quoteCount < 0) {
    throw ArgumentError.value(quoteCount, 'quoteCount', 'must not be negative');
  }
  if (horizonDays <= 0) return const <DailyWisdomPlannedDay>[];

  final today = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day);
  final nowMinutes = nowLocal.hour * 60 + nowLocal.minute;
  final todayAtEightPassed =
      nowMinutes >= kDailyWisdomHour * 60 + kDailyWisdomMinute;
  final firstDayOffset = todayAtEightPassed ? 1 : 0;

  final days = <DailyWisdomPlannedDay>[];
  for (var index = 0; index < horizonDays; index++) {
    final date = today.add(Duration(days: firstDayOffset + index));
    final dayIndex = dailyWisdomDayIndex(date);
    final quoteIndex = quoteCount == 0
        ? null
        : ((dayIndex % quoteCount) + quoteCount) % quoteCount;
    days.add(
      DailyWisdomPlannedDay(
        date: date,
        dayIndex: dayIndex,
        notificationId: kDailyWisdomNotificationIdBase + dayIndex,
        quoteIndex: quoteIndex,
      ),
    );
  }
  return List<DailyWisdomPlannedDay>.unmodifiable(days);
}
