/// Shared deterministic local-date day index and quote selection.
///
/// The Home daily reflection card and the F-022 local daily-wisdom reminder
/// planner must agree for a given local calendar date. Both now consume this
/// helper. The formula is unchanged from the original implementations: the
/// local date's year/month/day are interpreted as UTC midnight and converted
/// to whole days since 1970-01-01, then reduced modulo the accepted local quote
/// count. No network, server, or time-zone conversion participates.
library;

/// Whole-day index for a local civil date.
///
/// Only [localDate]'s calendar year, month, and day are read; its time and
/// time-zone fields are ignored. The result is the number of whole days since
/// 1970-01-01 for the date read as UTC midnight.
int localCalendarDayIndex(DateTime localDate) {
  return DateTime.utc(
        localDate.year,
        localDate.month,
        localDate.day,
      ).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
}

/// Non-negative accepted-quote list index for [dayIndex].
///
/// [quoteCount] must be positive. Equality with the existing Home/reminder
/// formula includes the non-negative remainder for negative offsets.
int dailyQuoteIndexForDay({required int dayIndex, required int quoteCount}) {
  if (quoteCount <= 0) {
    throw ArgumentError.value(quoteCount, 'quoteCount', 'must be positive');
  }
  return ((dayIndex % quoteCount) + quoteCount) % quoteCount;
}
