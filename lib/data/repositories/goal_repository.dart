/// Goal definitions and progress persistence contract.
///
/// Goal period rollover, completion, active-state transitions, and progress
/// evaluation are owned by the D-08 goals domain. The repository stores and
/// returns goal records and never rolls a period or awards rewards by itself.
library;

import 'local_day.dart';

/// Supported goal types from the accepted schema.
enum GoalType { habit, trend, balance }

/// A goal record as stored by the goals domain.
final class Goal {
  /// Creates a goal read model.
  const Goal({
    required this.id,
    required this.type,
    required this.title,
    required this.targetValue,
    required this.currentValue,
    required this.unit,
    required this.period,
    required this.periodStart,
    required this.periodEnd,
    required this.active,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable local row ID.
  final int id;

  /// Habit, trend, or balance goal.
  final GoalType type;

  /// User-visible title; not a medical claim.
  final String title;

  /// Optional target value.
  final double? targetValue;

  /// Optional current value maintained by the goals domain.
  final double? currentValue;

  /// Optional unit label.
  final String? unit;

  /// Optional domain-owned period token.
  final String? period;

  /// Optional local period start date.
  final LocalDate? periodStart;

  /// Optional local period end date.
  final LocalDate? periodEnd;

  /// Whether the goal is active for its period.
  final bool active;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC last-update timestamp.
  final DateTime updatedAtUtc;
}

/// Input for creating or replacing a goal record.
final class GoalDraft {
  /// Creates a goal draft.
  const GoalDraft({
    required this.type,
    required this.title,
    required this.targetValue,
    required this.currentValue,
    required this.unit,
    required this.period,
    required this.periodStart,
    required this.periodEnd,
    required this.active,
  });

  /// Habit, trend, or balance goal.
  final GoalType type;

  /// User-visible title.
  final String title;

  /// Optional target value.
  final double? targetValue;

  /// Optional current value supplied by the goals domain.
  final double? currentValue;

  /// Optional unit label.
  final String? unit;

  /// Optional domain-owned period token.
  final String? period;

  /// Optional local period start date.
  final LocalDate? periodStart;

  /// Optional local period end date.
  final LocalDate? periodEnd;

  /// Whether the goal is active.
  final bool active;
}

/// Goals repository (aggregate root: `goals`).
///
/// Stores goal definitions/progress for the goals domain and exposes active
/// goals for M-GOAL-01 and the goal UI. Validation covers goal type, period
/// ordering when both dates exist, and local dates. The repository does not
/// auto-roll periods, mark completion, or define scoring; those remain D-08
/// domain rules. Goal changes invalidate analytics caches.
abstract interface class GoalRepository {
  /// Watches goals, optionally restricted to active ones.
  Stream<List<Goal>> watchGoals({bool? activeOnly});

  /// Reads goals once, optionally restricted to active ones.
  Future<List<Goal>> readGoals({bool? activeOnly});

  /// Creates a goal and returns its ID.
  Future<int> createGoal(GoalDraft draft);

  /// Replaces a goal definition.
  Future<void> updateGoal(int goalId, GoalDraft draft);

  /// Updates the domain-owned current progress value.
  Future<void> updateGoalProgress(int goalId, double? currentValue);

  /// Sets the active flag without implementing rollover/completion rules.
  Future<void> setGoalActive(int goalId, bool active);

  /// Deletes a goal.
  Future<void> deleteGoal(int goalId);
}
