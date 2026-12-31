/// D-08 goals domain service: goal definitions, progress, rollover, and
/// lifecycle.
///
/// Confirmed D-08 rules implemented here:
/// - natural day/week/month periods aligned to the current local period on
///   creation, counting qualifying manual logs already present in that period;
/// - at most one active goal overall (legacy multi-active rows are reported,
///   not silently reconciled);
/// - `progress = clamp(current / target, 0, 1)` for a positive target with
///   unknown/insufficient data kept unknown;
/// - periodic goals roll directly to the natural period containing today with
///   no replay/history; once goals complete when the target is met or archive
///   when the period ends without meeting it;
/// - user-initiated archive is allowed at any time; completed/archived goals
///   are never silently reopened;
/// - ended periods are evaluated at `period_end` using the same metric/domain
///   functions (as-of evaluation), and imported rows never contribute because
///   the P2.10 metrics are manual-only.
///
/// The service owns all writes through [GoalRepository]; M-GOAL-01 reads the
/// domain snapshot through [readActiveGoalProgress] without mutating state.
library;

import '../../data/repositories/goal_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/repository_types.dart';
import 'goal_metric.dart';
import 'goal_periods.dart';
import 'goal_progress.dart';

/// A validated, user-editable goal definition.
final class GoalDefinition {
  /// Creates a goal definition.
  const GoalDefinition({
    required this.type,
    required this.title,
    required this.metricKey,
    required this.targetValue,
    required this.unit,
    required this.period,
    required this.recurrence,
  });

  /// Goal type (`habit`, `trend`, or `balance`).
  final GoalType type;

  /// User-visible title.
  final String title;

  /// P1.10 metric ID or D-06 avatar key.
  final String metricKey;

  /// Positive at-least target (v1.0).
  final double targetValue;

  /// Optional unit label.
  final String? unit;

  /// Natural period token.
  final GoalPeriodType period;

  /// Once or periodic behavior.
  final GoalRecurrence recurrence;
}

/// One domain lifecycle/period transition performed by reconciliation.
final class GoalLifecycleTransition {
  /// Creates a transition record.
  const GoalLifecycleTransition({
    required this.goalId,
    required this.fromStatus,
    required this.toStatus,
    required this.completedAt,
    required this.fromPeriod,
    required this.toPeriod,
    required this.evaluation,
  });

  /// Goal row ID.
  final int goalId;

  /// Status before the transition.
  final GoalStatus fromStatus;

  /// Status after the transition.
  final GoalStatus toStatus;

  /// Local completion date for a completion transition.
  final LocalDate? completedAt;

  /// Period bounds before the transition.
  final GoalPeriodBounds fromPeriod;

  /// Period bounds after the transition.
  final GoalPeriodBounds toPeriod;

  /// Domain evaluation that drove the transition (ended period for rollover/
  /// completion/archive, or the current period).
  final GoalProgressSnapshot evaluation;
}

/// Result of reconciling the active goal at a local date.
final class GoalReconcileOutcome {
  /// Creates a reconcile outcome.
  const GoalReconcileOutcome({
    required this.today,
    required this.activeGoalCount,
    required this.activeGoal,
    required this.transitions,
    required this.updatedGoalCount,
  });

  /// Local date used for reconciliation.
  final LocalDate today;

  /// Number of active rows found before reconciliation.
  final int activeGoalCount;

  /// Active goal snapshot after reconciliation, when one remains and is
  /// evaluable/unknown; `null` when no active goal remains or multiple active
  /// rows make progress ambiguous.
  final GoalProgressSnapshot? activeGoal;

  /// Lifecycle/period transitions performed in this call.
  final List<GoalLifecycleTransition> transitions;

  /// Number of repository writes performed.
  final int updatedGoalCount;

  /// Whether legacy data contains more than one active goal.
  bool get hasMultipleActiveGoals => activeGoalCount > 1;

  /// Whether a single active goal remains (possibly invalid).
  bool get hasActiveGoal => activeGoal != null;
}

