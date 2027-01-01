/// Workout statistics and weekly progress over time.
///
/// Pure aggregation over persisted sessions and completed sets. Values come
/// from local records only; missing duration is left unknown rather than
/// invented, and volume includes only completed external/added-bodyweight sets
/// with numeric load and reps.
library;

import '../../data/repositories/local_day.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';

/// Metrics selectable for the weekly workout chart.
enum WorkoutProgressMetric { sessions, minutes, completedSets, volumeKg }

/// One Monday–Sunday week bucket for workout progress.
final class WorkoutProgressWeek {
  /// Creates a weekly bucket.
  const WorkoutProgressWeek({
    required this.start,
    required this.sessions,
    required this.minutes,
    required this.completedSets,
    required this.volumeKg,
  });

  /// Monday starting this week.
  final LocalDate start;

  /// Number of sessions in this week.
  final int sessions;

  /// Recorded session minutes in this week.
  final int minutes;

  /// Completed sets in this week.
  final int completedSets;

  /// Completed external/added-bodyweight volume in kilograms.
  final double volumeKg;

  /// Chart value for [metric].
  double valueFor(WorkoutProgressMetric metric) => switch (metric) {
    WorkoutProgressMetric.sessions => sessions.toDouble(),
    WorkoutProgressMetric.minutes => minutes.toDouble(),
    WorkoutProgressMetric.completedSets => completedSets.toDouble(),
    WorkoutProgressMetric.volumeKg => volumeKg,
  };
}

/// Aggregated workout statistics for a trailing number of calendar weeks.
final class WorkoutProgressSummary {
  /// Creates a summary.
  const WorkoutProgressSummary({
    required this.start,
    required this.end,
    required this.weeksCount,
    required this.sessions,
    required this.minutes,
    required this.completedSets,
    required this.exerciseCount,
    required this.volumeKg,
    required this.activeDays,
    required this.sessionsWithDuration,
    required this.sessionsByKind,
    required this.weeks,
  });

  /// First included local date.
  final LocalDate start;

  /// Last included local date.
  final LocalDate end;

  /// Number of weekly buckets.
  final int weeksCount;

  /// Session count in the window.
  final int sessions;

  /// Sum of recorded session minutes in the window.
  final int minutes;

  /// Completed set count in the window.
  final int completedSets;

  /// Distinct exercises with at least one completed set.
  final int exerciseCount;

  /// Completed external/added-bodyweight volume in kilograms.
  final double volumeKg;

  /// Distinct local dates with at least one session.
  final int activeDays;

  /// Sessions with a recorded duration.
  final int sessionsWithDuration;

  /// Session counts by workout kind.
  final Map<WorkoutKind, int> sessionsByKind;

  /// Weekly buckets in chronological order (first week at index 0).
  final List<WorkoutProgressWeek> weeks;

  /// Mean recorded duration among sessions that have a duration.
  double? get averageMinutes =>
      sessionsWithDuration == 0 ? null : minutes / sessionsWithDuration;

  /// The latest week bucket (the week containing today).
  WorkoutProgressWeek get latestWeek => weeks.last;

  /// Builds a summary from session details.
  ///
  /// Sessions outside `[start, end]` are ignored. `today` determines the
  /// current Monday–Sunday week and the trailing [weeksCount]. Metrics are
  /// calculated from completed sets only; in-progress sets remain visible in
  /// session logs but never inflate progress statistics.
  static WorkoutProgressSummary fromDetails({
    required Iterable<WorkoutSessionDetail> details,
    required LocalDate today,
    required int weeksCount,
  }) {
    final safeWeeks = weeksCount < 1 ? 1 : weeksCount;
    final todayDate = DateTime.utc(today.year, today.month, today.day);
    final currentWeekStart = todayDate.subtract(
      Duration(days: todayDate.weekday - DateTime.monday),
    );
    final firstWeekStart = currentWeekStart.subtract(
      Duration(days: (safeWeeks - 1) * 7),
    );
    final start = LocalDate(
      firstWeekStart.year,
      firstWeekStart.month,
      firstWeekStart.day,
    );
    final end = today;
    final buckets = <_MutableWeek>[
      for (var i = 0; i < safeWeeks; i++)
        _MutableWeek(firstWeekStart.add(Duration(days: i * 7))),
    ];
    final kindCounts = <WorkoutKind, int>{
      for (final kind in WorkoutKind.values) kind: 0,
    };
    final activeDates = <String>{};
    final completedExerciseIds = <String>{};
    var sessions = 0;
    var minutes = 0;
    var completedSets = 0;
    var volume = 0.0;
    var sessionsWithDuration = 0;

    for (final detail in details) {
      final session = detail.session;
      final date = _dateTime(session.localDate);
      if (date.isBefore(firstWeekStart) || date.isAfter(todayDate)) continue;
      final hasCompletedSet = detail.sets.any((set) => set.isCompleted);
      // Empty in-progress rows are not sessions for progress reporting.
      if (session.durationMin == null && !hasCompletedSet) continue;
      final weekIndex = (date.difference(firstWeekStart).inDays ~/ 7).clamp(
        0,
        safeWeeks - 1,
      );
      final bucket = buckets[weekIndex];
      sessions++;
      bucket.sessions++;
      kindCounts[session.kind] = (kindCounts[session.kind] ?? 0) + 1;
      activeDates.add(session.localDate.iso8601);
      if (session.durationMin != null) {
        minutes += session.durationMin!;
        bucket.minutes += session.durationMin!;
        sessionsWithDuration++;
      }
      for (final set in detail.sets) {
        if (!set.isCompleted) continue;
        completedSets++;
        bucket.completedSets++;
        completedExerciseIds.add(set.exerciseId);
        final kg = _externalLoadKg(set.load);
        final reps = set.reps;
        if (kg != null && reps != null && reps > 0) {
          volume += kg * reps;
          bucket.volumeKg += kg * reps;
        }
      }
    }

    return WorkoutProgressSummary(
      start: start,
      end: end,
      weeksCount: safeWeeks,
      sessions: sessions,
      minutes: minutes,
      completedSets: completedSets,
      exerciseCount: completedExerciseIds.length,
      volumeKg: volume,
      activeDays: activeDates.length,
      sessionsWithDuration: sessionsWithDuration,
      sessionsByKind: Map.unmodifiable(kindCounts),
      weeks: List.unmodifiable(buckets.map((bucket) => bucket.freeze())),
    );
  }

  static DateTime _dateTime(LocalDate date) =>
      DateTime.utc(date.year, date.month, date.day);

  static double? _externalLoadKg(WorkoutLoad load) {
    if (load.mode != LoadMode.external &&
        load.mode != LoadMode.addedBodyweight) {
      return null;
    }
    final value = load.value;
    if (value == null || value < 0) return null;
    return load.unit == WeightUnit.lb ? value * 0.45359237 : value;
  }
}

final class _MutableWeek {
  _MutableWeek(DateTime start)
    : start = LocalDate(start.year, start.month, start.day);

  final LocalDate start;
  int sessions = 0;
  int minutes = 0;
  int completedSets = 0;
  double volumeKg = 0;

  WorkoutProgressWeek freeze() => WorkoutProgressWeek(
    start: start,
    sessions: sessions,
    minutes: minutes,
    completedSets: completedSets,
    volumeKg: volumeKg,
  );
}
