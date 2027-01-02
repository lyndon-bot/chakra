import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/app/app_screens.dart';
import 'package:zen_monkey/app/zen_monkey_app.dart';
import 'package:zen_monkey/app/zen_monkey_integrations.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/approved_quote_library.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_wiki_repository.dart';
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
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';
import 'package:zen_monkey/domain/goals/goals.dart';
import 'package:zen_monkey/domain/owner_import/owner_journal_parser.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';

import 'support/owner_journal_fixture.dart';
import 'support/home_section_test_support.dart';
import 'support/quote_test_support.dart';
import 'support/test_database.dart';
import 'support/reduced_motion_tests.dart';

/// Integration coverage for the combined Phase 2 Wave C production app:
/// Home sections (avatar, economy/points, goals, charts, weekly recap,
/// insights), Profile -> Settings owner-journal import with D-50 reward and
/// streak exception, Training library body-image filtering and affected-muscle
/// body map, and P2.13 structured block plan/session flows.
void main() {
  useReducedMotionInTests();
  late ApprovedExerciseCatalogData catalogData;
  late TaxonomyCatalog workoutCatalog;
  late WorkoutVocabulary workoutVocabulary;
  late ApprovedQuoteLibrary quoteLibrary;
  late String mappedExerciseId;
  late String mappedExerciseSearch;

  setUpAll(() async {
    configureTestSqlite();
    final loader = AssetExerciseDataSource();
    catalogData = await loader.load();
    workoutCatalog = await loader.readCatalog(locale: kDefaultLocale);
    workoutVocabulary = await WorkoutVocabulary.load();
    quoteLibrary = loadAcceptedQuoteLibrary();
    final exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
    mappedExerciseId = catalogData.exercises.first.id;
    mappedExerciseSearch = catalogData.exercises.first.sourceId;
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
  late AssetExerciseDataSource exerciseData;
  late AssetExerciseWikiRepository exerciseWiki;
  late DriftWorkoutPlanRepository workoutPlanRepository;
  late DriftWorkoutSessionRepository workoutSessionRepository;
  late DriftMealRepository mealRepository;
  late DriftSleepRepository sleepRepository;
  late DriftHydrationRepository hydrationRepository;
  late ZenMonkeyIntegrations integrations;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 1, 6, 12),
      localDate: LocalDate(2026, 1, 6),
    );
    profileRepository = DriftProfileRepository(database, localDay);
    exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
    exerciseWiki = AssetExerciseWikiRepository(library: exerciseData);
    workoutPlanRepository = DriftWorkoutPlanRepository(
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
    sleepRepository = DriftSleepRepository(database, localDay);
    hydrationRepository = DriftHydrationRepository(database, localDay);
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

  // Live shell Drift stream-query caches can block closing an in-memory DB in
  // fake-async tear-down; the test process releases the database instead.
  tearDown(() async {});

  Widget buildApp() {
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
      exerciseWiki: exerciseWiki,
      workoutPlanRepository: workoutPlanRepository,
      workoutSessionRepository: workoutSessionRepository,
      mealRepository: mealRepository,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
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

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enterVisible(
    WidgetTester tester,
    Finder finder,
    String text,
  ) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.enterText(finder, text);
    await tester.pump();
  }

  /// Drift writes can need real-async turns inside fake-async widget tests.
  Future<void> settleDrift(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> pickExercise(
    WidgetTester tester, {
    required String search,
    required String exerciseId,
  }) async {
    await tester.enterText(
      find.byKey(const ValueKey('workout.library.search')),
      search,
    );
    await tester.pumpAndSettle();
    final card = find.byKey(ValueKey('workout.exercise.$exerciseId'));
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
  }

  testWidgets('Home exposes Wave C sections, active goal, and insights/recap', (
    tester,
  ) async {
    localDay.instantUtc = DateTime.utc(2026, 12, 30, 12);
    localDay.localDate = LocalDate(2026, 12, 30);
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    await integrations.seedApprovedQuotes();
    final now = DateTime.utc(2026, 12, 30, 12);
    await database.batch((batch) {
      batch.insertAll(database.waterLogs, [
        for (final day in [28, 29, 30])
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
    await integrations.goalService.createGoal(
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

    await pumpShell(tester);

    expect(find.byKey(const Key('home-dashboard')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-recent-hub'));
    expect(find.byKey(const Key('home-economy-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-avatar-section'));
    expect(find.byKey(const Key('home-avatar-section')), findsOneWidget);
    expect(find.byKey(const Key('avatar-refresh')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-goals-section'));
    expect(find.byKey(const Key('home-goals-section')), findsOneWidget);
    expect(find.byKey(const Key('goals-module')), findsOneWidget);
    expect(find.byKey(const Key('goal-active-title')), findsOneWidget);
    expect(find.byKey(const Key('goal-progress-bar')), findsOneWidget);
    expect(
      (tester.widget<Text>(find.byKey(const Key('goal-active-title')))).data,
      'Hydration week',
    );
    await scrollHomeTo(tester, const Key('home-charts-section'));
    expect(find.byKey(const Key('home-charts-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-weekly-recap-section'));
    expect(find.byKey(const Key('home-weekly-recap-section')), findsOneWidget);
    expect(find.text('Weekly recap'), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-insights-section'));
    expect(find.byKey(const Key('home-insights-section')), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);

    // The goal editor is reachable from the production Home goals card.
    await scrollHomeTo(tester, const Key('goal-edit-button'), up: true);
    await tapVisible(tester, find.byKey(const Key('goal-edit-button')));
    expect(find.text('Goal definition'), findsOneWidget);
    expect(find.byKey(const Key('goal-save-button')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  test(
    'owner import earns D-50 rewards/streak while ordinary imported rows stay excluded',
    () async {
      await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));

      final document = OwnerJournalParser.parseBytes(
        syntheticOwnerJournalBytes(),
      );
      final report = await integrations.ownerJournalImporter.importDocument(
        document: document,
        effort: EffortTier.steady,
      );
      expect(report.sessionsCreated, 4);
      expect(report.rewardsAwarded, 4);
      expect(report.rewardsNotRecorded, 0);

      final balance = await integrations.economyRepository.readBalance();
      expect(balance.balance, 80);
      final scoreboard = await integrations.economyRepository.readScoreboard(
        today: LocalDate(2026, 1, 6),
      );
      expect(scoreboard.balance, 80);
      expect(scoreboard.currentWorkoutStreak, 3);
      expect(scoreboard.completedPracticeCount, 4);
      final entries = await integrations.economyRepository.readEntries();
      expect(entries, hasLength(4));
      expect(entries.map((entry) => entry.sourceEventId).toSet(), {
        'owner_import:inferred:2025-12-30',
        'owner_import:session:2026-01-04',
        'owner_import:session:2026-01-05',
        'owner_import:session:2026-01-06',
      });

      // Ordinary imported rows still cannot earn through the D-07 processors,
      // and weekly reconciliation cannot double-award the owner path.
      final importedSessionId = await workoutSessionRepository.recordSession(
        WorkoutSessionDraft(
          planId: null,
          kind: WorkoutKind.strength,
          localDate: LocalDate(2026, 1, 7),
          startedAtUtc: DateTime.utc(2026, 1, 7, 18),
          durationMin: 20,
          effortTier: EffortTier.hard,
          rpe: null,
          notes: 'Ordinary imported row',
          origin: RecordOrigin.imported,
        ),
      );
      await workoutSessionRepository.logSet(
        WorkoutSetDraft(
          workoutLogId: importedSessionId,
          blockItemId: null,
          roundIndex: null,
          exerciseId: 'Plank',
          setIndex: 0,
          localDate: LocalDate(2026, 1, 7),
          reps: 10,
          durationSeconds: null,
          load: const WorkoutLoad.none(),
          rpe: null,
          completedAtUtc: DateTime.utc(2026, 1, 7, 18),
          origin: RecordOrigin.imported,
        ),
      );
      final importedDetail = await workoutSessionRepository.readSession(
        importedSessionId,
      );
      final skipped = await integrations.economyService.processWorkoutSession(
        importedDetail!,
      );
      expect(skipped.skipped, isTrue);
      expect(
        (skipped as ZenRewardSkipped).reason,
        ZenRewardSkipReason.importedOrigin,
      );
      await integrations.economyService.reconcileCurrentWeek();
      final afterExclusion = await integrations.economyRepository.readEntries();
      expect(afterExclusion, hasLength(4));
      expect((await integrations.economyRepository.readBalance()).balance, 80);
    },
  );

  testWidgets('Profile settings opens owner import', (tester) async {
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    await pumpShell(tester);
    await selectTab(tester, 'Profile');
    await tapVisible(tester, find.byKey(const Key('open-profile-settings')));
    expect(find.text('Profile & settings'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('open-owner-import')));
    expect(find.text('Owner-authorized history import'), findsOneWidget);
    expect(find.byKey(const Key('owner-import-choose-file')), findsOneWidget);
    expect(find.byKey(const Key('owner-import-preview')), findsNothing);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets(
    'Training library filters by body image and shows the affected-muscle body map',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
      await integrations.seedApprovedQuotes();
      await pumpShell(tester);
      await selectTab(tester, 'Training');

      await tapVisible(tester, find.text('Library'));
      expect(
        find.byKey(const ValueKey('workout.library.muscle_search.open')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('workout.library.wiki_intro')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('workout.library.glossary')),
        findsOneWidget,
      );
      final beforeCount = tester
          .widget<Text>(
            find.byKey(const ValueKey('workout.library.result_count')),
          )
          .data!;
      expect(beforeCount, contains('897'));

      await tapVisible(
        tester,
        find.byKey(const ValueKey('workout.library.muscle_search.open')),
      );
      expect(
        find.byKey(const ValueKey('workout.muscle_search.sheet')),
        findsOneWidget,
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('workout.muscle.group.chest')),
      );
      expect(
        find.byKey(const ValueKey('workout.library.muscle_filter_chip')),
        findsOneWidget,
      );
      expect(find.textContaining('Muscle filter: Chest'), findsOneWidget);
      final afterCount = tester
          .widget<Text>(
            find.byKey(const ValueKey('workout.library.result_count')),
          )
          .data!;
      expect(afterCount, isNot(beforeCount));

      await tapVisible(
        tester,
        find.byKey(const ValueKey('workout.library.clear_muscle_filter')),
      );
      expect(
        find.byKey(const ValueKey('workout.library.muscle_filter_chip')),
        findsNothing,
      );

      await enterVisible(
        tester,
        find.byKey(const ValueKey('workout.library.search')),
        mappedExerciseSearch,
      );
      await tester.pumpAndSettle();
      final card = find.byKey(ValueKey('workout.exercise.$mappedExerciseId'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await settleDrift(tester);

      final bodyMap = find.byKey(const ValueKey('workout.detail.body_map'));
      await tester.ensureVisible(bodyMap);
      await tester.pumpAndSettle();
      expect(find.text('Affected muscle groups'), findsOneWidget);
      expect(find.text('Target'), findsOneWidget);
      expect(find.text('Supporting'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('workout.detail.wiki_section')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await disposeApp(tester);
    },
  );

  testWidgets(
    'Training builds a superset block and logs per-position round sets',
    (tester) async {
      await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
      await pumpShell(tester);
      await selectTab(tester, 'Training');

      await tapVisible(tester, find.byKey(const ValueKey('workout.plans.new')));
      expect(
        find.byKey(const ValueKey('workout.plan.add_exercise')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('workout.plan.add_superset')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('workout.plan.add_circuit')),
        findsOneWidget,
      );

      await enterVisible(
        tester,
        find.byKey(const ValueKey('workout.plan.name')),
        'Wave C superset day',
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('workout.plan.add_superset')),
      );
      await pickExercise(tester, search: 'leg press', exerciseId: 'Leg_Press');
      await tapVisible(
        tester,
        find.byKey(const ValueKey('workout.plan.add_position.0')),
      );
      await pickExercise(
        tester,
        search: 'barbell curl',
        exerciseId: 'Barbell_Curl',
      );
      await enterVisible(
        tester,
        find.byKey(const ValueKey('workout.plan.rounds.0')),
        '2',
      );
      await tapVisible(tester, find.byKey(const ValueKey('workout.plan.save')));
      await settleDrift(tester);

      late int planId;
      late int legItemId;
      await tester.runAsync(() async {
        final plans = await workoutPlanRepository.watchPlans().first;
        expect(plans, hasLength(1));
        planId = plans.single.id;
        final plan = await workoutPlanRepository.readPlan(planId);
        expect(plan, isNotNull);
        final block = plan!.blocks.single;
        expect(block.type, WorkoutBlockType.superset);
        expect(block.rounds, 2);
        expect(block.items.map((item) => item.exerciseId), [
          'Leg_Press',
          'Barbell_Curl',
        ]);
        legItemId = block.items.first.id;
      });

      await tapVisible(
        tester,
        find.byKey(ValueKey('workout.plan.start.$planId')),
      );
      await settleDrift(tester);
      expect(find.text('Superset'), findsAtLeastNWidgets(1));
      expect(find.text('Round 1'), findsAtLeastNWidgets(1));
      expect(find.text('Round 2'), findsAtLeastNWidgets(1));

      await tapVisible(
        tester,
        find.byKey(ValueKey('workout.session.log_planned.$legItemId.round.0')),
      );
      expect(find.byKey(const ValueKey('workout.set.round')), findsOneWidget);
      await enterVisible(
        tester,
        find.byKey(const ValueKey('workout.set.reps')),
        '10',
      );
      await tapVisible(tester, find.byKey(const ValueKey('workout.set.save')));
      await settleDrift(tester);

      await tester.runAsync(() async {
        final sessions = await workoutSessionRepository
            .watchSessions(
              dateRange: LocalDateRange(
                start: LocalDate(2026, 1, 1),
                end: LocalDate(2026, 1, 31),
              ),
            )
            .first;
        expect(sessions, hasLength(1));
        final detail = await workoutSessionRepository.readSession(
          sessions.single.id,
        );
        expect(detail, isNotNull);
        final set = detail!.sets.single;
        expect(set.blockItemId, legItemId);
        expect(set.roundIndex, 0);
        expect(set.reps, 10);
        expect(set.exerciseId, 'Leg_Press');
      });
      expect(tester.takeException(), isNull);
      await disposeApp(tester);
    },
  );
}