/// Goals domain service over the injected repository and metric evaluator.
class GoalService {
  /// Creates the goals service.
  GoalService({
    required GoalRepository goalRepository,
    required LocalDayService localDayService,
    required GoalMetricEvaluator metricEvaluator,
  }) : _goalRepository = goalRepository,
       _localDay = localDayService,
       _metricEvaluator = metricEvaluator;

  final GoalRepository _goalRepository;
  final LocalDayService _localDay;
  final GoalMetricEvaluator _metricEvaluator;

  /// Current local date from the shared D-07 service.
  LocalDate today() => _localDay.localDateAt(_localDay.nowUtc());

  /// Creates a goal aligned to the natural period containing today.
  ///
  /// A once goal may complete immediately when the current period already
  /// meets its target (D-08 §4.2); this is a goal-state event only and awards
  /// no coins, streaks, or milestones. Rejects a second active goal.
  Future<GoalProgressSnapshot> createGoal(
    GoalDefinition definition, {
    LocalDate? today,
  }) async {
    final normalized = _normalizeDefinition(definition);
    final resolved = today ?? this.today();
    final bounds = GoalPeriods.boundsFor(normalized.period, resolved);
    final reading = await _evaluateDefinition(normalized, resolved);
    final met =
        reading.value != null && reading.value! >= normalized.targetValue;
    final completes = normalized.recurrence == GoalRecurrence.once && met;
    final status = completes ? GoalStatus.completed : GoalStatus.active;
    final completedAt = completes ? resolved : null;
    final id = await _goalRepository.createGoal(
      GoalDraft(
        type: normalized.type,
        title: normalized.title,
        metricKey: normalized.metricKey,
        targetValue: normalized.targetValue,
        currentValue: reading.value,
        unit: normalized.unit,
        period: normalized.period.token,
        periodStart: bounds.start,
        periodEnd: bounds.end,
        recurrence: normalized.recurrence,
        status: status,
        completedAt: completedAt,
      ),
    );
    final created = await _requireGoal(id);
    if (created.status != GoalStatus.active) {
      return GoalProgressSnapshot.stored(created);
    }
    return GoalProgressSnapshot.evaluated(
      goal: created,
      periodType: normalized.period,
      bounds: bounds,
      evaluationDate: resolved,
      reading: reading,
      isPartial: resolved.isBefore(bounds.end),
    );
  }

  /// Replaces the definition of the active goal and re-evaluates progress
  /// immediately (no target history).
  ///
  /// Changing the period token re-aligns the goal to the current natural
  /// period. Completed/archived goals cannot be edited/reopened here.
  Future<GoalProgressSnapshot> updateGoal(
    int goalId,
    GoalDefinition definition, {
    LocalDate? today,
  }) async {
    final normalized = _normalizeDefinition(definition);
    final resolved = today ?? this.today();
    final existing = await _requireGoal(goalId);
    if (existing.status != GoalStatus.active) {
      throw const RepositoryInvariantException(
        'goal_not_active',
        'Completed or archived goals cannot be reopened. Create a new goal.',
      );
    }
    final existingPeriod = GoalPeriodTypeToken.tryParse(existing.period);
    final existingBoundsValid =
        existingPeriod != null &&
        existing.periodStart != null &&
        existing.periodEnd != null &&
        GoalPeriods.isNaturalPeriod(
          existingPeriod,
          existing.periodStart!,
          existing.periodEnd!,
        );
    final samePeriod =
        existingPeriod == normalized.period &&
        existingBoundsValid &&
        !resolved.isBefore(existing.periodStart!) &&
        !resolved.isAfter(existing.periodEnd!);
    final bounds = samePeriod
        ? GoalPeriodBounds(
            type: existingPeriod,
            start: existing.periodStart!,
            end: existing.periodEnd!,
          )
        : GoalPeriods.boundsFor(normalized.period, resolved);
    final reading = await _evaluateDefinition(normalized, resolved);
    final met =
        reading.value != null && reading.value! >= normalized.targetValue;
    final completes = normalized.recurrence == GoalRecurrence.once && met;
    final status = completes ? GoalStatus.completed : GoalStatus.active;
    final completedAt = completes ? resolved : null;
    await _goalRepository.updateGoal(
      goalId,
      GoalDraft(
        type: normalized.type,
        title: normalized.title,
        metricKey: normalized.metricKey,
        targetValue: normalized.targetValue,
        currentValue: reading.value,
        unit: normalized.unit,
        period: normalized.period.token,
        periodStart: bounds.start,
        periodEnd: bounds.end,
        recurrence: normalized.recurrence,
        status: status,
        completedAt: completedAt,
      ),
    );
    final updated = await _requireGoal(goalId);
    if (updated.status != GoalStatus.active) {
      return GoalProgressSnapshot.stored(updated);
    }
    return GoalProgressSnapshot.evaluated(
      goal: updated,
      periodType: normalized.period,
      bounds: bounds,
      evaluationDate: resolved,
      reading: reading,
      isPartial: resolved.isBefore(bounds.end),
    );
  }

