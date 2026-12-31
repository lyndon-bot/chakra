/// Local cardio points summary derived from structured cardio sessions.
///
/// These points are a motivational local visualization, not a medical measure
/// or Zen Coin currency. Effort weights are intentionally simple and explicit:
/// Light 1 point/minute, Steady 1.5, Hard 2, and unknown effort 1. Imported
/// owner sessions are included per D-53 when they carry a duration.
library;

import '../../data/repositories/local_day.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../economy/zen_coin_rules.dart' show zenStartOfWeek;

/// One local day's cardio totals.
final class CardioDayPoints {
  /// Creates a daily cardio point bucket.
  const CardioDayPoints({
    required this.date,
    required this.points,
    required this.minutes,
    required this.sessionCount,
  });

  /// Local date of this bucket.
  final LocalDate date;

  /// Weighted cardio points for the day.
  final double points;

  /// Total cardio minutes for the day.
  final int minutes;

  /// Number of cardio sessions for the day.
  final int sessionCount;
}

/// One Monday–Sunday local week's cardio totals.
final class CardioWeekPoints {
  /// Creates a weekly cardio point bucket.
  const CardioWeekPoints({
    required this.weekStart,
    required this.weekEnd,
    required this.points,
    required this.minutes,
    required this.sessionCount,
  });

  /// Monday starting this bucket.
  final LocalDate weekStart;

  /// Sunday ending this bucket.
  final LocalDate weekEnd;

  /// Weighted cardio points for the week.
  final double points;

  /// Total cardio minutes for the week.
  final int minutes;

  /// Number of cardio sessions for the week.
  final int sessionCount;
}

/// Cardio point summary for the Progress screen.
final class CardioPointsSummary {
  /// Creates a cardio summary.
  const CardioPointsSummary({
    required this.days,
    required this.weeks,
    required this.last7Points,
    required this.prior7Points,
    required this.last7Minutes,
    required this.prior7Minutes,
    required this.last7Sessions,
    required this.prior7Sessions,
  });

  /// Last 7 local days ending today, oldest first.
  final List<CardioDayPoints> days;

  /// Last 8 Monday–Sunday weeks ending with the current week, oldest first.
  final List<CardioWeekPoints> weeks;

  /// Weighted points in the last 7 days (today and the six prior days).
  final double last7Points;

  /// Weighted points in the 7 days immediately before [last7Points].
  final double prior7Points;

  /// Cardio minutes in the last 7 days.
  final int last7Minutes;

  /// Cardio minutes in the prior 7 days.
  final int prior7Minutes;

  /// Cardio sessions in the last 7 days.
  final int last7Sessions;

  /// Cardio sessions in the prior 7 days.
  final int prior7Sessions;

  /// Whether there was any cardio in the compared windows.
  bool get hasAnyData =>
      last7Points > 0 || prior7Points > 0 || last7Sessions > 0;

  /// Relative change from the prior 7 days, or `null` when no prior points exist.
  double? get improvementRatio {
    if (prior7Points <= 0) return null;
    return (last7Points - prior7Points) / prior7Points;
  }

  /// Absolute point change from the prior 7 days.
  double get pointDelta => last7Points - prior7Points;
}

/// Effort multiplier used for local cardio points.
double cardioPointMultiplier(EffortTier? effort) {
  return switch (effort) {
    EffortTier.light => 1.0,
    EffortTier.steady => 1.5,
    EffortTier.hard => 2.0,
    null => 1.0,
  };
}

/// Points for one workout session: 0 unless it is cardio with positive duration.
double cardioPointsForSession(WorkoutSession session) {
  if (session.kind != WorkoutKind.cardio) return 0;
  final duration = session.durationMin;
  if (duration == null || duration <= 0) return 0;
  return duration * cardioPointMultiplier(session.effortTier);
}

/// Builds deterministic daily/weekly cardio point buckets for [today].
///
/// Only sessions inside the compared windows contribute. Missing durations are
/// ignored for points/minutes (never invented), and future dates are ignored.
CardioPointsSummary buildCardioPointsSummary({
  required Iterable<WorkoutSession> sessions,
  required LocalDate today,
}) {
  final daily = <LocalDate, _MutableCardioBucket>{};
  final weekly = <LocalDate, _MutableCardioBucket>{};
  final weekStarts = <LocalDate>[];
  final currentWeekStart = zenStartOfWeek(today);
  for (var i = 7; i >= 0; i--) {
    final start = _addDays(currentWeekStart, -7 * i);
    weekStarts.add(start);
    weekly[start] = _MutableCardioBucket();
  }
  final dayStarts = <LocalDate>[];
  for (var i = 6; i >= 0; i--) {
    final date = _addDays(today, -i);
    dayStarts.add(date);
    daily[date] = _MutableCardioBucket();
  }

  for (final session in sessions) {
    if (session.kind != WorkoutKind.cardio) continue;
    final duration = session.durationMin;
    if (duration == null || duration <= 0) continue;
    final date = session.localDate;
    if (date.isAfter(today)) continue;
    final points = cardioPointsForSession(session);
    final dayBucket = daily[date];
    if (dayBucket != null) {
      dayBucket.add(points, duration);
    }
    final weekStart = zenStartOfWeek(date);
    final weekBucket = weekly[weekStart];
    if (weekBucket != null) {
      weekBucket.add(points, duration);
    }
  }

  _MutableCardioBucket sumWindow(LocalDate from, LocalDate to) {
    if (from.isAfter(to)) return _MutableCardioBucket();
    final bucket = _MutableCardioBucket();
    for (final session in sessions) {
      if (session.kind != WorkoutKind.cardio) continue;
      final duration = session.durationMin;
      if (duration == null || duration <= 0) continue;
      final date = session.localDate;
      if (date.isBefore(from) || date.isAfter(to)) continue;
      bucket.add(cardioPointsForSession(session), duration);
    }
    return bucket;
  }

  final last7 = sumWindow(_addDays(today, -6), today);
  final prior7 = sumWindow(_addDays(today, -13), _addDays(today, -7));
  return CardioPointsSummary(
    days: [
      for (final date in dayStarts)
        CardioDayPoints(
          date: date,
          points: daily[date]!.points,
          minutes: daily[date]!.minutes,
          sessionCount: daily[date]!.count,
        ),
    ],
    weeks: [
      for (final start in weekStarts)
        CardioWeekPoints(
          weekStart: start,
          weekEnd: _addDays(start, 6),
          points: weekly[start]!.points,
          minutes: weekly[start]!.minutes,
          sessionCount: weekly[start]!.count,
        ),
    ],
    last7Points: last7.points,
    prior7Points: prior7.points,
    last7Minutes: last7.minutes,
    prior7Minutes: prior7.minutes,
    last7Sessions: last7.count,
    prior7Sessions: prior7.count,
  );
}

LocalDate _addDays(LocalDate date, int days) {
  final shifted = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(Duration(days: days));
  return LocalDate(shifted.year, shifted.month, shifted.day);
}

final class _MutableCardioBucket {
  double points = 0;
  int minutes = 0;
  int count = 0;

  void add(double addedPoints, int addedMinutes) {
    points += addedPoints;
    minutes += addedMinutes;
    count++;
  }
}
