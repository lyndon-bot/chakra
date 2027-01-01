/// Deterministic local-day quote selection shared by Home and the boot loader.
///
/// Both the Home daily reflection card and the F-032 real-boot quote loading
/// view pick from the same D-07 local civil date so a user sees the same
/// approved quote before and after the profile gate opens. Selection is pure
/// integer arithmetic over [LocalDayService]; it adds no clock read, timer,
/// randomness, or network path of its own.
library;

import '../../data/repositories/local_day.dart';

/// Day index for the current local civil date, measured in UTC days since the
/// Unix epoch.
///
/// Derived from the civil date reported by [localDayService] rather than a
/// naive projection of [LocalDayService.nowUtc] so the shared D-07 rule stays
/// the only date-conversion authority.
int quoteDayIndex(LocalDayService localDayService) {
  final today = localDayService.localDateAt(localDayService.nowUtc());
  return DateTime.utc(
        today.year,
        today.month,
        today.day,
      ).millisecondsSinceEpoch ~/
      Duration.millisecondsPerDay;
}

/// Selects a quote index for the current local day plus an optional [offset],
/// wrapping for any non-empty quote list.
///
/// [quoteCount] must be positive; callers handle the empty-library state
/// before selecting a quote.
int quoteIndexForLocalDay(
  LocalDayService localDayService,
  int quoteCount, {
  int offset = 0,
}) {
  if (quoteCount <= 0) {
    throw ArgumentError.value(quoteCount, 'quoteCount', 'must be positive');
  }
  final index = (quoteDayIndex(localDayService) + offset) % quoteCount;
  return (index + quoteCount) % quoteCount;
}
