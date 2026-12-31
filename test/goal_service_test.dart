import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' hide Goal;
import 'package:zen_monkey/data/repositories/drift_goal_repository.dart';
import 'package:zen_monkey/data/repositories/goal_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/domain/goals/goals.dart';

import 'support/goal_test_support.dart';
import 'support/test_database.dart';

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
  late ScriptedGoalMetricEvaluator evaluator;
  late GoalService service;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 12),
      localDate: LocalDate(2026, 12, 30),
    );
    repository = DriftGoalRepository(database, localDay);
    evaluator = ScriptedGoalMetricEvaluator(
      readings: {
        'M-HYD-01': const GoalMetricReading.known(2, unit: 'days'),
        'zen_stability': const GoalMetricReading.known(60, unit: 'points'),
      },
    );
    service = GoalService(
      goalRepository: repository,
      localDayService: localDay,
      metricEvaluator: evaluator,
    );
  });

  tearDown(() async {
    await database.close();
  });

  group('natural periods', () {
    test('day, Monday–Sunday week, and calendar month bounds', () {
      final date = LocalDate(2026, 12, 30);
      final day = GoalPeriods.boundsFor(GoalPeriodType.day, date);
      expect(day.start, LocalDate(2026, 12, 30));
      expect(day.end, LocalDate(2026, 12, 30));

      final week = GoalPeriods.boundsFor(GoalPeriodType.week, date);
      expect(week.start, LocalDate(2026, 12, 28));
      expect(week.end, LocalDate(2027, 1, 3));
      expect(week.contains(LocalDate(2026, 12, 28)), isTrue);
      expect(week.contains(LocalDate(2027, 1, 3)), isTrue);
      expect(week.contains(LocalDate(2027, 1, 4)), isFalse);

      final month = GoalPeriods.boundsFor(GoalPeriodType.month, date);
      expect(month.start, LocalDate(2026, 12, 1));
      expect(month.end, LocalDate(2026, 12, 31));

      final february = GoalPeriods.boundsFor(
        GoalPeriodType.month,
        LocalDate(2028, 2, 10),
      );
      expect(february.start, LocalDate(2028, 2, 1));
      expect(february.end, LocalDate(2028, 2, 29));

      expect(GoalPeriodTypeToken.tryParse('week'), GoalPeriodType.week);
      expect(GoalPeriodTypeToken.tryParse('quarter'), isNull);
      expect(GoalPeriods.boundsForToken('month', date), month);
      expect(GoalPeriods.boundsForToken('quarter', date), isNull);
      expect(
        GoalPeriods.isNaturalPeriod(GoalPeriodType.week, week.start, week.end),
        isTrue,
      );
      expect(
        GoalPeriods.isNaturalPeriod(
          GoalPeriodType.week,
          LocalDate(2026, 12, 29),
          LocalDate(2027, 1, 3),
        ),
        isFalse,
      );
    });
  });

  group('create and progress', () {
    test(
      'create aligns the natural period, evaluates current, and stores progress',
      () async {
        final snapshot = await service.createGoal(goalDefinition());

        expect(snapshot.goal.status, GoalStatus.active);
        expect(snapshot.goal.period, 'week');
        expect(snapshot.goal.periodStart, LocalDate(2026, 12, 28));
        expect(snapshot.goal.periodEnd, LocalDate(2027, 1, 3));
        expect(snapshot.periodType, GoalPeriodType.week);
        expect(
          snapshot.periodBounds,
          GoalPeriodBounds(
            type: GoalPeriodType.week,
            start: LocalDate(2026, 12, 28),
            end: LocalDate(2027, 1, 3),
          ),
        );
        expect(snapshot.currentValue, 2);
        expect(snapshot.targetValue, 5);
        expect(snapshot.progressRatio, 0.4);
        expect(snapshot.targetMet, isFalse);
        expect(snapshot.isPartial, isTrue);
        expect(snapshot.reasonCode, isNull);
        expect(snapshot.evaluatedOn, LocalDate(2026, 12, 30));

        expect(evaluator.requests, hasLength(1));
        expect(evaluator.requests.single.type, GoalType.habit);
        expect(evaluator.requests.single.metricKey, 'M-HYD-01');
        expect(evaluator.requests.single.period, GoalPeriodType.week);
        expect(
          evaluator.requests.single.evaluationDate,
          LocalDate(2026, 12, 30),
        );

        final stored = (await repository.readGoals()).single;
        expect(stored.currentValue, 2);
        expect(stored.active, isTrue);
      },
    );

    test(
      'a once goal completes immediately when the current period already meets the target',
      () async {
        evaluator.readings['M-HYD-01'] = const GoalMetricReading.known(
          5,
          unit: 'days',
        );
        final snapshot = await service.createGoal(goalDefinition());

        expect(snapshot.goal.status, GoalStatus.completed);
        expect(snapshot.goal.active, isFalse);
        expect(snapshot.goal.completedAt, LocalDate(2026, 12, 30));
        expect(snapshot.progressRatio, 1);
        expect(snapshot.targetMet, isTrue);
        expect(await repository.readGoals(activeOnly: true), isEmpty);
        expect((await repository.readGoals()).single.currentValue, 5);

        // The slot is free for a new active goal.
        evaluator.readings['M-HYD-01'] = const GoalMetricReading.known(1);
        final next = await service.createGoal(
          goalDefinition(title: 'Next goal', targetValue: 3),
        );
        expect(next.goal.status, GoalStatus.active);
        expect(await repository.readGoals(activeOnly: true), hasLength(1));
      },
    );

    test('rejects invalid definitions and a second active goal', () async {
      await expectLater(
        service.createGoal(goalDefinition(title: '  ')),
        throwsA(_invariant('goal_title_required')),
      );
      await expectLater(
        service.createGoal(goalDefinition(targetValue: 0)),
        throwsA(_invariant('goal_target_positive')),
      );
      await expectLater(
        service.createGoal(goalDefinition(targetValue: double.nan)),
        throwsA(_invariant('goal_target_positive')),
      );
      await expectLater(
        service.createGoal(goalDefinition(metricKey: 'M-NUT-03')),
        throwsA(_invariant('goal_metric_invalid')),
      );
      await expectLater(
        service.createGoal(
          goalDefinition(type: GoalType.balance, metricKey: 'M-HYD-01'),
        ),
        throwsA(_invariant('goal_metric_invalid')),
      );
      await expectLater(
        service.createGoal(
          goalDefinition(type: GoalType.trend, metricKey: 'M-GOAL-01'),
        ),
        throwsA(_invariant('goal_metric_invalid')),
      );
      expect(await repository.readGoals(), isEmpty);

      await service.createGoal(goalDefinition());
      await expectLater(
        service.createGoal(goalDefinition(title: 'Second')),
        throwsA(_invariant('active_goal_exists')),
      );
    });

    test(
      'progress clamps at 1, unknown stays unknown, and failures remain null',
      () async {
        evaluator.readings['M-HYD-01'] = const GoalMetricReading.known(12);
        final over = await service.createGoal(goalDefinition());
        expect(over.progressRatio, 1);
        expect(over.targetMet, isTrue);

        evaluator.readings['M-HYD-01'] = const GoalMetricReading.unknown(
          'insufficient_data',
        );
        final unknown = await service.createGoal(
          goalDefinition(
            title: 'Unknown goal',
            recurrence: GoalRecurrence.periodic,
          ),
        );
        expect(unknown.progressRatio, isNull);
        expect(unknown.currentValue, isNull);
        expect(unknown.targetMet, isFalse);
        expect(unknown.reasonCode, 'insufficient_data');
        expect(
          (await repository.readGoals(activeOnly: true)).single.currentValue,
          isNull,
        );
      },
    );

    test(
      'update re-evaluates immediately, re-aligns changed periods, and refuses reopening',
      () async {
        final first = await service.createGoal(goalDefinition());
        final id = first.goal.id;

        evaluator.readings['M-HYD-01'] = const GoalMetricReading.known(4);
        final updated = await service.updateGoal(
          id,
          goalDefinition(title: 'Renamed', targetValue: 8),
        );
        expect(updated.goal.title, 'Renamed');
        expect(updated.goal.targetValue, 8);
        expect(updated.progressRatio, 0.5);
        expect(evaluator.requests.last.metricKey, 'M-HYD-01');
        // Same period token keeps the existing current natural week.
        expect(updated.goal.periodStart, LocalDate(2026, 12, 28));
        expect(updated.goal.periodEnd, LocalDate(2027, 1, 3));

        final month = await service.updateGoal(
          id,
          goalDefinition(
            title: 'Monthly',
            targetValue: 8,
            period: GoalPeriodType.month,
          ),
        );
        expect(month.goal.period, 'month');
        expect(month.goal.periodStart, LocalDate(2026, 12, 1));
        expect(month.goal.periodEnd, LocalDate(2026, 12, 31));
        expect(evaluator.requests.last.period, GoalPeriodType.month);
        expect(month.isPartial, isTrue);

        // Lowering the target makes the once goal complete immediately.
        evaluator.readings['M-HYD-01'] = const GoalMetricReading.known(4);
        final completed = await service.updateGoal(
          id,
          goalDefinition(
            title: 'Monthly',
            targetValue: 4,
            period: GoalPeriodType.month,
          ),
        );
        expect(completed.goal.status, GoalStatus.completed);
        expect(completed.goal.completedAt, LocalDate(2026, 12, 30));
        expect(completed.progressRatio, 1);

        await expectLater(
          service.updateGoal(
            id,
            goalDefinition(title: 'Reopen', targetValue: 1),
          ),
          throwsA(_invariant('goal_not_active')),
        );
        expect(
          (await repository.readGoals()).single.status,
          GoalStatus.completed,
        );
      },
    );

    test(
      'editing an elapsed active goal realigns to the current natural period',
      () async {
        await service.createGoal(
          goalDefinition(title: 'Elapsed edit'),
          today: LocalDate(2026, 12, 24),
        );
        final updated = await service.updateGoal(
          (await repository.readGoals(activeOnly: true)).single.id,
          goalDefinition(title: 'Elapsed edit', targetValue: 8),
          today: LocalDate(2026, 12, 30),
        );
        expect(updated.goal.periodStart, LocalDate(2026, 12, 28));
        expect(updated.goal.periodEnd, LocalDate(2027, 1, 3));
        expect(updated.currentValue, 2);
        expect(updated.progressRatio, 0.25);
        expect(evaluator.requests.last.evaluationDate, LocalDate(2026, 12, 30));
      },
    );

    test('changing to periodic keeps a met target active', () async {
      await service.createGoal(goalDefinition());
      evaluator.readings['M-HYD-01'] = const GoalMetricReading.known(5);
      final updated = await service.updateGoal(
        (await repository.readGoals(activeOnly: true)).single.id,
        goalDefinition(recurrence: GoalRecurrence.periodic),
      );
      expect(updated.goal.status, GoalStatus.active);
      expect(updated.targetMet, isTrue);
      expect(await repository.readGoals(activeOnly: true), hasLength(1));
    });
  });

  group('rollover and lifecycle', () {
    test(
      'periodic goals advance directly to the current natural period without replay or history',
      () async {
        evaluator.onEvaluate = (request) {
          if (request.evaluationDate == LocalDate(2026, 12, 27)) {
            return const GoalMetricReading.known(5);
          }
          if (request.evaluationDate == LocalDate(2027, 1, 5)) {
            return const GoalMetricReading.known(1);
          }
          return const GoalMetricReading.known(2);
        };
        final created = await service.createGoal(
          goalDefinition(
            title: 'Weekly hydration',
            recurrence: GoalRecurrence.periodic,
          ),
          today: LocalDate(2026, 12, 24),
        );
        expect(created.goal.periodStart, LocalDate(2026, 12, 21));
        expect(created.goal.periodEnd, LocalDate(2026, 12, 27));
        evaluator.requests.clear();

        final outcome = await service.reconcile(today: LocalDate(2027, 1, 5));

        expect(outcome.activeGoalCount, 1);
        expect(outcome.updatedGoalCount, 1);
        expect(outcome.activeGoal, isNotNull);
        expect(outcome.activeGoal!.goal.status, GoalStatus.active);
        expect(outcome.activeGoal!.goal.periodStart, LocalDate(2027, 1, 4));
        expect(outcome.activeGoal!.goal.periodEnd, LocalDate(2027, 1, 10));
        expect(outcome.activeGoal!.currentValue, 1);
        expect(outcome.activeGoal!.progressRatio, 0.2);
        expect(outcome.activeGoal!.isPartial, isTrue);
        expect(outcome.transitions, hasLength(1));
        final transition = outcome.transitions.single;
        expect(transition.fromPeriod.start, LocalDate(2026, 12, 21));
        expect(transition.toPeriod.start, LocalDate(2027, 1, 4));
        expect(transition.evaluation.evaluatedOn, LocalDate(2026, 12, 27));
        expect(transition.evaluation.progressRatio, 1);

        // No intermediate missed period was replayed and no history row exists.
        expect(
          evaluator.requests.map((request) => request.evaluationDate).toList(),
          [LocalDate(2026, 12, 27), LocalDate(2027, 1, 5)],
        );
        final goals = await repository.readGoals();
        expect(goals, hasLength(1));
        expect(goals.single.status, GoalStatus.active);
        expect(goals.single.periodStart, LocalDate(2027, 1, 4));
        expect(goals.single.periodEnd, LocalDate(2027, 1, 10));
        expect(goals.single.currentValue, 1);
      },
    );

    test('once goal completes at period end when the target was met', () async {
      evaluator.onEvaluate = (request) {
        if (request.evaluationDate == LocalDate(2026, 12, 27)) {
          return const GoalMetricReading.known(5);
        }
        return const GoalMetricReading.known(2);
      };
      await service.createGoal(
        goalDefinition(title: 'Once hydration'),
        today: LocalDate(2026, 12, 24),
      );
      evaluator.requests.clear();

      final outcome = await service.reconcile(today: LocalDate(2027, 1, 5));

      expect(outcome.activeGoal, isNull);
      expect(outcome.activeGoalCount, 1);
      expect(outcome.updatedGoalCount, 2);
      final transition = outcome.transitions.single;
      expect(transition.toStatus, GoalStatus.completed);
      expect(transition.completedAt, LocalDate(2026, 12, 27));
      expect(transition.evaluation.evaluatedOn, LocalDate(2026, 12, 27));
      expect(transition.evaluation.progressRatio, 1);
      final goal = (await repository.readGoals()).single;
      expect(goal.status, GoalStatus.completed);
      expect(goal.completedAt, LocalDate(2026, 12, 27));
      expect(goal.currentValue, 5);
      expect(goal.periodEnd, LocalDate(2026, 12, 27));
      expect(await repository.readGoals(activeOnly: true), isEmpty);
      // Only the ended-period evaluation ran; no current-period evaluation.
      expect(evaluator.requests, hasLength(1));
      expect(evaluator.requests.single.evaluationDate, LocalDate(2026, 12, 27));
    });

    test(
      'once goal archives at period end without completion, including unknown',
      () async {
        evaluator.onEvaluate = (request) => const GoalMetricReading.known(2);
        await service.createGoal(
          goalDefinition(title: 'Not met'),
          today: LocalDate(2026, 12, 24),
        );
        final archived = await service.reconcile(today: LocalDate(2027, 1, 5));
        expect(archived.transitions.single.toStatus, GoalStatus.archived);
        expect(archived.transitions.single.completedAt, isNull);
        expect(archived.transitions.single.evaluation.progressRatio, 0.4);
        final goal = (await repository.readGoals()).single;
        expect(goal.status, GoalStatus.archived);
        expect(goal.completedAt, isNull);
        expect(goal.currentValue, 2);
      },
    );

    test(
      'unknown ended once reading archives after clearing current',
      () async {
        evaluator.onEvaluate = (request) => const GoalMetricReading.known(2);
        await service.createGoal(
          goalDefinition(title: 'Unknown ended'),
          today: LocalDate(2026, 12, 24),
        );
        evaluator.onEvaluate = (request) =>
            const GoalMetricReading.unknown('insufficient_data');
        final outcome = await service.reconcile(today: LocalDate(2027, 1, 5));
        expect(outcome.transitions.single.toStatus, GoalStatus.archived);
        expect(outcome.transitions.single.evaluation.progressRatio, isNull);
        final goal = (await repository.readGoals()).single;
        expect(goal.status, GoalStatus.archived);
        expect(goal.currentValue, isNull);
      },
    );

    test(
      'a once goal completes during its current period and is not reopened',
      () async {
        await service.createGoal(goalDefinition(title: 'Current once'));
        evaluator.onEvaluate = (request) => const GoalMetricReading.known(7);
        final outcome = await service.reconcile(today: LocalDate(2026, 12, 30));
        expect(outcome.activeGoal, isNull);
        final transition = outcome.transitions.single;
        expect(transition.toStatus, GoalStatus.completed);
        expect(transition.completedAt, LocalDate(2026, 12, 30));
        expect(transition.evaluation.progressRatio, 1);
        final completed = (await repository.readGoals()).single;
        expect(completed.status, GoalStatus.completed);
        expect(completed.currentValue, 7);

        evaluator.requests.clear();
        final again = await service.reconcile(today: LocalDate(2026, 12, 31));
        expect(again.activeGoal, isNull);
        expect(again.updatedGoalCount, 0);
        expect(evaluator.requests, isEmpty);
        expect(
          (await repository.readGoals()).single.status,
          GoalStatus.completed,
        );
      },
    );

    test(
      'archive is allowed at any time, frees the slot, and does not reopen',
      () async {
        final created = await service.createGoal(goalDefinition());
        evaluator.readings['M-HYD-01'] = const GoalMetricReading.known(3);
        await service.archiveGoal(
          created.goal.id,
          today: LocalDate(2026, 12, 30),
        );
        final archived = (await repository.readGoals()).single;
        expect(archived.status, GoalStatus.archived);
        expect(archived.completedAt, isNull);
        expect(archived.currentValue, 3);
        expect(await repository.readGoals(activeOnly: true), isEmpty);

        // Idempotent archive and no reopening.
        await service.archiveGoal(
          created.goal.id,
          today: LocalDate(2026, 12, 31),
        );
        expect(
          (await repository.readGoals()).single.status,
          GoalStatus.archived,
        );
        await expectLater(
          service.archiveGoal(999),
          throwsA(_invariant('goal_not_found')),
        );

        // Completed goals are not archived/reopened.
        evaluator.readings['M-HYD-01'] = const GoalMetricReading.known(5);
        final completed = await service.createGoal(
          goalDefinition(title: 'Completed'),
        );
        await expectLater(
          service.archiveGoal(completed.goal.id),
          throwsA(_invariant('goal_not_active')),
        );
        await service.deleteGoal(completed.goal.id);
        expect(await repository.readGoals(), hasLength(1));
      },
    );
  });

  group('legacy state and read-only progress', () {
    test(
      'multiple legacy active rows are reported without silent reconciliation',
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
                  currentValue: const Value(2),
                  period: const Value('week'),
                  periodStart: const Value('2026-12-28'),
                  periodEnd: const Value('2027-01-03'),
                  createdAt: Value(now),
                  updatedAt: Value(now),
                ),
              );
        }
        evaluator.requests.clear();

        final outcome = await service.reconcile(today: LocalDate(2027, 1, 5));
        expect(outcome.hasMultipleActiveGoals, isTrue);
        expect(outcome.activeGoalCount, 2);
        expect(outcome.activeGoal, isNull);
        expect(outcome.transitions, isEmpty);
        expect(outcome.updatedGoalCount, 0);
        expect(evaluator.requests, isEmpty);
        final goals = await repository.readGoals();
        expect(goals, hasLength(2));
        expect(goals.every((goal) => goal.status == GoalStatus.active), isTrue);
        expect(
          goals.every((goal) => goal.periodStart == LocalDate(2026, 12, 28)),
          isTrue,
        );
        expect(
          await service.readActiveGoalProgress(today: LocalDate(2027, 1, 5)),
          isNull,
        );

        await service.archiveGoal(goals.first.id, today: LocalDate(2027, 1, 5));
        final remaining = await repository.readGoals(activeOnly: true);
        expect(remaining.single.id, goals.last.id);
      },
    );

    test(
      'invalid legacy active goals report invalid_goal and are not mutated',
      () async {
        final now = DateTime.utc(2026, 12, 30, 12);
        final invalidId = await database
            .into(database.goals)
            .insert(
              GoalsCompanion.insert(
                goalType: 'habit',
                title: const Value('Missing metric'),
                targetValue: const Value(5),
                period: const Value('week'),
                periodStart: const Value('2026-12-28'),
                periodEnd: const Value('2027-01-03'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
        evaluator.requests.clear();

        final outcome = await service.reconcile(today: LocalDate(2026, 12, 30));
        expect(outcome.activeGoal, isNotNull);
        expect(outcome.activeGoal!.reasonCode, 'invalid_goal');
        expect(outcome.activeGoal!.progressRatio, isNull);
        expect(outcome.updatedGoalCount, 0);
        expect(evaluator.requests, isEmpty);
        final goal = (await repository.readGoals()).single;
        expect(goal.id, invalidId);
        expect(goal.status, GoalStatus.active);
        expect(goal.currentValue, isNull);

        // Non-natural period bounds are invalid too (never silently realigned).
        await repository.deleteGoal(invalidId);
        await database
            .into(database.goals)
            .insert(
              GoalsCompanion.insert(
                goalType: 'habit',
                title: const Value('Odd period'),
                metricKey: const Value('M-HYD-01'),
                targetValue: const Value(5),
                period: const Value('week'),
                periodStart: const Value('2026-12-29'),
                periodEnd: const Value('2027-01-03'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
        final odd = await service.reconcile(today: LocalDate(2026, 12, 30));
        expect(odd.activeGoal!.reasonCode, 'invalid_goal');
        expect(odd.updatedGoalCount, 0);
      },
    );

    test(
      'readActiveGoalProgress is read-only and reports rollover_pending when elapsed',
      () async {
        await service.createGoal(
          goalDefinition(title: 'Read only'),
          today: LocalDate(2026, 12, 24),
        );
        evaluator.requests.clear();

        final expired = await service.readActiveGoalProgress(
          today: LocalDate(2026, 12, 30),
        );
        expect(expired, isNotNull);
        expect(expired!.reasonCode, 'rollover_pending');
        expect(expired.progressRatio, isNull);
        expect(evaluator.requests, isEmpty);
        var stored = (await repository.readGoals()).single;
        expect(stored.status, GoalStatus.active);
        expect(stored.periodStart, LocalDate(2026, 12, 21));
        expect(stored.currentValue, 2);

        // Current-period read computes a fresh value without persisting it.
        await service.archiveGoal(stored.id, today: LocalDate(2026, 12, 24));
        evaluator.readings['M-HYD-01'] = const GoalMetricReading.known(2);
        final current = await service.createGoal(
          goalDefinition(title: 'Current read'),
          today: LocalDate(2026, 12, 30),
        );
        evaluator.readings['M-HYD-01'] = const GoalMetricReading.known(4);
        evaluator.requests.clear();
        final read = await service.readActiveGoalProgress(
          today: LocalDate(2026, 12, 30),
        );
        expect(read!.progressRatio, 0.8);
        expect(read.currentValue, 4);
        expect(read.isPartial, isTrue);
        expect(evaluator.requests, hasLength(1));
        stored = (await repository.readGoals(activeOnly: true)).single;
        expect(stored.currentValue, 2);
        expect(stored.id, current.goal.id);

        final reconciled = await service.reconcile(
          today: LocalDate(2026, 12, 30),
        );
        expect(reconciled.updatedGoalCount, 1);
        expect(
          (await repository.readGoals(activeOnly: true)).single.currentValue,
          4,
        );
      },
    );
  });

  group('weekly and monthly summaries', () {
    test(
      'summaries include matching active goal and finished goals only',
      () async {
        final active = await service.createGoal(
          goalDefinition(title: 'Weekly active', period: GoalPeriodType.week),
        );
        await repository.createGoal(
          GoalDraft(
            type: GoalType.habit,
            title: 'Completed weekly',
            metricKey: 'M-HYD-01',
            targetValue: 5,
            currentValue: 5,
            unit: 'days',
            period: 'week',
            periodStart: LocalDate(2026, 12, 28),
            periodEnd: LocalDate(2027, 1, 3),
            recurrence: GoalRecurrence.once,
            status: GoalStatus.completed,
            completedAt: LocalDate(2026, 12, 30),
          ),
        );
        await repository.createGoal(
          GoalDraft(
            type: GoalType.habit,
            title: 'Archived weekly',
            metricKey: 'M-HYD-01',
            targetValue: 5,
            currentValue: 2,
            unit: 'days',
            period: 'week',
            periodStart: LocalDate(2026, 12, 28),
            periodEnd: LocalDate(2027, 1, 3),
            recurrence: GoalRecurrence.periodic,
            status: GoalStatus.archived,
            completedAt: null,
          ),
        );
        await repository.createGoal(
          GoalDraft(
            type: GoalType.habit,
            title: 'Archived monthly',
            metricKey: 'M-HYD-01',
            targetValue: 20,
            currentValue: 8,
            unit: 'days',
            period: 'month',
            periodStart: LocalDate(2026, 12, 1),
            periodEnd: LocalDate(2026, 12, 31),
            recurrence: GoalRecurrence.periodic,
            status: GoalStatus.archived,
            completedAt: null,
          ),
        );
        final goals = await repository.readGoals();
        final snapshot = await service.readActiveGoalProgress(
          today: LocalDate(2026, 12, 30),
        );
        final weekly = GoalSummaries.weekly(
          goals: goals,
          activeGoal: snapshot,
          today: LocalDate(2026, 12, 30),
        );
        final monthly = GoalSummaries.monthly(
          goals: goals,
          activeGoal: snapshot,
          today: LocalDate(2026, 12, 30),
        );

        expect(weekly.periodType, GoalPeriodType.week);
        expect(weekly.bounds.start, LocalDate(2026, 12, 28));
        expect(weekly.activeGoal!.goal.id, active.goal.id);
        expect(weekly.completedGoals.map((goal) => goal.title), [
          'Completed weekly',
        ]);
        expect(weekly.archivedGoals.map((goal) => goal.title), [
          'Archived weekly',
        ]);
        expect(monthly.activeGoal, isNull);
        expect(monthly.completedGoals.map((goal) => goal.title), [
          'Completed weekly',
        ]);
        expect(monthly.archivedGoals.map((goal) => goal.title), [
          'Archived monthly',
        ]);
        expect(weekly.isEmpty, isFalse);
      },
    );
  });
}
