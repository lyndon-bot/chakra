import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:zen_monkey/data/repositories/hydration_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/sleep_repository.dart';
import 'package:zen_monkey/data/repositories/workout_plan_repository.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';

import 'support/home_section_test_support.dart';
import 'support/quote_test_support.dart';
import 'support/test_database.dart';
import 'support/reduced_motion_tests.dart';

/// Integration coverage for the combined P2.0 shell + P2.1/P2.2/P2.3 modules.
void main() {
  useReducedMotionInTests();
  late ApprovedExerciseCatalogData catalogData;
  late WorkoutVocabulary workoutVocabulary;
  late TaxonomyCatalog workoutCatalog;
  late ApprovedQuoteLibrary quoteLibrary;

  setUpAll(() async {
    configureTestSqlite();
    final loader = AssetExerciseDataSource();
    catalogData = await loader.load();
    workoutVocabulary = await WorkoutVocabulary.load();
    workoutCatalog = await loader.readCatalog(locale: kDefaultLocale);
    quoteLibrary = loadAcceptedQuoteLibrary();
  });

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftProfileRepository profileRepository;
  late DriftUsageEventRepository usageRepository;
  late AssetExerciseDataSource exerciseData;
  late DriftWorkoutPlanRepository workoutPlanRepository;
  late DriftWorkoutSessionRepository workoutSessionRepository;
  late DriftMealRepository mealRepository;
  late DriftSleepRepository sleepRepository;
  late DriftHydrationRepository hydrationRepository;
  late ZenMonkeyIntegrations integrations;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 12),
      localDate: LocalDate(2026, 12, 30),
    );
    profileRepository = DriftProfileRepository(database, localDay);
    usageRepository = DriftUsageEventRepository(
      database,
      localDay,
      allowedScreenIds: AppScreens.allowed,
    );
    exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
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

  tearDown(() async {
    // The in-memory Drift database has active stream-query caches owned by
    // the live widget shell until the test tree is disposed; closing it from
    // this fake-async tear-down can wait forever, so the test process releases
    // it instead (production always keeps one long-lived app database).
  });

  Widget buildApp() {
    return ZenMonkeyApp(
      profileRepository: profileRepository,
      usageEventRepository: usageRepository,
      profileReset: profileRepository,
      localDayService: localDay,
      exerciseLibrary: exerciseData,
      exerciseTaxonomy: exerciseData,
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
    await tester.pump(const Duration(milliseconds: 10));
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

  Future<void> tapKey(WidgetTester tester, Key key) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enterField(WidgetTester tester, Key key, String value) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.enterText(finder, value);
    await tester.pump();
  }

  testWidgets('shell navigates to all Phase 2 module pages', (tester) async {
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    await pumpShell(tester);

    expect(find.byKey(const Key('zen-dock')), findsOneWidget);
    expect(find.byKey(const Key('home-dashboard')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-recent-hub'));
    expect(find.byKey(const Key('home-economy-section')), findsOneWidget);
    expect(find.byKey(const Key('home-avatar-section')), findsNothing);
    await scrollHomeTo(tester, const Key('home-avatar-section'));
    expect(find.byKey(const Key('home-avatar-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-charts-section'));
    expect(find.byKey(const Key('home-charts-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-weekly-recap-section'));
    expect(find.byKey(const Key('home-weekly-recap-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-insights-section'));
    expect(find.byKey(const Key('home-insights-section')), findsOneWidget);
    for (final label in ['Home', 'Training', 'Nutrition', 'Wellbeing']) {
      expect(
        find.descendant(
          of: find.byKey(const Key('zen-dock')),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
    expect(find.byKey(const Key('app-profile-avatar')), findsOneWidget);

    await selectTab(tester, 'Training');
    expect(find.text('New plan'), findsOneWidget);
    expect(find.text('Plans'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Log'), findsOneWidget);
    expect(
      find.text(
        'No plans yet. Create a plan with straight sets, a superset, or a circuit.',
      ),
      findsOneWidget,
    );

    await selectTab(tester, 'Nutrition');
    expect(find.text('Meal colors'), findsOneWidget);
    expect(find.byKey(const Key('add-meal-button')), findsOneWidget);
    expect(find.byKey(const Key('daily-summary-empty')), findsOneWidget);
    expect(find.byKey(const Key('empty-meals-card')), findsOneWidget);

    await selectTab(tester, 'Wellbeing');
    expect(find.byKey(const Key('sleep-water-module')), findsOneWidget);
    expect(find.text('Sleep & water'), findsOneWidget);
    expect(find.byKey(const Key('sleep-add-button')), findsOneWidget);
    expect(find.text('No sleep logged yet'), findsOneWidget);
    expect(find.byKey(const Key('water-add-cup')), findsOneWidget);
    expect(find.text('0 of 8 cups'), findsOneWidget);
    expect(find.text('Daily target: 8 cups'), findsOneWidget);

    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('shell modules read seeded rows and write through repositories', (
    tester,
  ) async {
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));

    final planId = await workoutPlanRepository.savePlan(
      const WorkoutPlanDraft(
        name: 'Seeded Push Day',
        dayOfWeek: null,
        targetFrequencyPerWeek: 3,
        targetMuscleGroupIds: {'chest'},
        notes: null,
        active: true,
        blocks: [],
      ),
    );
    expect(planId, greaterThan(0));

    await mealRepository.logMeal(
      MealLogDraft(
        mealType: 'Seeded lunch',
        colors: {MealColor.red, MealColor.green},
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
    await sleepRepository.logSleep(
      SleepLogDraft(
        sleepStartUtc: DateTime.utc(2026, 12, 29, 23),
        sleepEndUtc: DateTime.utc(2026, 12, 30, 7),
        localNightDate: LocalDate(2026, 12, 30),
        durationMin: 480,
        qualityScore: 4,
        recoveryFeeling: 4,
        recoveryScore: null,
        notes: 'Seeded sleep',
        occurredAtUtc: DateTime.utc(2026, 12, 30, 7),
        origin: RecordOrigin.manual,
      ),
    );
    await hydrationRepository.logWater(
      WaterLogDraft(
        cups: 2,
        localDate: LocalDate(2026, 12, 30),
        occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
        origin: RecordOrigin.manual,
      ),
    );

    await pumpShell(tester);

    await selectTab(tester, 'Training');
    expect(find.text('Seeded Push Day'), findsOneWidget);

    await selectTab(tester, 'Nutrition');
    expect(find.text('Seeded lunch'), findsOneWidget);
    expect(find.text('2.0 colors / meal'), findsOneWidget);

    // The Nutrition tab writes through the injected Drift repository.
    await tapKey(tester, const Key('add-meal-button'));
    await tapKey(tester, const Key('save-meal-button'));
    final meals = await tester.runAsync(
      () => database.select(database.mealLogs).get(),
    );
    expect(meals, hasLength(2));

    await selectTab(tester, 'Wellbeing');
    expect(find.text('Recovery score: 88.0 / 100'), findsOneWidget);
    expect(find.textContaining('Seeded sleep'), findsOneWidget);
    expect(find.text('2 of 8 cups'), findsOneWidget);

    // One-tap hydration writes through the shared local-day/repositories.
    await tapKey(tester, const Key('water-add-cup'));
    expect(find.text('3 of 8 cups'), findsOneWidget);
    final waterDay = await tester.runAsync(
      () => hydrationRepository.watchDay(LocalDate(2026, 12, 30)).first,
    );
    expect(waterDay, isNotNull);
    expect(waterDay!.totalCups, 3);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('profile settings update shared targets shown in Wellbeing', (
    tester,
  ) async {
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    await pumpShell(tester);

    await selectTab(tester, 'Wellbeing');
    expect(find.text('7 h – 9 h'), findsOneWidget);
    expect(find.text('Daily target: 8 cups'), findsOneWidget);
    expect(find.text('Cup size: 240 ml'), findsOneWidget);

    await selectTab(tester, 'Profile');
    await tapKey(tester, const Key('open-profile-settings'));
    expect(find.text('Profile & settings'), findsOneWidget);

    await enterField(tester, const Key('profile-sleep-min'), '8');
    await enterField(tester, const Key('profile-sleep-max'), '9');
    await enterField(tester, const Key('profile-water-target'), '10');
    await enterField(tester, const Key('profile-cup-ml'), '300');
    await tapKey(tester, const Key('profile-save-button'));

    expect(find.text('Profile & settings'), findsNothing);
    final profile = await profileRepository.readProfile();
    expect(profile, isNotNull);
    expect(profile!.sleepTargetMin, 480);
    expect(profile.sleepTargetMax, 540);
    expect(profile.waterTargetCups, 10);
    expect(profile.cupMl, 300);

    await selectTab(tester, 'Wellbeing');
    expect(find.text('8 h – 9 h'), findsOneWidget);
    expect(find.text('Daily target: 10 cups'), findsOneWidget);
    expect(find.text('Cup size: 300 ml'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('quick-log sheet adds water from a primary surface', (
    tester,
  ) async {
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    await pumpShell(tester);

    await tester.tap(find.byKey(const Key('zen-quick-log')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quick-log-sheet')), findsOneWidget);
    expect(find.byKey(const Key('quick-log-workout')), findsOneWidget);
    expect(find.byKey(const Key('quick-log-meal')), findsOneWidget);
    expect(find.byKey(const Key('quick-log-water')), findsOneWidget);

    await tester.tap(find.byKey(const Key('quick-log-water')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quick-log-sheet')), findsNothing);
    final waterDay = await tester.runAsync(
      () => hydrationRepository.watchDay(LocalDate(2026, 12, 30)).first,
    );
    expect(waterDay, isNotNull);
    expect(waterDay!.totalCups, 1);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('Home shared exercise room button opens the shared room', (
    tester,
  ) async {
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    await pumpShell(tester);

    await tapKey(tester, const ValueKey('home.quick.shared-room'));
    expect(find.byKey(const ValueKey('shared.page')), findsOneWidget);
    expect(find.text('Work out together'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });

  testWidgets('Home recent logs lazy-load, show five, and open the full log', (
    tester,
  ) async {
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
    for (var hour = 1; hour <= 6; hour++) {
      await hydrationRepository.logWater(
        WaterLogDraft(
          cups: 1,
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, hour),
          origin: RecordOrigin.manual,
        ),
      );
    }

    await pumpShell(tester);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(const Key('home-recent-hub')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-recent-hub'));
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('home-recent-hub')),
        matching: find.text('Logs'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    for (var i = 0; i < 12 && find.text('Water').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
    }
    expect(find.byKey(const Key('home-logs-section')), findsOneWidget);
    expect(find.text('Water'), findsNWidgets(5));
    expect(find.text('Showing 5 of 6 local logs'), findsOneWidget);
    expect(find.byKey(const Key('home-open-logs')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('home-open-logs')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-open-logs')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 12 && find.text('Water').evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
    }
    expect(find.text('Recent logs'), findsOneWidget);
    expect(find.text('Last 30 days · 6 logs'), findsOneWidget);
    expect(find.text('Water'), findsNWidgets(6));
    expect(tester.takeException(), isNull);
    await disposeApp(tester);
  });
}