  /// Archives an active goal at the user's request (allowed at any time).
  ///
  /// The final current value is evaluated at today (or at the ended period's
  /// end when the period already elapsed) when the goal is valid.
  Future<void> archiveGoal(int goalId, {LocalDate? today}) async {
    final resolved = today ?? this.today();
    final existing = await _requireGoal(goalId);
    if (existing.status == GoalStatus.archived) return;
    if (existing.status != GoalStatus.active) {
      throw const RepositoryInvariantException(
        'goal_not_active',
        'Only an active goal can be archived.',
      );
    }
    var finalValue = existing.currentValue;
    final valid = _validGoal(existing);
    if (valid != null) {
      final evaluationDate = resolved.isAfter(valid.bounds.end)
          ? valid.bounds.end
          : resolved;
      if (!evaluationDate.isBefore(valid.bounds.start)) {
        final reading = await _evaluateGoal(existing, valid, evaluationDate);
        finalValue = reading.value;
      }
    }
    if (_valuesDiffer(existing.currentValue, finalValue)) {
      await _goalRepository.updateGoalProgress(goalId, finalValue);
    }
    await _goalRepository.setGoalStatus(goalId, GoalStatus.archived);
  }

  /// Deletes a goal row. Used for explicit user deletion from history.
  Future<void> deleteGoal(int goalId) => _goalRepository.deleteGoal(goalId);

