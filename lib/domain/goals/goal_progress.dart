/// Domain-computed goal progress read model.
///
/// `progress = clamp(current / target, 0, 1)` for a positive target (D-08
/// §4.3). Widgets consume this read model and never recompute the ratio,
/// target-hit decision, or period alignment. Unknown values stay `null` with
/// a stable reason; they are never zero-filled.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/goal_repository.dart';
import '../../data/repositories/local_day.dart';
import 'goal_metric.dart';
import 'goal_periods.dart';

/// One goal's domain progress snapshot.
final class GoalProgressSnapshot {
  /// Creates a snapshot.
  const GoalProgressSnapshot({
    required this.goal,
    required this.periodType,
    required this.periodBounds,
    required this.currentValue,
    required this.targetValue,
    required this.progressRatio,
    required this.targetMet,
    required this.evaluatedOn,
    required this.isPartial,
    required this.reasonCode,
    this.reading,
  });

  /// Creates an explicit invalid/unknown active-goal snapshot.
  factory GoalProgressSnapshot.invalid({
    required Goal goal,
    required LocalDate evaluationDate,
    GoalPeriodType? periodType,
    GoalPeriodBounds? bounds,
    required String reasonCode,
  }) {
    return GoalProgressSnapshot(
      goal: goal,
      periodType: periodType,
      periodBounds: bounds,
      currentValue: null,
      targetValue: goal.targetValue,
      progressRatio: null,
      targetMet: false,
      evaluatedOn: evaluationDate,
      isPartial: false,
      reasonCode: reasonCode,
    );
  }

  /// Creates a snapshot from a domain metric evaluation.
  factory GoalProgressSnapshot.evaluated({
    required Goal goal,
    required GoalPeriodType periodType,
    required GoalPeriodBounds bounds,
    required LocalDate evaluationDate,
    required GoalMetricReading reading,
    required bool isPartial,
  }) {
    final current = reading.value;
    final target = goal.targetValue;
    final ratio = progressRatioFor(currentValue: current, targetValue: target);
    final met =
        current != null &&
        target != null &&
        target > 0 &&
        current.isFinite &&
        current >= target;
    return GoalProgressSnapshot(
      goal: goal,
      periodType: periodType,
      periodBounds: bounds,
      currentValue: current,
      targetValue: target,
      progressRatio: ratio,
      targetMet: met,
      evaluatedOn: evaluationDate,
      isPartial: isPartial,
      reasonCode: ratio == null
          ? (reading.reason ?? 'insufficient_data')
          : null,
      reading: reading,
    );
  }

  /// Builds a read-only history snapshot from stored values without
  /// re-evaluating source rows. Completed/archived goals are never reopened or
  /// silently rewritten.
  factory GoalProgressSnapshot.stored(Goal goal) {
    final periodType = GoalPeriodTypeToken.tryParse(goal.period);
    GoalPeriodBounds? bounds;
    if (periodType != null &&
        goal.periodStart != null &&
        goal.periodEnd != null &&
        GoalPeriods.isNaturalPeriod(
          periodType,
          goal.periodStart!,
          goal.periodEnd!,
        )) {
      bounds = GoalPeriodBounds(
        type: periodType,
        start: goal.periodStart!,
        end: goal.periodEnd!,
      );
    }
    final target = goal.targetValue;
    final current = goal.currentValue;
    final ratio = progressRatioFor(currentValue: current, targetValue: target);
    final met =
        current != null &&
        target != null &&
        target > 0 &&
        current.isFinite &&
        current >= target;
    final String? reason;
    if (ratio == null) {
      reason = current == null ? 'progress_not_recorded' : 'invalid_goal';
    } else {
      reason = null;
    }
    return GoalProgressSnapshot(
      goal: goal,
      periodType: periodType,
      periodBounds: bounds,
      currentValue: current,
      targetValue: target,
      progressRatio: ratio,
      targetMet: met,
      evaluatedOn: goal.completedAt ?? goal.periodEnd,
      isPartial: false,
      reasonCode: reason,
    );
  }

  /// Underlying persisted goal record.
  final Goal goal;

  /// Parsed period token when valid.
  final GoalPeriodType? periodType;

  /// Natural period bounds when valid.
  final GoalPeriodBounds? periodBounds;

  /// Domain-computed current value, or `null` when unknown (never zero-filled).
  final double? currentValue;

  /// Target value from the goal definition, when present.
  final double? targetValue;

  /// Clamped 0–1 progress ratio, or `null` when current/target is invalid or
  /// unknown.
  final double? progressRatio;

  /// Whether the known current value meets or exceeds the positive target.
  final bool targetMet;

  /// Local date of evaluation (today for a current period, period end for an
  /// ended-period check, or the completion/period end for stored history).
  final LocalDate? evaluatedOn;

  /// Whether the current natural period is still in progress.
  final bool isPartial;

  /// Stable reason when [progressRatio] is `null`; `null` when known.
  final String? reasonCode;

  /// Underlying metric reading, when computed from a live evaluation.
  final GoalMetricReading? reading;

  /// Whether progress is known.
  bool get isKnown => progressRatio != null;

  /// Whether the goal is currently active.
  bool get isActive => goal.status == GoalStatus.active;

  /// Unit label supplied by the goal definition or metric reading.
  String? get unit => goal.unit ?? reading?.unit;

  /// Clamped progress ratio for a positive target, or `null` when unknown.
  static double? progressRatioFor({
    required double? currentValue,
    required double? targetValue,
  }) {
    if (currentValue == null || targetValue == null) return null;
    if (!currentValue.isFinite || !targetValue.isFinite || targetValue <= 0) {
      return null;
    }
    final ratio = currentValue / targetValue;
    if (!ratio.isFinite) return null;
    if (ratio <= 0) return 0;
    if (ratio >= 1) return 1;
    return ratio;
  }
}

/// Maps a [GoalProgressSnapshot] to the P2.10 M-GOAL-01 domain output DTO.
///
/// This is the documented adapter boundary: the analytics engine reads the
/// goals domain output and never rolls periods, computes current, or alters
/// goal state. The adapter is read-only and returns `null` when no active
/// goal is readable.
AnalyticsGoalProgress? analyticsGoalProgressFromSnapshot(
  GoalProgressSnapshot? snapshot,
) {
  if (snapshot == null) return null;
  final goal = snapshot.goal;
  if (goal.status != GoalStatus.active) return null;
  return AnalyticsGoalProgress(
    goalId: goal.id,
    progress: snapshot.progressRatio,
    currentValue: snapshot.currentValue,
    targetValue: snapshot.targetValue,
    period: snapshot.periodType?.token ?? goal.period,
    periodStart: snapshot.periodBounds?.start ?? goal.periodStart,
    periodEnd: snapshot.periodBounds?.end ?? goal.periodEnd,
    metricKey: goal.metricKey,
    unit: goal.unit,
    status: goal.status,
    reasonCode: snapshot.reasonCode,
  );
}
