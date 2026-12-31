/// Natural local-date goal periods for D-08 goals.
///
/// Periods are aligned to the shared D-07/P1.10 rules: a **day** is one civil
/// local date, a **week** is Monday through Sunday, and a **month** is the
/// first through last calendar day. All arithmetic is civil-date arithmetic
/// (via the approved analytics window helpers); no UTC re-projection or device
/// wall-clock time is used here. The injected `LocalDayService` remains the
/// only source of "today".
library;

import '../../analytics/analytics_windows.dart';
import '../../data/repositories/local_day.dart';

/// Supported v1.0 goal period tokens.
enum GoalPeriodType { day, week, month }

/// Stable schema/domain tokens for [GoalPeriodType].
extension GoalPeriodTypeToken on GoalPeriodType {
  /// Token stored in `goals.period`: `day`, `week`, or `month`.
  String get token => switch (this) {
    GoalPeriodType.day => 'day',
    GoalPeriodType.week => 'week',
    GoalPeriodType.month => 'month',
  };

  /// Parses a stored period token, or returns `null` when unsupported.
  static GoalPeriodType? tryParse(String? value) => switch (value) {
    'day' => GoalPeriodType.day,
    'week' => GoalPeriodType.week,
    'month' => GoalPeriodType.month,
    _ => null,
  };
}

/// Inclusive local-date bounds for one natural goal period.
final class GoalPeriodBounds {
  /// Creates period bounds; [start] must not be after [end].
  GoalPeriodBounds({
    required this.type,
    required this.start,
    required this.end,
  }) {
    if (start.isAfter(end)) {
      throw ArgumentError.value(
        '$start..$end',
        'bounds',
        'start must not be after end',
      );
    }
  }

  /// Period token.
  final GoalPeriodType type;

  /// Inclusive first local date.
  final LocalDate start;

  /// Inclusive last local date.
  final LocalDate end;

  /// Whether [date] falls inside this natural period.
  bool contains(LocalDate date) => !date.isBefore(start) && !date.isAfter(end);

  /// Whether [date] is before the natural end of this period (a partial
  /// current period).
  bool isPartialOn(LocalDate date) => date.isBefore(end);

  /// Whether [date] is after the end of this period (rollover due).
  bool hasEndedOn(LocalDate date) => date.isAfter(end);

  @override
  bool operator ==(Object other) =>
      other is GoalPeriodBounds &&
      other.type == type &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(type, start, end);

  @override
  String toString() => '${type.token}:$start..$end';
}

/// Pure resolver for natural goal periods.
final class GoalPeriods {
  const GoalPeriods._();

  /// Natural period of [type] containing [date].
  static GoalPeriodBounds boundsFor(GoalPeriodType type, LocalDate date) {
    switch (type) {
      case GoalPeriodType.day:
        return GoalPeriodBounds(type: type, start: date, end: date);
      case GoalPeriodType.week:
        final monday = firstDayOfLocalWeek(date);
        return GoalPeriodBounds(
          type: type,
          start: monday,
          end: addLocalDays(monday, 6),
        );
      case GoalPeriodType.month:
        return GoalPeriodBounds(
          type: type,
          start: firstDayOfLocalMonth(date),
          end: lastDayOfLocalMonth(date),
        );
    }
  }

  /// Resolves bounds for a stored period [token], or `null` when unsupported.
  static GoalPeriodBounds? boundsForToken(String? token, LocalDate date) {
    final type = GoalPeriodTypeToken.tryParse(token);
    if (type == null) return null;
    return boundsFor(type, date);
  }

  /// Whether [start]..[end] is exactly the natural period of [type] that
  /// contains [start].
  static bool isNaturalPeriod(
    GoalPeriodType type,
    LocalDate start,
    LocalDate end,
  ) {
    final expected = boundsFor(type, start);
    return expected.start == start && expected.end == end;
  }
}