  /// Reconciles the active goal at [today]: rollover, completion, archive,
  /// and current-value persistence.
  ///
  /// Multiple legacy active rows are reported without writes; the user can
  /// archive the extra rows explicitly. Invalid active goals stay untouched
  /// and are reported as `invalid_goal`.
  Future<GoalReconcileOutcome> reconcile({LocalDate? today}) async {
    final resolved = today ?? this.today();
    final goals = await _goalRepository.readGoals();
    final active = goals
        .where((goal) => goal.status == GoalStatus.active)
        .toList();
    if (active.length != 1) {
      return GoalReconcileOutcome(
        today: resolved,
        activeGoalCount: active.length,
        activeGoal: null,
        transitions: const [],
        updatedGoalCount: 0,
      );
    }
    final goal = active.single;
    final valid = _validGoal(goal);
    if (valid == null) {
      return GoalReconcileOutcome(
        today: resolved,
        activeGoalCount: 1,
        activeGoal: _invalidSnapshot(goal, resolved, 'invalid_goal', valid),
        transitions: const [],
        updatedGoalCount: 0,
      );
    }

    final transitions = <GoalLifecycleTransition>[];
    var updated = 0;
    final bounds = valid.bounds;

    if (bounds.hasEndedOn(resolved)) {
      final endedReading = await _evaluateGoal(goal, valid, bounds.end);
      final endedSnapshot = GoalProgressSnapshot.evaluated(
        goal: goal,
        periodType: valid.periodType,
        bounds: bounds,
        evaluationDate: bounds.end,
        reading: endedReading,
        isPartial: false,
      );
      if (goal.recurrence == GoalRecurrence.periodic) {
        final newBounds = GoalPeriods.boundsFor(valid.periodType, resolved);
        final newReading = await _evaluateGoal(goal, valid, resolved);
        final newGoal = _copyGoal(
          goal,
          periodStart: newBounds.start,
          periodEnd: newBounds.end,
          currentValue: newReading.value,
          status: GoalStatus.active,
          completedAt: null,
        );
        await _goalRepository.updateGoal(
          goal.id,
          GoalDraft(
            type: goal.type,
            title: goal.title,
            metricKey: goal.metricKey,
            targetValue: goal.targetValue,
            currentValue: newReading.value,
            unit: goal.unit,
            period: valid.periodType.token,
            periodStart: newBounds.start,
            periodEnd: newBounds.end,
            recurrence: goal.recurrence,
            status: GoalStatus.active,
            completedAt: null,
          ),
        );
        updated++;
        transitions.add(
          GoalLifecycleTransition(
            goalId: goal.id,
            fromStatus: GoalStatus.active,
            toStatus: GoalStatus.active,
            completedAt: null,
            fromPeriod: bounds,
            toPeriod: newBounds,
            evaluation: endedSnapshot,
          ),
        );
        return GoalReconcileOutcome(
          today: resolved,
          activeGoalCount: 1,
          activeGoal: GoalProgressSnapshot.evaluated(
            goal: newGoal,
            periodType: valid.periodType,
            bounds: newBounds,
            evaluationDate: resolved,
            reading: newReading,
            isPartial: resolved.isBefore(newBounds.end),
          ),
          transitions: List.unmodifiable(transitions),
          updatedGoalCount: updated,
        );
      }

      // Once goal ended: complete when the target was met by period_end,
      // otherwise archive. Unknown never confirms completion.
      final met = endedSnapshot.targetMet;
      final newStatus = met ? GoalStatus.completed : GoalStatus.archived;
      final completedAt = met ? bounds.end : null;
      final finalValue = endedReading.value;
      if (_valuesDiffer(goal.currentValue, finalValue)) {
        await _goalRepository.updateGoalProgress(goal.id, finalValue);
        updated++;
      }
      await _goalRepository.setGoalStatus(
        goal.id,
        newStatus,
        completedAt: completedAt,
      );
      updated++;
      final updatedGoal = _copyGoal(
        goal,
        periodStart: goal.periodStart,
        periodEnd: goal.periodEnd,
        currentValue: finalValue,
        status: newStatus,
        completedAt: completedAt,
      );
      transitions.add(
        GoalLifecycleTransition(
          goalId: goal.id,
          fromStatus: GoalStatus.active,
          toStatus: newStatus,
          completedAt: completedAt,
          fromPeriod: bounds,
          toPeriod: bounds,
          evaluation: GoalProgressSnapshot(
            goal: updatedGoal,
            periodType: valid.periodType,
            periodBounds: bounds,
            currentValue: endedSnapshot.currentValue,
            targetValue: endedSnapshot.targetValue,
            progressRatio: endedSnapshot.progressRatio,
            targetMet: endedSnapshot.targetMet,
            evaluatedOn: bounds.end,
            isPartial: false,
            reasonCode: endedSnapshot.reasonCode,
            reading: endedSnapshot.reading,
          ),
        ),
      );
      return GoalReconcileOutcome(
        today: resolved,
        activeGoalCount: 1,
        activeGoal: null,
        transitions: List.unmodifiable(transitions),
        updatedGoalCount: updated,
      );
    }

    if (resolved.isBefore(bounds.start)) {
      return GoalReconcileOutcome(
        today: resolved,
        activeGoalCount: 1,
        activeGoal: _invalidSnapshot(
          goal,
          resolved,
          'period_not_started',
          valid,
        ),
        transitions: const [],
        updatedGoalCount: 0,
      );
    }

    final reading = await _evaluateGoal(goal, valid, resolved);
    final snapshot = GoalProgressSnapshot.evaluated(
      goal: goal,
      periodType: valid.periodType,
      bounds: bounds,
      evaluationDate: resolved,
      reading: reading,
      isPartial: resolved.isBefore(bounds.end),
    );
    if (_valuesDiffer(goal.currentValue, reading.value)) {
      await _goalRepository.updateGoalProgress(goal.id, reading.value);
      updated++;
    }
    if (goal.recurrence == GoalRecurrence.once && snapshot.targetMet) {
      await _goalRepository.setGoalStatus(
        goal.id,
        GoalStatus.completed,
        completedAt: resolved,
      );
      updated++;
      final completedGoal = _copyGoal(
        goal,
        periodStart: goal.periodStart,
        periodEnd: goal.periodEnd,
        currentValue: reading.value,
        status: GoalStatus.completed,
        completedAt: resolved,
      );
      transitions.add(
        GoalLifecycleTransition(
          goalId: goal.id,
          fromStatus: GoalStatus.active,
          toStatus: GoalStatus.completed,
          completedAt: resolved,
          fromPeriod: bounds,
          toPeriod: bounds,
          evaluation: GoalProgressSnapshot(
            goal: completedGoal,
            periodType: valid.periodType,
            periodBounds: bounds,
            currentValue: snapshot.currentValue,
            targetValue: snapshot.targetValue,
            progressRatio: snapshot.progressRatio,
            targetMet: snapshot.targetMet,
            evaluatedOn: resolved,
            isPartial: false,
            reasonCode: snapshot.reasonCode,
            reading: snapshot.reading,
          ),
        ),
      );
      return GoalReconcileOutcome(
        today: resolved,
        activeGoalCount: 1,
        activeGoal: null,
        transitions: List.unmodifiable(transitions),
        updatedGoalCount: updated,
      );
    }
    return GoalReconcileOutcome(
      today: resolved,
      activeGoalCount: 1,
      activeGoal: snapshot,
      transitions: const [],
      updatedGoalCount: updated,
    );
  }

