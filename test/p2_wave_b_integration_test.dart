import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/app/app_screens.dart';
import 'package:zen_monkey/app/zen_monkey_app.dart';
import 'package:zen_monkey/app/zen_monkey_integrations.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/approved_quote_library.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/drift_hydration_repository.dart';
import 'package:zen_monkey/data/repositories/drift_meal_repository.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_sleep_repository.dart';
import 'package:zen_monkey/data/repositories/drift_usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_plan_repository.dart';
import 'package:zen_monkey/data/repositories/drift_workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/goal_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/milestone_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/goals/goals.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';

import 'support/quote_test_support.dart';
import 'support/test_database.dart';
import 'support/home_section_test_support.dart';
import 'support/reduced_motion_tests.dart';

/// Integration coverage for the production Phase 2 Wave B wiring:
/// Home avatar/Zen Coin scoreboard/muscle heatmap, Profile milestone/quote
/// content, navigation, and explicit source-event hooks.
void main() {
  useReducedMotionInTests();
  late ApprovedExerciseCatalogData catalogData;
  late TaxonomyCatalog workoutCatalog;
  late WorkoutVocabulary workoutVocabulary;
  late ApprovedQuoteLibrary quoteLibrary;
  late String mappedExerciseId;

  setUpAll(() async {
    configureTestSqlite();
    final loader = AssetExerciseDataSource();
    catalogData = await loader.load();
    workoutCatalog = await loader.readCatalog(locale: kDefaultLocale);
    workoutVocabulary = await WorkoutVocabulary.load();
    quoteLibrary = loadAcceptedQuoteLibrary();
    final exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
    mappedExerciseId = catalogData.exercises.first.id;
    for (final exercise in catalogData.exercises) {
      final mapping = await exerciseData.readExerciseMapping(exercise.id);
      if (mapping != null &&
          (mapping.targetGroupIds.isNotEmpty ||
              mapping.supportingGroupIds.isNotEmpty)) {
        mappedExerciseId = exercise.id;
        break;
      }
    }
  });

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftProfileRepository profileRepository;
  late DriftWorkoutSessionRepository workoutSessionRepository;
  late DriftMealRepository mealRepository;
  late ZenMonkeyIntegrations integrations;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 12),
      localDate: LocalDate(2026, 12, 30),
    );
    profileRepository = DriftProfileRepository(database, localDay);
    final exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
    final workoutPlanRepository = DriftWorkoutPlanRepository(
      database,
      localDayService: localDay,
      exerciseReferences: exerciseData,
    );
    workoutSessionRepository = DriftWorkoutSessionRepository(
      database,
      localDayService: localDay,
      exerciseReferences: exerciseData,
    );
    mealRepository = DriftMealRepository(database, localDay);
    final sleepRepository = DriftSleepRepository(database, localDay);
    final hydrationRepository = DriftHydrationRepository(database, localDay);
    integrations = ZenMonkeyIntegrations(
      database: database,
      localDayService: localDay,
      profileRepository: profileRepository,
      workoutPlanRepository: workoutPlanRepository,
      workoutSessionRepository: workoutSessionRepository,
      mealRepository: mealRepository,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      exerciseTaxonomy: exerciseData,
      exerciseReferenceCatalog: exerciseData,
      quoteLibrarySource: StaticQuoteLibrarySource(quoteLibrary),
    );
  });

  // In-memory databases stay open for the widget tests because the live shell
  // owns Drift stream-query caches in the fake-async zone; the test process
  // releases them. The plain hook test closes its database itself.
  tearDown(() async {});

  Widget buildApp() {
    final exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
    return ZenMonkeyApp(
      profileRepository: profileRepository,
      usageEventRepository: DriftUsageEventRepository(
        database,
        localDay,
        allowedScreenIds: AppScreens.allowed,
      ),
      profileReset: profileRepository,
      localDayService: localDay,
      exerciseLibrary: exerciseData,
      exerciseTaxonomy: exerciseData,
      workoutPlanRepository: DriftWorkoutPlanRepository(
        database,
        localDayService: localDay,
        exerciseReferences: exerciseData,
      ),
      workoutSessionRepository: DriftWorkoutSessionRepository(
        database,
        localDayService: localDay,
        exerciseReferences: exerciseData,
      ),
      mealRepository: mealRepository,
      sleepRepository: DriftSleepRepository(database, localDay),
      hydrationRepository: DriftHydrationRepository(database, localDay),
      integrations: integrations,
      workoutVocabulary: workoutVocabulary,
      workoutCatalog: workoutCatalog,
    );
  }

  Future<void> pumpShell(WidgetTester tester) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
  }

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> selectTab(WidgetTester tester, String label) async {
    if (label == 'Profile') {
      await tester.tap(find.byKey(const Key('app-profile-avatar')));
    } else {
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('zen-dock')),
          matching: find.text(label),
        ),
      );
    }
    await tester.pumpAndSettle();
  }

  Future<List<int>> seedTwoStrengthSessions() async {
    final sessionIds = <int>[];
    for (var index = 0; index < 2; index++) {
      final sessionId = await workoutSessionRepository.recordSession(
        WorkoutSessionDraft(
          planId: null,
          kind: WorkoutKind.strength,
          localDate: LocalDate(2026, 12, 30),
          startedAtUtc: DateTime.utc(2026, 12, 30, 10 + index),
          durationMin: 30,
          effortTier: EffortTier.steady,
          rpe: 7,
          notes: null,
          origin: RecordOrigin.manual,
        ),
      );
      sessionIds.add(sessionId);
      await workoutSessionRepository.logSet(
        WorkoutSetDraft(
          workoutLogId: sessionId,
          blockItemId: null,
          roundIndex: null,
          exerciseId: mappedExerciseId,
          setIndex: 0,
          localDate: LocalDate(2026, 12, 30),
          reps: 10,
          durationSeconds: null,
          load: const WorkoutLoad.bodyweight(),
          rpe: null,
          completedAtUtc: DateTime.utc(2026, 12, 30, 10 + index, 30),
          origin: RecordOrigin.manual,
        ),
      );
    }
    return sessionIds;
  }

  testWidgets('Home shows avatar, Zen Coin scoreboard, and muscle heatmap', (
    tester,
  ) async {
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    await integrations.seedApprovedQuotes();
    final sessionIds = await seedTwoStrengthSessions();
    for (final id in sessionIds) {
      await integrations.economyService.recordWorkoutCompletion(
        sourceEventId: 'workout_session:$id',
        effort: EffortTier.steady,
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 12),
      );
    }

    await pumpShell(tester);

    expect(find.byKey(const Key('home-dashboard')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-recent-hub'));
    expect(find.byKey(const Key('home-economy-section')), findsOneWidget);
    expect(find.text('Workout'), findsWidgets);
    expect(find.text('+20'), findsNWidgets(2));
    expect(find.byKey(const Key('home-open-ledger')), findsOneWidget);

    await scrollHomeTo(tester, const Key('home-avatar-section'));
    expect(find.byKey(const Key('home-avatar-section')), findsOneWidget);
    expect(find.byKey(const Key('avatar-refresh')), findsOneWidget);
    expect(find.text('Monkey avatar'), findsOneWidget);

    await scrollHomeTo(tester, const Key('home-goals-section'));
    expect(find.byKey(const Key('home-goals-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-charts-section'));
    expect(find.byKey(const Key('home-charts-section')), findsOneWidget);
    expect(find.text('Muscle heatmap'), findsOneWidget);
    expect(find.text('Target group'), findsWidgets);
    await scrollHomeTo(tester, const Key('home-weekly-recap-section'));
    expect(find.byKey(const Key('home-weekly-recap-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-insights-section'));
    expect(find.byKey(const Key('home-insights-section')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets(
    'Home shows goals and M-GOAL-01 reads production domain progress',
    (tester) async {
      await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
      final now = DateTime.utc(2026, 12, 30, 12);
      await database.batch((batch) {
        batch.insertAll(database.waterLogs, [
          for (var day = 28; day <= 30; day++)
            WaterLogsCompanion.insert(
              cups: 8,
              localDate: '2026-12-$day',
              occurredAt: DateTime.utc(2026, 12, day, 12),
              origin: const Value('manual'),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
        ]);
      });
      final snapshot = await integrations.goalService.createGoal(
        GoalDefinition(
          type: GoalType.habit,
          title: 'Hydration week',
          metricKey: 'M-HYD-01',
          targetValue: 5,
          unit: 'days',
          period: GoalPeriodType.week,
          recurrence: GoalRecurrence.periodic,
        ),
      );
      expect(snapshot.progressRatio, closeTo(0.6, 1e-9));
      expect(
        (await integrations.goalRepository.readGoals(
          activeOnly: true,
        )).single.id,
        snapshot.goal.id,
      );

      final insight = await integrations.engine.queryMetric(
        metricId: 'M-GOAL-01',
        today: LocalDate(2026, 12, 30),
      );
      expect(insight.displayState, AnalyticsDisplayState.ready);
      expect(insight.value, closeTo(0.6, 1e-9));
      expect(insight.window.grain, AnalyticsGrain.week);
      expect(insight.window.start, LocalDate(2026, 12, 28));
      expect(insight.window.end, LocalDate(2026, 12, 30));
      expect(insight.window.partial, isTrue);

      await pumpShell(tester);
      expect(find.byKey(const Key('home-dashboard')), findsOneWidget);
      await scrollHomeTo(tester, const Key('home-goals-section'));
      expect(find.byKey(const Key('home-goals-section')), findsOneWidget);
      expect(find.byKey(const Key('goals-module')), findsOneWidget);
      expect(find.text('Hydration week'), findsWidgets);
      expect(find.byKey(const Key('goal-active-title')), findsOneWidget);
      expect(find.byKey(const Key('goal-progress-bar')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await disposeApp(tester);
    },
  );

  testWidgets(
    'Profile shows Zen Awakening milestone and quote content and tabs navigate',
    (tester) async {
      await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
      await integrations.seedApprovedQuotes();
      await integrations.milestoneRepository.recordMilestone(
        MilestoneDraft(
          milestoneKey: 'first_full_muscle_coverage',
          triggeredAtUtc: localDay.nowUtc(),
          quoteId: 'Q-029',
        ),
      );

      await pumpShell(tester);
      await selectTab(tester, 'Profile');

      expect(find.text('Your profile'), findsOneWidget);
      expect(
        find.byKey(const Key('profile-milestones-section')),
        findsOneWidget,
      );
      expect(find.text('Zen Awakening'), findsOneWidget);
      expect(find.text('A whole body of practice'), findsOneWidget);
      expect(
        find.byKey(const ValueKey<String>('quote-Q-029-text')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('quote-Q-029-gate-note')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey<String>('milestone-gate-summary')),
        findsOneWidget,
      );

      await selectTab(tester, 'Home');
      expect(find.byKey(const Key('home-dashboard')), findsOneWidget);
      await selectTab(tester, 'Training');
      expect(find.text('New plan'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await disposeApp(tester);
    },
  );

  test('source-event hooks award a 3-color meal and a milestone', () async {
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    await integrations.seedApprovedQuotes();
    await integrations.start();

    final mealId = await mealRepository.logMeal(
      MealLogDraft(
        mealType: 'Integration meal',
        colors: {MealColor.red, MealColor.green, MealColor.whiteBrown},
        processingLevel: ProcessingLevel.whole,
        wholeFoodRatio: null,
        fiberRichness: null,
        proteinSourceQuality: null,
        waterContent: null,
        notes: null,
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 12),
        origin: RecordOrigin.manual,
      ),
    );
    final mealEntry = await _waitForValue(
      () => integrations.economyRepository.findEntryBySourceEventId(
        'meal_colors:$mealId',
      ),
    );
    expect(mealEntry, isNotNull);
    expect(mealEntry!.amount, 5);
    expect(mealEntry.kind, isNotNull);

    final now = DateTime.utc(2026, 12, 30, 9);
    await database.batch((batch) {
      batch.insertAll(database.workoutLogs, [
        for (var index = 0; index < 100; index++)
          WorkoutLogsCompanion.insert(
            kind: 'strength',
            localDate: '2026-12-30',
            startedAtUtc: Value(now),
            durationMin: const Value(30),
            effortTier: const Value('steady'),
            origin: const Value('manual'),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
      ]);
    });

    final milestone = await _waitForValue(
      () => integrations.milestoneRepository.findMilestone(
        'hundred_cumulative_workouts',
      ),
    );
    expect(milestone, isNotNull);
    expect(milestone!.quoteId, 'Q-033');

    await integrations.dispose();
    await database.close();
  });
}

Future<T?> _waitForValue<T>(
  Future<T?> Function() read, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (true) {
    final value = await read();
    if (value != null) return value;
    if (DateTime.now().isAfter(deadline)) return null;
    await Future<void>.delayed(const Duration(milliseconds: 25));
  }
}
