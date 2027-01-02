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
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/usage_event_repository.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';

import 'support/home_section_test_support.dart';
import 'support/quote_test_support.dart';
import 'support/test_database.dart';
import 'support/reduced_motion_tests.dart';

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

  Future<void> disposeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  Widget buildApp({ValueChanged<String>? onTimeZoneChanged}) {
    return ZenMonkeyApp(
      profileRepository: profileRepository,
      usageEventRepository: usageRepository,
      profileReset: profileRepository,
      localDayService: localDay,
      onTimeZoneChanged: onTimeZoneChanged,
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

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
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

  Future<void> openProfileSettings(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('app-profile-avatar')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('open-profile-settings')));
    expect(find.text('Profile & settings'), findsOneWidget);
  }

  testWidgets(
    'first run shows onboarding with defaults, validates, and saves a profile',
    (tester) async {
      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();

      expect(find.text('A calm place to begin'), findsOneWidget);
      expect(find.textContaining('no password recovery'), findsOneWidget);
      expect(find.text('Create local profile'), findsOneWidget);
      final consentTile = tester.widget<SwitchListTile>(
        find.byKey(const Key('profile-usage-opt-in')),
      );
      expect(consentTile.value, isFalse);

      await tapVisible(tester, find.byKey(const Key('onboarding-submit')));
      expect(find.text('Enter a display name.'), findsOneWidget);
      expect(await profileRepository.readProfile(), isNull);

      await enterField(tester, const Key('profile-name'), 'River');
      await enterField(tester, const Key('profile-height'), '170');
      await enterField(tester, const Key('profile-sleep-min'), '7');
      await enterField(tester, const Key('profile-sleep-max'), '9');
      await enterField(tester, const Key('profile-water-target'), '8');
      await enterField(tester, const Key('profile-cup-ml'), '250');

      await tapVisible(tester, find.text('lb'));
      await tapVisible(tester, find.byKey(const Key('profile-usage-opt-in')));
      await tapVisible(tester, find.byKey(const Key('onboarding-submit')));

      // A newly created profile opens the one-shot first-use tutorial above
      // the shell; skipping it returns to the regular Home shell.
      expect(find.byKey(const Key('first-use-tutorial')), findsOneWidget);
      await tester.tap(find.byKey(const Key('first-use-tutorial-skip')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('zen-dock')), findsOneWidget);
      expect(find.text('Home'), findsWidgets);
      expect(find.text('A calm place to begin'), findsNothing);

      final profile = await profileRepository.readProfile();
      expect(profile, isNotNull);
      expect(profile!.name, 'River');
      expect(profile.weightUnit, WeightUnit.lb);
      expect(profile.heightCm, 170);
      expect(profile.sleepTargetMin, 420);
      expect(profile.sleepTargetMax, 540);
      expect(profile.waterTargetCups, 8);
      expect(profile.cupMl, 250);
      expect(profile.timeZone, 'local');
      expect(profile.usageEventsOptIn, isTrue);
      await disposeApp(tester);
    },
  );

  testWidgets('saved profile opens the shell and profile summary', (
    tester,
  ) async {
    await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('zen-dock')), findsOneWidget);
    expect(find.text('A calm place to begin'), findsNothing);
    expect(find.byKey(const Key('home-dashboard')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-recent-hub'));
    expect(find.byKey(const Key('home-economy-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-avatar-section'));
    expect(find.byKey(const Key('home-avatar-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-charts-section'));
    expect(find.byKey(const Key('home-charts-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-weekly-recap-section'));
    expect(find.byKey(const Key('home-weekly-recap-section')), findsOneWidget);
    await scrollHomeTo(tester, const Key('home-insights-section'));
    expect(find.byKey(const Key('home-insights-section')), findsOneWidget);

    await tester.tap(find.text('Training'));
    await tester.pumpAndSettle();
    expect(find.text('Plans'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Log'), findsOneWidget);
    expect(find.text('New plan'), findsOneWidget);

    await tester.tap(find.byKey(const Key('app-profile-avatar')));
    await tester.pumpAndSettle();
    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('River'), findsOneWidget);
    expect(find.text('170 cm'), findsOneWidget);
    expect(find.text('7 h – 9 h'), findsOneWidget);
    expect(find.text('8 cups'), findsOneWidget);
    expect(find.text('240 ml'), findsOneWidget);
    expect(find.text('UTC'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
    await disposeApp(tester);
  });

  testWidgets('settings edits fields and syncs the saved timezone', (
    tester,
  ) async {
    await profileRepository.saveProfile(testSettings());
    String? syncedTimeZone;

    await tester.pumpWidget(
      buildApp(onTimeZoneChanged: (timeZone) => syncedTimeZone = timeZone),
    );
    await tester.pumpAndSettle();
    await openProfileSettings(tester);

    await enterField(tester, const Key('profile-name'), 'Sky');
    await enterField(tester, const Key('profile-height'), '180');
    await enterField(tester, const Key('profile-sleep-min'), '8');
    await enterField(tester, const Key('profile-sleep-max'), '9');
    await enterField(tester, const Key('profile-water-target'), '10');
    await enterField(tester, const Key('profile-cup-ml'), '300');
    await tapVisible(tester, find.text('lb'));

    await tapVisible(tester, find.byKey(const Key('profile-timezone')));
    await tester.tap(find.text('UTC (fixed)').last);
    await tester.pumpAndSettle();

    await tapVisible(tester, find.byKey(const Key('profile-save-button')));

    expect(find.text('Profile & settings'), findsNothing);
    expect(find.text('Your profile'), findsOneWidget);
    expect(find.text('Sky'), findsOneWidget);
    expect(find.text('180 cm'), findsOneWidget);
    expect(find.text('8 h – 9 h'), findsOneWidget);
    expect(find.text('10 cups'), findsOneWidget);
    expect(find.text('300 ml'), findsOneWidget);
    expect(find.text('UTC'), findsOneWidget);
    expect(syncedTimeZone, 'UTC');

    final profile = await profileRepository.readProfile();
    expect(profile, isNotNull);
    expect(profile!.name, 'Sky');
    expect(profile.weightUnit, WeightUnit.lb);
    expect(profile.heightCm, 180);
    expect(profile.sleepTargetMin, 480);
    expect(profile.sleepTargetMax, 540);
    expect(profile.waterTargetCups, 10);
    expect(profile.cupMl, 300);
    expect(profile.timeZone, 'UTC');
    await disposeApp(tester);
  });

  testWidgets('settings validation blocks invalid fields', (tester) async {
    await profileRepository.saveProfile(testSettings());

    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();
    await openProfileSettings(tester);

    await enterField(tester, const Key('profile-name'), '');
    await enterField(tester, const Key('profile-water-target'), '-1');
    await enterField(tester, const Key('profile-cup-ml'), '0');
    await enterField(tester, const Key('profile-sleep-min'), '10');
    await enterField(tester, const Key('profile-sleep-max'), '8');
    await tapVisible(tester, find.byKey(const Key('profile-save-button')));

    expect(find.text('Enter a display name.'), findsOneWidget);
    expect(find.text('Enter 0 or more cups.'), findsOneWidget);
    expect(find.text('Cup volume must be above 0 ml.'), findsOneWidget);
    expect(find.text('Maximum must be at least the minimum.'), findsOneWidget);
    expect(find.text('Profile & settings'), findsOneWidget);

    final profile = await profileRepository.readProfile();
    expect(profile, isNotNull);
    expect(profile!.name, 'River');
    expect(profile.cupMl, 240);
    await disposeApp(tester);
  });

  testWidgets(
    'settings consent toggle writes through and purges local events',
    (tester) async {
      await profileRepository.saveProfile(testSettings());

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await openProfileSettings(tester);

      await tapVisible(tester, find.byKey(const Key('profile-usage-opt-in')));
      await tapVisible(tester, find.byKey(const Key('profile-save-button')));
      expect(await usageRepository.isOptInEnabled(), isTrue);
      expect(find.text('Your profile'), findsOneWidget);

      await tester.tap(find.text('Training'));
      await tester.pumpAndSettle();
      expect(await database.select(database.usageEvents).get(), isNotEmpty);

      await openProfileSettings(tester);
      await tapVisible(tester, find.byKey(const Key('profile-usage-opt-in')));
      await tapVisible(tester, find.byKey(const Key('profile-save-button')));
      expect(find.text('Your profile'), findsOneWidget);
      expect(await usageRepository.isOptInEnabled(), isFalse);
      expect(await database.select(database.usageEvents).get(), isEmpty);
      await disposeApp(tester);
    },
  );

  testWidgets(
    'reset requires confirmation and clears profile and usage context',
    (tester) async {
      await profileRepository.saveProfile(testSettings());
      await usageRepository.enableOptIn();
      final recorded = await usageRepository.recordScreenView(
        ScreenViewDraft(
          screenId: AppScreens.home,
          occurredAtUtc: DateTime.utc(2026, 12, 30, 10),
          localDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(recorded.status, UsageEventRecordStatus.recorded);

      await tester.pumpWidget(buildApp());
      await tester.pumpAndSettle();
      await openProfileSettings(tester);

      await tapVisible(tester, find.byKey(const Key('profile-reset-button')));
      expect(find.text('Clear local profile?'), findsOneWidget);
      await tapVisible(tester, find.byKey(const Key('cancel-reset-button')));
      expect(find.text('Profile & settings'), findsOneWidget);
      expect(await profileRepository.readProfile(), isNotNull);

      await tapVisible(tester, find.byKey(const Key('profile-reset-button')));
      await tapVisible(tester, find.byKey(const Key('confirm-reset-button')));

      expect(find.text('A calm place to begin'), findsOneWidget);
      expect(find.text('Profile & settings'), findsNothing);
      expect(await profileRepository.readProfile(), isNull);
      expect(await usageRepository.isOptInEnabled(), isFalse);
      expect(await database.select(database.usageEvents).get(), isEmpty);
      await disposeApp(tester);
    },
  );
}
