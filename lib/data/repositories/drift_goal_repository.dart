/// Drift-backed production implementation of [GoalRepository] over schema v2
/// `goals`.
///
/// The repository persists goal definitions and lifecycle state only. It
/// enforces the data-boundary invariants from the accepted P1.5 contract:
/// goal enum/date/period validation, the `active` mirror of `status`, the
/// completion-date shape, and the v1.0 **one active goal overall** rule on
/// writes. It never rolls a period, evaluates progress, completes/archives a
/// goal on its own, reconciles legacy multiple-active rows, or awards rewards;
/// those remain D-08 goals-domain decisions.
library;

import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'enum_tokens.dart';
import 'goal_repository.dart';
import 'local_day.dart';
import 'repository_types.dart';

/// Production [GoalRepository] over the schema v2 `goals` table.
final class DriftGoalRepository implements GoalRepository {
  /// Creates the repository over [database] and the injected D-07 clock.
  DriftGoalRepository(this._database, this._localDay);

  final db.AppDatabase _database;
  final LocalDayService _localDay;

  @override
  Stream<List<Goal>> watchGoals({bool? activeOnly}) {
    final query = _database.select(_database.goals);
    if (activeOnly != null) {
      query.where((table) => table.active.equals(activeOnly));
    }
    query.orderBy([(table) => OrderingTerm.asc(table.id)]);
    return query.watch().map((rows) => [for (final row in rows) _map(row)]);
  }

  @override
  Future<List<Goal>> readGoals({bool? activeOnly}) async {
    final query = _database.select(_database.goals);
    if (activeOnly != null) {
      query.where((table) => table.active.equals(activeOnly));
    }
    query.orderBy([(table) => OrderingTerm.asc(table.id)]);
    final rows = await query.get();
    return [for (final row in rows) _map(row)];
  }

