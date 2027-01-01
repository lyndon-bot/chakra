/// Deterministic local-date window and baseline resolution.
///
/// The engine buckets by captured local dates (`LocalDate`) and never
/// re-projects UTC. Date arithmetic here is civil (calendar) arithmetic on
/// local dates; the injected `LocalDayService` remains the only source of
/// "today". All windows are inclusive at both ends.
library;

import '../data/repositories/repositories.dart';
import 'analytics_types.dart';

/// Number of inclusive civil dates between [start] and [end].
int inclusiveLocalDayCount(LocalDate start, LocalDate end) {
  if (start.isAfter(end)) {
    throw ArgumentError.value('$start..$end', 'range', 'start after end');
  }
  final startUtc = DateTime.utc(start.year, start.month, start.day);
  final endUtc = DateTime.utc(end.year, end.month, end.day);
  return endUtc.difference(startUtc).inDays + 1;
}

/// Adds [days] civil days to [date] without local-timezone projection.
LocalDate addLocalDays(LocalDate date, int days) {
  final shifted = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(Duration(days: days));
  return LocalDate(shifted.year, shifted.month, shifted.day);
}

/// Monday of the local week containing [date].
LocalDate firstDayOfLocalWeek(LocalDate date) {
  final weekday = DateTime.utc(date.year, date.month, date.day).weekday;
  return addLocalDays(date, -(weekday - 1));
}

/// First calendar day of the local month containing [date].
LocalDate firstDayOfLocalMonth(LocalDate date) =>
    LocalDate(date.year, date.month, 1);

/// Last calendar day of the local month containing [date].
LocalDate lastDayOfLocalMonth(LocalDate date) {
  final last = DateTime.utc(date.year, date.month + 1, 0);
  return LocalDate(last.year, last.month, last.day);
}

/// First day of the local month [monthDelta] months away from [date].
///
/// Civil month arithmetic only; it never re-projects UTC dates.
LocalDate firstDayOfLocalMonthOffset(LocalDate date, int monthDelta) {
  final shifted = DateTime.utc(date.year, date.month + monthDelta, 1);
  return LocalDate(shifted.year, shifted.month, 1);
}

/// Last day of the local month [monthDelta] months away from [date].
LocalDate lastDayOfLocalMonthOffset(LocalDate date, int monthDelta) {
  final last = DateTime.utc(date.year, date.month + monthDelta + 1, 0);
  return LocalDate(last.year, last.month, last.day);
}

/// Current window plus its previous equal-length baseline.
final class AnalyticsWindowPair {
  /// Creates a window pair.
  const AnalyticsWindowPair({required this.current, required this.baseline});

  /// Current inclusive window.
  final AnalyticsWindow current;

  /// Baseline inclusive window.
  final AnalyticsWindow baseline;
}

/// Pure window resolver for the supported grains.
///
/// Rules (ANALYTICS.md §2.1/§2.2):
/// - `day`: the local date, baseline the previous local date.
/// - `rolling-7`: seven local dates ending on [today], baseline the immediately
///   preceding seven local dates.
/// - `week`: Monday-Sunday containing [today]. A current partial week ends on
///   [today] and its baseline is the same elapsed prefix of the prior week;
///   both are marked partial. A complete week compares to the prior full week.
/// - `month`: the calendar month containing [today]. A current partial month
///   ends on [today] and its baseline is the same elapsed prefix of the prior
///   month, capped at that month's end (both marked partial). A complete month
///   compares to the prior full month.
final class AnalyticsWindows {
  const AnalyticsWindows._();

  /// Resolves the window pair for [grain] at [today].
  static AnalyticsWindowPair forGrain(AnalyticsGrain grain, LocalDate today) {
    return switch (grain) {
      AnalyticsGrain.day => day(today),
      AnalyticsGrain.rolling7 => rolling7(today),
      AnalyticsGrain.week => week(today),
      AnalyticsGrain.month => month(today),
      AnalyticsGrain.goalPeriod => throw ArgumentError.value(
        grain,
        'grain',
        'goalPeriod is resolved from the active goal record',
      ),
    };
  }

  /// Day window and previous-day baseline.
  static AnalyticsWindowPair day(LocalDate today) {
    final baselineDay = addLocalDays(today, -1);
    return AnalyticsWindowPair(
      current: AnalyticsWindow(
        grain: AnalyticsGrain.day,
        start: today,
        end: today,
        partial: false,
      ),
      baseline: AnalyticsWindow(
        grain: AnalyticsGrain.day,
        start: baselineDay,
        end: baselineDay,
        partial: false,
      ),
    );
  }

  /// Rolling-7 window and the immediately preceding seven local dates.
  static AnalyticsWindowPair rolling7(LocalDate today) {
    final start = addLocalDays(today, -6);
    final baselineEnd = addLocalDays(start, -1);
    final baselineStart = addLocalDays(baselineEnd, -6);
    return AnalyticsWindowPair(
      current: AnalyticsWindow(
        grain: AnalyticsGrain.rolling7,
        start: start,
        end: today,
        partial: false,
      ),
      baseline: AnalyticsWindow(
        grain: AnalyticsGrain.rolling7,
        start: baselineStart,
        end: baselineEnd,
        partial: false,
      ),
    );
  }

  /// Monday-Sunday calendar week with like-for-like partial baseline prefix.
  static AnalyticsWindowPair week(LocalDate today) {
    final monday = firstDayOfLocalWeek(today);
    final sunday = addLocalDays(monday, 6);
    final partial = today.isBefore(sunday);
    final current = AnalyticsWindow(
      grain: AnalyticsGrain.week,
      start: monday,
      end: today,
      partial: partial,
    );
    if (!partial) {
      final baselineStart = addLocalDays(monday, -7);
      return AnalyticsWindowPair(
        current: current,
        baseline: AnalyticsWindow(
          grain: AnalyticsGrain.week,
          start: baselineStart,
          end: addLocalDays(baselineStart, 6),
          partial: false,
        ),
      );
    }
    final elapsed = inclusiveLocalDayCount(monday, today);
    final baselineStart = addLocalDays(monday, -7);
    return AnalyticsWindowPair(
      current: current,
      baseline: AnalyticsWindow(
        grain: AnalyticsGrain.week,
        start: baselineStart,
        end: addLocalDays(baselineStart, elapsed - 1),
        partial: true,
      ),
    );
  }

  /// Calendar month with like-for-like partial baseline prefix.
  static AnalyticsWindowPair month(LocalDate today) {
    final first = firstDayOfLocalMonth(today);
    final last = lastDayOfLocalMonth(today);
    final partial = today.isBefore(last);
    final current = AnalyticsWindow(
      grain: AnalyticsGrain.month,
      start: first,
      end: today,
      partial: partial,
    );
    final previousFirst = firstDayOfLocalMonthOffset(today, -1);
    final previousLast = lastDayOfLocalMonthOffset(today, -1);
    if (!partial) {
      return AnalyticsWindowPair(
        current: current,
        baseline: AnalyticsWindow(
          grain: AnalyticsGrain.month,
          start: previousFirst,
          end: previousLast,
          partial: false,
        ),
      );
    }
    final elapsed = inclusiveLocalDayCount(first, today);
    final candidate = addLocalDays(previousFirst, elapsed - 1);
    final baselineEnd = candidate.isAfter(previousLast)
        ? previousLast
        : candidate;
    return AnalyticsWindowPair(
      current: current,
      baseline: AnalyticsWindow(
        grain: AnalyticsGrain.month,
        start: previousFirst,
        end: baselineEnd,
        partial: true,
      ),
    );
  }
}