  /// Read-only active goal progress for M-GOAL-01 and the UI.
  ///
  /// Never writes, rolls, completes, or archives. An active goal whose period
  /// has elapsed reports `rollover_pending` until [reconcile] runs; multiple
  /// legacy active rows report `null` (M-GOAL-01 itself returns
  /// `invalid_goal` for multiple rows).
  Future<GoalProgressSnapshot?> readActiveGoalProgress({
    required LocalDate today,
  }) async {
    final active = await _goalRepository.readGoals(activeOnly: true);
    if (active.length != 1) return null;
    final goal = active.single;
    final valid = _validGoal(goal);
    if (valid == null) {
      return _invalidSnapshot(goal, today, 'invalid_goal', valid);
    }
    if (today.isAfter(valid.bounds.end)) {
      return _invalidSnapshot(goal, today, 'rollover_pending', valid);
    }
    if (today.isBefore(valid.bounds.start)) {
      return _invalidSnapshot(goal, today, 'period_not_started', valid);
    }
    final reading = await _evaluateGoal(goal, valid, today);
    return GoalProgressSnapshot.evaluated(
      goal: goal,
      periodType: valid.periodType,
      bounds: valid.bounds,
      evaluationDate: today,
      reading: reading,
      isPartial: today.isBefore(valid.bounds.end),
    );
  }

  GoalDefinition _normalizeDefinition(GoalDefinition definition) {
    final title = definition.title.trim();
    if (title.isEmpty) {
      throw const RepositoryInvariantException(
        'goal_title_required',
        'A goal needs a short title.',
      );
    }
    final target = definition.targetValue;
    if (!target.isFinite || target <= 0) {
      throw const RepositoryInvariantException(
        'goal_target_positive',
        'A goal target must be greater than zero.',
      );
    }
    final metricKey = definition.metricKey.trim();
    if (metricKey.isEmpty) {
      throw const RepositoryInvariantException(
        'goal_metric_required',
        'A goal needs a supported metric.',
      );
    }
    if (!GoalMetricCatalog.isValidFor(definition.type, metricKey)) {
      throw const RepositoryInvariantException(
        'goal_metric_invalid',
        'Choose a metric that matches the goal type.',
      );
    }
    final rawUnit = definition.unit?.trim();
    return GoalDefinition(
      type: definition.type,
      title: title,
      metricKey: metricKey,
      targetValue: target,
      unit: rawUnit == null || rawUnit.isEmpty ? null : rawUnit,
      period: definition.period,
      recurrence: definition.recurrence,
    );
  }

