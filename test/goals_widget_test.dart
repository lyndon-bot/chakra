import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' hide Goal;
import 'package:zen_monkey/data/repositories/drift_goal_repository.dart';
import 'package:zen_monkey/data/repositories/goal_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/domain/goals/goals.dart';
import 'package:zen_monkey/features/goals/goals.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/goal_test_support.dart';
import 'support/test_database.dart';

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
        'M-WRK-01': const GoalMetricReading.known(2, unit: 'sessions'),
        'M-HYD-01': const GoalMetricReading.known(2, unit: 'days'),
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

  Future<void> pumpModule(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: GoalsModulePage(goalRepository: repository, goalService: service),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
  }

  Future<void> disposeModule(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> tapKey(WidgetTester tester, Key key) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enterField(WidgetTester tester, Key key, String text) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.enterText(finder, text);
    await tester.pump();
  }

  testWidgets('empty module shows neutral goal and summary states', (
    tester,
  ) async {
    await pumpModule(tester);

    expect(find.text('Goals'), findsWidgets);
    expect(find.byKey(const Key('goals-empty-active')), findsOneWidget);
    expect(find.text('No active goal yet'), findsOneWidget);
    expect(find.byKey(const Key('goals-create-button')), findsOneWidget);
    expect(find.byKey(const Key('goal-weekly-summary')), findsOneWidget);
    expect(find.byKey(const Key('goal-monthly-summary')), findsOneWidget);
    expect(
      find.text('No weekly goals or finished goals in this period yet.'),
      findsOneWidget,
    );
    expect(
      find.text('No monthly goals or finished goals in this period yet.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('goals-history-empty')), findsOneWidget);
    expect(find.text('No completed or archived goals yet.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeModule(tester);
  });

  testWidgets(
    'create flow saves an active goal with natural period and progress',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpModule(tester);

      await tapKey(tester, const Key('goals-create-button'));
      expect(find.text('New goal'), findsOneWidget);
      expect(find.text('Goal definition'), findsOneWidget);

      await enterField(tester, const Key('goal-title-field'), 'Strength week');
      await enterField(tester, const Key('goal-target-field'), '5');
      expect(find.text('Strength sessions'), findsOneWidget);
      await tapKey(tester, const Key('goal-save-button'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('goal-active-title')), findsOneWidget);
      expect(
        (tester.widget<Text>(find.byKey(const Key('goal-active-title')))).data,
        'Strength week',
      );
      expect(
        (tester.widget<Text>(find.byKey(const Key('goal-active-value')))).data,
        '2 of 5 sessions',
      );
      expect(
        (tester.widget<Text>(
          find.byKey(const Key('goal-active-percent')),
        )).data,
        '40%',
      );
      expect(find.text('Period in progress'), findsOneWidget);
      expect(find.byKey(const Key('goal-progress-bar')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Strength week')), findsWidgets);

      final saved = await tester.runAsync(
        () => repository.readGoals(activeOnly: true),
      );
      expect(saved, hasLength(1));
      expect(saved!.single.period, 'week');
      expect(saved.single.periodStart, LocalDate(2026, 12, 28));
      expect(saved.single.periodEnd, LocalDate(2027, 1, 3));
      expect(saved.single.currentValue, 2);
      expect(saved.single.targetValue, 5);
      expect(saved.single.status, GoalStatus.active);

      // The weekly summary includes the weekly active goal.
      expect(
        find.descendant(
          of: find.byKey(const Key('goal-weekly-summary')),
          matching: find.text('Strength week'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('goal-monthly-summary')),
          matching: find.text('Strength week'),
        ),
        findsNothing,
      );
      semantics.dispose();
      await disposeModule(tester);
    },
  );

  testWidgets('unknown progress shows a neutral reason and never zero', (
    tester,
  ) async {
    evaluator.readings['M-HYD-01'] = const GoalMetricReading.unknown(
      'insufficient_data',
    );
    await tester.runAsync(
      () => service.createGoal(
        goalDefinition(
          title: 'Hydration week',
          metricKey: 'M-HYD-01',
          targetValue: 5,
          unit: 'days',
        ),
      ),
    );
    await pumpModule(tester);

    expect(find.byKey(const Key('goal-progress-bar')), findsNothing);
    expect(find.byKey(const Key('goal-progress-unknown')), findsOneWidget);
    expect(find.text('Progress not available yet'), findsOneWidget);
    expect(
      find.text('Not enough local data yet for this period.'),
      findsOneWidget,
    );
    expect(
      (tester.widget<Text>(find.byKey(const Key('goal-active-value')))).data,
      'Target: 5 days',
    );
    expect(find.text('0%'), findsNothing);
    expect(tester.takeException(), isNull);
    await disposeModule(tester);
  });

  testWidgets('edit flow re-evaluates and changing period realigns', (
    tester,
  ) async {
    await tester.runAsync(
      () => service.createGoal(
        goalDefinition(
          title: 'Editable goal',
          metricKey: 'M-HYD-01',
          targetValue: 5,
          unit: 'days',
        ),
      ),
    );
    await pumpModule(tester);

    await tapKey(tester, const Key('goal-edit-button'));
    expect(find.text('Edit goal'), findsOneWidget);
    await enterField(tester, const Key('goal-target-field'), '10');
    await tapKey(tester, const Key('goal-period-month'));
    await tapKey(tester, const Key('goal-save-button'));
    await tester.pumpAndSettle();

    expect(
      (tester.widget<Text>(find.byKey(const Key('goal-active-title')))).data,
      'Editable goal',
    );
    expect(
      (tester.widget<Text>(find.byKey(const Key('goal-active-value')))).data,
      '2 of 10 days',
    );
    expect(
      (tester.widget<Text>(find.byKey(const Key('goal-active-percent')))).data,
      '20%',
    );
    expect(
      (tester.widget<Text>(find.byKey(const Key('goal-active-period')))).data,
      'December 2026',
    );
    final saved = await tester.runAsync(
      () => repository.readGoals(activeOnly: true),
    );
    expect(saved!.single.targetValue, 10);
    expect(saved.single.period, 'month');
    expect(saved.single.periodStart, LocalDate(2026, 12, 1));
    expect(saved.single.periodEnd, LocalDate(2026, 12, 31));
    expect(tester.takeException(), isNull);
    await disposeModule(tester);
  });

  testWidgets('archive and delete flows update history and free the slot', (
    tester,
  ) async {
    late int completedId;
    late int archivedId;
    await tester.runAsync(() async {
      await service.createGoal(
        goalDefinition(
          title: 'Active goal',
          metricKey: 'M-HYD-01',
          targetValue: 5,
          unit: 'days',
        ),
      );
      completedId = await repository.createGoal(
        GoalDraft(
          type: GoalType.habit,
          title: 'Completed goal',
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
      archivedId = await repository.createGoal(
        GoalDraft(
          type: GoalType.habit,
          title: 'Archived monthly goal',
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
      await repository.createGoal(
        GoalDraft(
          type: GoalType.habit,
          title: 'Archived weekly goal',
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
    });
    await pumpModule(tester);

    expect(
      find.byKey(ValueKey<String>('goal-history-$completedId')),
      findsOneWidget,
    );
    expect(
      find.byKey(ValueKey<String>('goal-history-$archivedId')),
      findsOneWidget,
    );
    expect(find.text('Completed goal'), findsWidgets);
    expect(find.text('Archived monthly goal'), findsWidgets);
    expect(
      find.textContaining('Recorded progress: 5 of 5 days'),
      findsOneWidget,
    );
    expect(find.text('Completed Dec 30, 2026'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('goal-weekly-summary')),
        matching: find.text('Completed: 1'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('goal-weekly-summary')),
        matching: find.text('Archived: 1'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('goal-monthly-summary')),
        matching: find.text('Completed: 1'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('goal-monthly-summary')),
        matching: find.text('Archived: 1'),
      ),
      findsOneWidget,
    );

    await tapKey(tester, const Key('goal-archive-button'));
    await tapKey(tester, const Key('goal-archive-confirm'));
    await tester.pumpAndSettle();
    expect(find.text('No active goal yet'), findsOneWidget);
    expect(find.byKey(const Key('goals-create-button')), findsOneWidget);

    await tapKey(tester, ValueKey<String>('goal-delete-$completedId'));
    await tapKey(tester, const Key('goal-delete-confirm'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(ValueKey<String>('goal-history-$completedId')),
      findsNothing,
    );
    expect(find.text('Completed goal'), findsNothing);
    expect(tester.takeException(), isNull);
    await disposeModule(tester);
  });

  testWidgets(
    'legacy invalid and multiple active states are shown without mutation',
    (tester) async {
      await tester.runAsync(() async {
        final now = DateTime.utc(2026, 12, 30, 12);
        await database
            .into(database.goals)
            .insert(
              GoalsCompanion.insert(
                goalType: 'habit',
                title: const Value('Needs attention'),
                targetValue: const Value(5),
                period: const Value('week'),
                periodStart: const Value('2026-12-28'),
                periodEnd: const Value('2027-01-03'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      });
      await pumpModule(tester);
      expect(
        find.text(
          'This goal needs a valid metric, target value, and period before '
          'progress can be shown.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('goal-progress-unknown')), findsOneWidget);
      expect(find.byKey(const Key('goal-edit-button')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await disposeModule(tester);

      // Two legacy active rows: both are preserved and offered for explicit
      // archiving; neither is auto-rolled or auto-archived.
      late int firstId;
      late int secondId;
      await tester.runAsync(() async {
        await repository.deleteGoal((await repository.readGoals()).single.id);
        final now = DateTime.utc(2026, 12, 30, 12);
        firstId = await database
            .into(database.goals)
            .insert(
              GoalsCompanion.insert(
                goalType: 'habit',
                title: const Value('Legacy A'),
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
        secondId = await database
            .into(database.goals)
            .insert(
              GoalsCompanion.insert(
                goalType: 'habit',
                title: const Value('Legacy B'),
                metricKey: const Value('M-HYD-01'),
                targetValue: const Value(5),
                currentValue: const Value(1),
                period: const Value('week'),
                periodStart: const Value('2026-12-28'),
                periodEnd: const Value('2027-01-03'),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      });
      await pumpModule(tester);
      expect(find.byKey(const Key('goals-multiple-active')), findsOneWidget);
      expect(find.text('Multiple active goals'), findsOneWidget);
      expect(find.text('Legacy A'), findsOneWidget);
      expect(find.text('Legacy B'), findsOneWidget);
      expect(find.byKey(const Key('goal-progress-bar')), findsNothing);

      await tapKey(tester, ValueKey<String>('goal-archive-$firstId'));
      await tapKey(tester, const Key('goal-archive-confirm'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('goals-multiple-active')), findsNothing);
      expect(
        (tester.widget<Text>(find.byKey(const Key('goal-active-title')))).data,
        'Legacy B',
      );

      final stored = await tester.runAsync(() => repository.readGoals());
      expect(stored, hasLength(2));
      expect(
        stored!.firstWhere((goal) => goal.id == firstId).status,
        GoalStatus.archived,
      );
      expect(
        stored.firstWhere((goal) => goal.id == secondId).status,
        GoalStatus.active,
      );
      expect(tester.takeException(), isNull);
      await disposeModule(tester);
    },
  );
}
