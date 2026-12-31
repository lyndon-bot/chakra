import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' hide Goal;
import 'package:zen_monkey/data/repositories/drift_goal_repository.dart';
import 'package:zen_monkey/data/repositories/goal_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';

import 'support/test_database.dart';

GoalDraft _draft({
  GoalType type = GoalType.habit,
  String title = 'Hydration days',
  String? metricKey = 'M-HYD-01',
  double? targetValue = 5,
  double? currentValue,
  String? unit = 'days',
  String? period = 'week',
  LocalDate? periodStart,
  LocalDate? periodEnd,
  GoalRecurrence recurrence = GoalRecurrence.once,
  GoalStatus status = GoalStatus.active,
  LocalDate? completedAt,
}) {
  return GoalDraft(
    type: type,
    title: title,
    metricKey: metricKey,
    targetValue: targetValue,
    currentValue: currentValue,
    unit: unit,
    period: period,
    periodStart:
        periodStart ?? (period == null ? null : LocalDate(2026, 12, 28)),
    periodEnd: periodEnd ?? (period == null ? null : LocalDate(2027, 1, 3)),
    recurrence: recurrence,
    status: status,
    completedAt: completedAt,
  );
}

Matcher _invariant(String code) {
  return isA<RepositoryInvariantException>().having(
    (error) => error.code,
    'code',
    code,
  );
}