  Future<GoalMetricReading> _evaluateDefinition(
    GoalDefinition definition,
    LocalDate evaluationDate,
  ) {
    return _metricEvaluator.evaluate(
      GoalMetricRequest(
        type: definition.type,
        metricKey: definition.metricKey,
        period: definition.period,
        evaluationDate: evaluationDate,
      ),
    );
  }

  Future<GoalMetricReading> _evaluateGoal(
    Goal goal,
    _ValidGoal valid,
    LocalDate evaluationDate,
  ) {
    return _metricEvaluator.evaluate(
      GoalMetricRequest(
        type: goal.type,
        metricKey: valid.metricKey,
        period: valid.periodType,
        evaluationDate: evaluationDate,
      ),
    );
  }

  Future<Goal> _requireGoal(int goalId) async {
    final goals = await _goalRepository.readGoals();
    for (final goal in goals) {
      if (goal.id == goalId) return goal;
    }
    throw const RepositoryInvariantException(
      'goal_not_found',
      'The goal does not exist.',
    );
  }

  _ValidGoal? _validGoal(Goal goal) {
    final periodType = GoalPeriodTypeToken.tryParse(goal.period);
    if (periodType == null) return null;
    final start = goal.periodStart;
    final end = goal.periodEnd;
    if (start == null || end == null) return null;
    if (!GoalPeriods.isNaturalPeriod(periodType, start, end)) return null;
    final target = goal.targetValue;
    if (target == null || !target.isFinite || target <= 0) return null;
    final metricKey = goal.metricKey;
    if (!GoalMetricCatalog.isValidFor(goal.type, metricKey)) return null;
    return _ValidGoal(
      periodType: periodType,
      bounds: GoalPeriodBounds(type: periodType, start: start, end: end),
      metricKey: metricKey!,
    );
  }

  GoalProgressSnapshot _invalidSnapshot(
    Goal goal,
    LocalDate evaluationDate,
    String reasonCode,
    _ValidGoal? valid,
  ) {
    final periodType =
        valid?.periodType ?? GoalPeriodTypeToken.tryParse(goal.period);
    GoalPeriodBounds? bounds = valid?.bounds;
    if (bounds == null && periodType != null) {
      final start = goal.periodStart;
      final end = goal.periodEnd;
      if (start != null &&
          end != null &&
          GoalPeriods.isNaturalPeriod(periodType, start, end)) {
        bounds = GoalPeriodBounds(type: periodType, start: start, end: end);
      }
    }
    return GoalProgressSnapshot.invalid(
      goal: goal,
      evaluationDate: evaluationDate,
      periodType: periodType,
      bounds: bounds,
      reasonCode: reasonCode,
    );
  }

  Goal _copyGoal(
    Goal goal, {
    required LocalDate? periodStart,
    required LocalDate? periodEnd,
    required double? currentValue,
    required GoalStatus status,
    required LocalDate? completedAt,
  }) {
    return Goal(
      id: goal.id,
      type: goal.type,
      title: goal.title,
      metricKey: goal.metricKey,
      targetValue: goal.targetValue,
      currentValue: currentValue,
      unit: goal.unit,
      period: goal.period,
      periodStart: periodStart,
      periodEnd: periodEnd,
      recurrence: goal.recurrence,
      status: status,
      completedAt: completedAt,
      createdAtUtc: goal.createdAtUtc,
      updatedAtUtc: goal.updatedAtUtc,
    );
  }

  bool _valuesDiffer(double? a, double? b) {
    if (a == null && b == null) return false;
    if (a == null || b == null) return true;
    return a != b;
  }
}

final class _ValidGoal {
  const _ValidGoal({
    required this.periodType,
    required this.bounds,
    required this.metricKey,
  });

  final GoalPeriodType periodType;
  final GoalPeriodBounds bounds;
  final String metricKey;
}