  @override
  Future<int> createGoal(GoalDraft draft) async {
    _validateDraft(draft);
    return _database.transaction(() async {
      if (draft.status == GoalStatus.active) {
        await _rejectSecondActive();
      }
      final now = _localDay.nowUtc().toUtc();
      return _database
          .into(_database.goals)
          .insert(
            db.GoalsCompanion.insert(
              goalType: enumValueToken(draft.type),
              title: Value(draft.title),
              metricKey: Value(draft.metricKey),
              targetValue: Value(draft.targetValue),
              currentValue: Value(draft.currentValue),
              unit: Value(draft.unit),
              period: Value(draft.period),
              periodStart: Value(draft.periodStart?.iso8601),
              periodEnd: Value(draft.periodEnd?.iso8601),
              recurrence: Value(enumValueToken(draft.recurrence)),
              status: Value(enumValueToken(draft.status)),
              completedAt: Value(draft.completedAt?.iso8601),
              active: Value(draft.active),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
    });
  }

  @override
  Future<void> updateGoal(int goalId, GoalDraft draft) async {
    _validateDraft(draft);
    await _database.transaction(() async {
      await _requireRow(goalId);
      if (draft.status == GoalStatus.active) {
        await _rejectSecondActive(excludingGoalId: goalId);
      }
      final now = _localDay.nowUtc().toUtc();
      await (_database.update(
        _database.goals,
      )..where((table) => table.id.equals(goalId))).write(
        db.GoalsCompanion(
          goalType: Value(enumValueToken(draft.type)),
          title: Value(draft.title),
          metricKey: Value(draft.metricKey),
          targetValue: Value(draft.targetValue),
          currentValue: Value(draft.currentValue),
          unit: Value(draft.unit),
          period: Value(draft.period),
          periodStart: Value(draft.periodStart?.iso8601),
          periodEnd: Value(draft.periodEnd?.iso8601),
          recurrence: Value(enumValueToken(draft.recurrence)),
          status: Value(enumValueToken(draft.status)),
          completedAt: Value(draft.completedAt?.iso8601),
          active: Value(draft.active),
          // createdAt is deliberately preserved.
          updatedAt: Value(now),
        ),
      );
    });
  }

  @override
  Future<void> updateGoalProgress(int goalId, double? currentValue) async {
    _validateFinite(currentValue, 'current_value_invalid');
    final now = _localDay.nowUtc().toUtc();
    final updated =
        await (_database.update(
          _database.goals,
        )..where((table) => table.id.equals(goalId))).write(
          db.GoalsCompanion(
            currentValue: Value(currentValue),
            updatedAt: Value(now),
          ),
        );
    if (updated == 0) {
      throw const RepositoryInvariantException(
        'goal_not_found',
        'The goal to update does not exist.',
      );
    }
  }

  @override
  Future<void> setGoalStatus(
    int goalId,
    GoalStatus status, {
    LocalDate? completedAt,
  }) async {
    _validateStatusShape(status, completedAt);
    await _database.transaction(() async {
      await _requireRow(goalId);
      if (status == GoalStatus.active) {
        await _rejectSecondActive(excludingGoalId: goalId);
      }
      final now = _localDay.nowUtc().toUtc();
      await (_database.update(
        _database.goals,
      )..where((table) => table.id.equals(goalId))).write(
        db.GoalsCompanion(
          status: Value(enumValueToken(status)),
          completedAt: Value(completedAt?.iso8601),
          active: Value(status == GoalStatus.active),
          updatedAt: Value(now),
        ),
      );
    });
  }

  @override
  Future<void> deleteGoal(int goalId) async {
    await (_database.delete(
      _database.goals,
    )..where((table) => table.id.equals(goalId))).go();
  }

  Future<void> _requireRow(int goalId) async {
    final row = await (_database.select(
      _database.goals,
    )..where((table) => table.id.equals(goalId))).getSingleOrNull();
    if (row == null) {
      throw const RepositoryInvariantException(
        'goal_not_found',
        'The goal to update does not exist.',
      );
    }
  }

  Future<void> _rejectSecondActive({int? excludingGoalId}) async {
    final rows = await (_database.select(
      _database.goals,
    )..where((table) => table.active.equals(true))).get();
    final conflicts = rows.where((row) => row.id != excludingGoalId).toList();
    if (conflicts.isNotEmpty) {
      throw const RepositoryInvariantException(
        'active_goal_exists',
        'Only one goal can be active at a time.',
      );
    }
  }

  void _validateDraft(GoalDraft draft) {
    _validateFinite(draft.targetValue, 'target_value_invalid');
    _validateFinite(draft.currentValue, 'current_value_invalid');
    final start = draft.periodStart;
    final end = draft.periodEnd;
    if (start != null && end != null && start.isAfter(end)) {
      throw RepositoryInvariantException(
        'goal_period_order_invalid',
        'Goal period start $start must not be after period end $end.',
      );
    }
    _validateStatusShape(draft.status, draft.completedAt);
  }

  void _validateStatusShape(GoalStatus status, LocalDate? completedAt) {
    if (status == GoalStatus.completed && completedAt == null) {
      throw const RepositoryInvariantException(
        'completed_at_required',
        'A completed goal needs a local completion date.',
      );
    }
    if (status != GoalStatus.completed && completedAt != null) {
      throw const RepositoryInvariantException(
        'completed_at_not_allowed',
        'Only a completed goal carries a completion date.',
      );
    }
  }

  void _validateFinite(double? value, String code) {
    if (value == null) return;
    if (!value.isFinite) {
      throw RepositoryInvariantException(
        code,
        'Goal values must be finite numbers or null.',
      );
    }
  }

  Goal _map(db.Goal row) {
    final type = parseEnumValueToken(GoalType.values, row.goalType);
    if (type == null) {
      throw RepositoryInvariantException(
        'invalid_stored_value',
        'Invalid stored goal_type "${row.goalType}".',
      );
    }
    final recurrence = parseEnumValueToken(
      GoalRecurrence.values,
      row.recurrence,
    );
    if (recurrence == null) {
      throw RepositoryInvariantException(
        'invalid_stored_value',
        'Invalid stored recurrence "${row.recurrence}".',
      );
    }
    final status = parseEnumValueToken(GoalStatus.values, row.status);
    if (status == null) {
      throw RepositoryInvariantException(
        'invalid_stored_value',
        'Invalid stored goal status "${row.status}".',
      );
    }
    return Goal(
      id: row.id,
      type: type,
      title: row.title,
      metricKey: row.metricKey,
      targetValue: row.targetValue,
      currentValue: row.currentValue,
      unit: row.unit,
      period: row.period,
      periodStart: _parseDate(row.periodStart),
      periodEnd: _parseDate(row.periodEnd),
      recurrence: recurrence,
      status: status,
      completedAt: _parseDate(row.completedAt),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  LocalDate? _parseDate(String? value) {
    if (value == null) return null;
    final parsed = LocalDate.tryParse(value);
    if (parsed == null) {
      throw RepositoryInvariantException(
        'invalid_stored_value',
        'Invalid stored local date "$value".',
      );
    }
    return parsed;
  }
}
