/// Goal definitions and progress persistence contract.
///
/// Goal period rollover, completion, active-state transitions, metric binding,
/// and progress evaluation are owned by the D-08 goals domain. The repository
/// stores and returns goal records and never rolls a period, invents a
/// lifecycle transition, or awards rewards by itself.
library;

import 'local_day.dart';

/// Supported goal types from the accepted schema.
enum GoalType { habit, trend, balance }

/// Whether a goal applies once or repeats across natural periods.
enum GoalRecurrence { once, periodic }

/// Goal lifecycle state owned by the D-08 goals domain.
enum GoalStatus { active, completed, archived }

/// A goal record as stored by the goals domain.
final class Goal {
  /// Creates a goal read model.
  const Goal({
    required this.id,
    required this.type,
    required this.title,
    required this.metricKey,
    required this.targetValue,
    required this.currentValue,
    required this.unit,
    required this.period,
    required this.periodStart,
    required this.periodEnd,
    required this.recurrence,
    required this.status,
    required this.completedAt,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable local row ID.
  final int id;

  /// Habit, trend, or balance goal.
  final GoalType type;

  /// User-visible title; not a medical claim.
  final String title;

  /// Optional P1.10 metric ID or D-06 domain key binding this goal to a
  /// measurable target.
  ///
  /// Migrated/incomplete v1 rows may be null; the goals domain treats an
  /// active goal without a valid metric key as `insufficient_data`
  /// (`invalid_goal`), never as zero progress.
  final String? metricKey;

  /// Optional target value.
  final double? targetValue;

  /// Optional current value maintained by the goals domain.
  final double? currentValue;

  /// Optional unit label.
  final String? unit;

  /// Optional domain-owned period token (`day`/`week`/`month` in v1.0).
  final String? period;

  /// Optional local period start date.
  final LocalDate? periodStart;

  /// Optional local period end date.
  final LocalDate? periodEnd;

  /// Whether this goal applies once or repeats across periods.
  final GoalRecurrence recurrence;

  /// Lifecycle state chosen by the D-08 goals domain.
  final GoalStatus status;

  /// Local completion date when [status] is [GoalStatus.completed]; null
  /// otherwise.
  final LocalDate? completedAt;

  /// Compatibility mirror of `status == GoalStatus.active`.
  bool get active => status == GoalStatus.active;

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
    required this.metricKey,
    required this.targetValue,
    required this.currentValue,
    required this.unit,
    required this.period,
    required this.periodStart,
    required this.periodEnd,
    required this.recurrence,
    required this.status,
    required this.completedAt,
  });

  /// Habit, trend, or balance goal.
  final GoalType type;

  /// User-visible title.
  final String title;

  /// Optional P1.10 metric ID or D-06 domain key. Required for an active goal
  /// by the goals domain, not invented by the repository.
  final String? metricKey;

  /// Optional target value.
  final double? targetValue;

  /// Optional current value supplied by the goals domain.
  final double? currentValue;

  /// Optional unit label.
  final String? unit;

  /// Optional domain-owned period token (`day`/`week`/`month` in v1.0).
  final String? period;

  /// Optional local period start date.
  final LocalDate? periodStart;

  /// Optional local period end date.
  final LocalDate? periodEnd;

  /// Whether the goal applies once or repeats across periods.
  final GoalRecurrence recurrence;

  /// Lifecycle state supplied by the D-08 goals domain. The repository
  /// persists this state and mirrors it to the compatibility `active` flag; it
  /// does not roll periods or invent completion/archive transitions.
  final GoalStatus status;

  /// Local completion date supplied by the goals domain when [status] is
  /// [GoalStatus.completed]; null otherwise.
  final LocalDate? completedAt;

  /// Compatibility mirror of `status == GoalStatus.active`.
  bool get active => status == GoalStatus.active;
}

/// Goals repository (aggregate root: `goals`).
///
/// Stores goal definitions/progress for the goals domain and exposes active
/// goals for M-GOAL-01 and the goal UI. Validation covers goal type, enum
/// values, period ordering when both dates exist, local dates, the
/// active/status mirror, and the v1.0 one-active-goal rule (at most one goal
/// with [GoalStatus.active]; a second active write is rejected). The repository
/// does not auto-roll periods, mark completion, or define scoring; those remain
/// D-08 domain rules. Goal changes invalidate analytics caches.
abstract interface class GoalRepository {
  /// Watches goals, optionally restricted to active ones. Under the v1.0
  /// one-active-goal rule an active-only read returns at most one goal, except
  /// legacy v1 data with multiple active rows that the domain must reconcile.
  Stream<List<Goal>> watchGoals({bool? activeOnly});

  /// Reads goals once, optionally restricted to active ones. Under the v1.0
  /// one-active-goal rule an active-only read returns at most one goal, except
  /// legacy v1 data with multiple active rows that the domain must reconcile.
  Future<List<Goal>> readGoals({bool? activeOnly});

  /// Creates a goal and returns its ID. Rejects a second active goal.
  Future<int> createGoal(GoalDraft draft);

  /// Replaces a goal definition. Rejects a second active goal.
  Future<void> updateGoal(int goalId, GoalDraft draft);

  /// Updates the domain-owned current progress value.
  Future<void> updateGoalProgress(int goalId, double? currentValue);

  /// Persists a domain-computed lifecycle state and its completion date.
  ///
  /// The D-08 goals domain decides the transition; the repository only stores
  /// it, mirrors `active`, and rejects a second active goal.
  Future<void> setGoalStatus(
    int goalId,
    GoalStatus status, {
    LocalDate? completedAt,
  });

  /// Deletes a goal.
  Future<void> deleteGoal(int goalId);
}