void main() {
  setUpAll(configureTestSqlite);

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftGoalRepository repository;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 12),
      localDate: LocalDate(2026, 12, 30),
    );
    repository = DriftGoalRepository(database, localDay);
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'createGoal persists schema v2 fields, mirror flag, and UTC timestamps',
    () async {
      final id = await repository.createGoal(
        _draft(
          type: GoalType.trend,
          title: 'Sleep level',
          metricKey: 'zen_stability',
          targetValue: 75,
          currentValue: 60.5,
          unit: 'points',
          period: 'month',
          periodStart: LocalDate(2026, 12, 1),
          periodEnd: LocalDate(2026, 12, 31),
          recurrence: GoalRecurrence.periodic,
        ),
      );

      final goals = await repository.readGoals();
      expect(goals, hasLength(1));
      final goal = goals.single;
      expect(goal.id, id);
      expect(goal.type, GoalType.trend);
      expect(goal.title, 'Sleep level');
      expect(goal.metricKey, 'zen_stability');
      expect(goal.targetValue, 75);
      expect(goal.currentValue, 60.5);
      expect(goal.unit, 'points');
      expect(goal.period, 'month');
      expect(goal.periodStart, LocalDate(2026, 12, 1));
      expect(goal.periodEnd, LocalDate(2026, 12, 31));
      expect(goal.recurrence, GoalRecurrence.periodic);
      expect(goal.status, GoalStatus.active);
      expect(goal.active, isTrue);
      expect(goal.completedAt, isNull);
      expect(goal.createdAtUtc, DateTime.utc(2026, 12, 30, 12));
      expect(goal.updatedAtUtc, DateTime.utc(2026, 12, 30, 12));
      expect(goal.createdAtUtc.isUtc, isTrue);

      final row = await database.select(database.goals).getSingle();
      expect(row.active, isTrue);
      expect(row.status, 'active');
      expect(row.recurrence, 'periodic');
      expect(row.goalType, 'trend');
      expect(row.metricKey, 'zen_stability');
    },
  );

  test(
    'readGoals(activeOnly) and watchGoals filter the active mirror',
    () async {
      final activeId = await repository.createGoal(_draft());
      final completedId = await repository.createGoal(
        _draft(
          title: 'Old goal',
          status: GoalStatus.completed,
          completedAt: LocalDate(2026, 12, 29),
        ),
      );

      final active = await repository.readGoals(activeOnly: true);
      expect(active.map((goal) => goal.id), [activeId]);
      final inactive = await repository.readGoals(activeOnly: false);
      expect(inactive.map((goal) => goal.id), [completedId]);

      final emissions = <List<Goal>>[];
      final subscription = repository
          .watchGoals(activeOnly: true)
          .listen(emissions.add);
      await pumpEventQueue();
      expect(emissions.last.map((goal) => goal.id), [activeId]);

      localDay.instantUtc = DateTime.utc(2026, 12, 31, 9);
      await repository.setGoalStatus(activeId, GoalStatus.archived);
      await repository.updateGoalProgress(activeId, 3);
      await pumpEventQueue();
      expect(emissions.last, isEmpty);
      await subscription.cancel();
    },
  );

  test('one active goal overall: second active create is rejected', () async {
    final activeId = await repository.createGoal(_draft());
    await expectLater(
      repository.createGoal(_draft(title: 'Second active')),
      throwsA(_invariant('active_goal_exists')),
    );

    // Completed/archived goals do not consume the active slot.
    final completedId = await repository.createGoal(
      _draft(
        title: 'Completed goal',
        status: GoalStatus.completed,
        completedAt: LocalDate(2026, 12, 30),
      ),
    );
    expect(completedId, isNot(activeId));

    // Archiving the active goal frees the slot.
    await repository.setGoalStatus(activeId, GoalStatus.archived);
    final replacementId = await repository.createGoal(
      _draft(title: 'Replacement'),
    );
    expect(replacementId, isNot(activeId));
    expect(
      (await repository.readGoals(activeOnly: true)).single.id,
      replacementId,
    );
  });

  test(
    'updateGoal rejects a second active goal and preserves createdAt',
    () async {
      final activeId = await repository.createGoal(_draft());
      final archivedId = await repository.createGoal(
        _draft(title: 'Archived', status: GoalStatus.archived),
      );
      final created = await repository.readGoals();
      final before = created.firstWhere((goal) => goal.id == archivedId);

      await expectLater(
        repository.updateGoal(archivedId, _draft(title: 'Reactivated')),
        throwsA(_invariant('active_goal_exists')),
      );

      await expectLater(
        repository.updateGoal(999, _draft()),
        throwsA(_invariant('goal_not_found')),
      );

      localDay.instantUtc = DateTime.utc(2026, 12, 31, 9);
      await repository.updateGoal(
        activeId,
        _draft(
          title: 'Updated active',
          targetValue: 7,
          recurrence: GoalRecurrence.periodic,
        ),
      );
      final updated = (await repository.readGoals()).firstWhere(
        (goal) => goal.id == activeId,
      );
      expect(updated.title, 'Updated active');
      expect(updated.targetValue, 7);
      expect(updated.recurrence, GoalRecurrence.periodic);
      expect(updated.createdAtUtc, before.createdAtUtc);
      expect(updated.updatedAtUtc, DateTime.utc(2026, 12, 31, 9));
    },
  );

  test(
    'setGoalStatus enforces completedAt shape and the active mirror',
    () async {
      final id = await repository.createGoal(_draft());

      await expectLater(
        repository.setGoalStatus(id, GoalStatus.completed),
        throwsA(_invariant('completed_at_required')),
      );
      await expectLater(
        repository.setGoalStatus(
          id,
          GoalStatus.archived,
          completedAt: LocalDate(2026, 12, 30),
        ),
        throwsA(_invariant('completed_at_not_allowed')),
      );
      await expectLater(
        repository.setGoalStatus(999, GoalStatus.archived),
        throwsA(_invariant('goal_not_found')),
      );

      await repository.setGoalStatus(
        id,
        GoalStatus.completed,
        completedAt: LocalDate(2026, 12, 30),
      );
      final completed = (await repository.readGoals()).single;
      expect(completed.status, GoalStatus.completed);
      expect(completed.active, isFalse);
      expect(completed.completedAt, LocalDate(2026, 12, 30));
      final row = await database.select(database.goals).getSingle();
      expect(row.active, isFalse);
      expect(row.completedAt, '2026-12-30');

      // A completed row cannot become a second active row.
      final activeId = await repository.createGoal(_draft(title: 'Active'));
      await expectLater(
        repository.setGoalStatus(id, GoalStatus.active),
        throwsA(_invariant('active_goal_exists')),
      );
      expect(activeId, isPositive);
    },
  );

  test(
    'updateGoalProgress stores null or finite values and rejects bad rows',
    () async {
      final id = await repository.createGoal(_draft());
      await repository.updateGoalProgress(id, 2.5);
      expect((await repository.readGoals()).single.currentValue, 2.5);
      await repository.updateGoalProgress(id, null);
      expect((await repository.readGoals()).single.currentValue, isNull);

      await expectLater(
        repository.updateGoalProgress(id, double.nan),
        throwsA(_invariant('current_value_invalid')),
      );
      await expectLater(
        repository.updateGoalProgress(999, 1),
        throwsA(_invariant('goal_not_found')),
      );
    },
  );

  test(
    'draft validation rejects period order and lifecycle/date mismatches',
    () async {
      await expectLater(
        repository.createGoal(
          _draft(
            periodStart: LocalDate(2026, 12, 31),
            periodEnd: LocalDate(2026, 12, 30),
          ),
        ),
        throwsA(_invariant('goal_period_order_invalid')),
      );
      await expectLater(
        repository.createGoal(_draft(status: GoalStatus.completed)),
        throwsA(_invariant('completed_at_required')),
      );
      await expectLater(
        repository.createGoal(_draft(completedAt: LocalDate(2026, 12, 30))),
        throwsA(_invariant('completed_at_not_allowed')),
      );
      await expectLater(
        repository.createGoal(_draft(targetValue: double.infinity)),
        throwsA(_invariant('target_value_invalid')),
      );
    },
  );

  test(
    'legacy multiple active rows are preserved; writes do not reconcile them',
    () async {
      final now = DateTime.utc(2026, 12, 30, 12);
      for (var index = 0; index < 2; index++) {
        await database
            .into(database.goals)
            .insert(
              GoalsCompanion.insert(
                goalType: 'habit',
                title: Value('Legacy $index'),
                metricKey: const Value('M-HYD-01'),
                targetValue: const Value(5),
                period: const Value('week'),
                periodStart: const Value('2026-12-28'),
                periodEnd: const Value('2027-01-03'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      }

      final active = await repository.readGoals(activeOnly: true);
      expect(active, hasLength(2));

      await expectLater(
        repository.createGoal(_draft(title: 'Third active')),
        throwsA(_invariant('active_goal_exists')),
      );
      await expectLater(
        repository.updateGoal(active.first.id, _draft(title: 'Still active')),
        throwsA(_invariant('active_goal_exists')),
      );

      // Archiving one legacy row is allowed and leaves the other untouched.
      await repository.setGoalStatus(active.first.id, GoalStatus.archived);
      final remaining = await repository.readGoals(activeOnly: true);
      expect(remaining.single.id, active.last.id);
      expect(
        (await repository.readGoals())
            .firstWhere((goal) => goal.id == active.first.id)
            .status,
        GoalStatus.archived,
      );
    },
  );

  test('deleteGoal removes only the requested row', () async {
    final first = await repository.createGoal(_draft());
    final second = await repository.createGoal(
      _draft(title: 'Archived', status: GoalStatus.archived),
    );
    await repository.deleteGoal(first);
    final goals = await repository.readGoals();
    expect(goals.map((goal) => goal.id), [second]);
    await repository.deleteGoal(999);
    expect(await repository.readGoals(), hasLength(1));
  });
}
