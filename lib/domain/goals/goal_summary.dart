/// Weekly and monthly goal summaries derived from stored goal state.
///
/// v1.0 stores no per-period goal history (D-08), so these summaries are
/// derived from the current goal rows and the goals domain's active snapshot:
/// the active goal when it is a weekly/monthly goal, goals completed in the
/// current natural week/month, and archived goals whose weekly/monthly period
/// overlaps the summary window. Nothing is replayed or invented.
library;

import '../../data/repositories/goal_repository.dart';
import '../../data/repositories/local_day.dart';
import 'goal_periods.dart';
import 'goal_progress.dart';

/// Summary for one current natural week or month.
final class GoalPeriodSummary {
  /// Creates a summary.
  const GoalPeriodSummary({
    required this.periodType,
    required this.bounds,
    required this.activeGoal,
    required this.completedGoals,
    required this.archivedGoals,
  });

  /// Summary grain (`week` or `month`).
  final GoalPeriodType periodType;

  /// Current natural period bounds.
  final GoalPeriodBounds bounds;

  /// Active goal snapshot when its period matches this summary.
  final GoalProgressSnapshot? activeGoal;

  /// Goals completed inside this period (by `completed_at`).
  final List<Goal> completedGoals;

  /// Archived goals with a matching weekly/monthly period overlapping this
  /// summary window.
  final List<Goal> archivedGoals;

  /// Whether the summary has no active matching goal or finished goals.
  bool get isEmpty =>
      activeGoal == null && completedGoals.isEmpty && archivedGoals.isEmpty;
}

/// Pure builder for weekly/monthly summaries.
abstract final class GoalSummaries {
  const GoalSummaries._();

  /// Current natural week summary.
  static GoalPeriodSummary weekly({
    required List<Goal> goals,
    required GoalProgressSnapshot? activeGoal,
    required LocalDate today,
  }) {
    return forPeriod(
      periodType: GoalPeriodType.week,
      goals: goals,
      activeGoal: activeGoal,
      today: today,
    );
  }

  /// Current natural month summary.
  static GoalPeriodSummary monthly({
    required List<Goal> goals,
    required GoalProgressSnapshot? activeGoal,
    required LocalDate today,
  }) {
    return forPeriod(
      periodType: GoalPeriodType.month,
      goals: goals,
      activeGoal: activeGoal,
      today: today,
    );
  }

  /// Builds a summary for [periodType] containing [today].
  static GoalPeriodSummary forPeriod({
    required GoalPeriodType periodType,
    required List<Goal> goals,
    required GoalProgressSnapshot? activeGoal,
    required LocalDate today,
  }) {
    final bounds = GoalPeriods.boundsFor(periodType, today);
    final active = activeGoal;
    final activeMatches =
        active != null &&
        active.goal.status == GoalStatus.active &&
        active.periodType == periodType &&
        active.periodBounds == bounds;
    final completed = <Goal>[];
    final archived = <Goal>[];
    for (final goal in goals) {
      if (goal.status == GoalStatus.completed) {
        final completedAt = goal.completedAt;
        if (completedAt != null && bounds.contains(completedAt)) {
          completed.add(goal);
        }
      } else if (goal.status == GoalStatus.archived) {
        final goalType = GoalPeriodTypeToken.tryParse(goal.period);
        if (goalType == periodType &&
            goal.periodStart != null &&
            goal.periodEnd != null &&
            _overlaps(
              goal.periodStart!,
              goal.periodEnd!,
              bounds.start,
              bounds.end,
            )) {
          archived.add(goal);
        }
      }
    }
    return GoalPeriodSummary(
      periodType: periodType,
      bounds: bounds,
      activeGoal: activeMatches ? active : null,
      completedGoals: List.unmodifiable(completed),
      archivedGoals: List.unmodifiable(archived),
    );
  }

  static bool _overlaps(
    LocalDate start,
    LocalDate end,
    LocalDate windowStart,
    LocalDate windowEnd,
  ) {
    return !end.isBefore(windowStart) && !start.isAfter(windowEnd);
  }
}
