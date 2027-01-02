import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/app/app_screens.dart';
import 'package:zen_monkey/app/zen_monkey_app.dart';
import 'package:zen_monkey/app/zen_monkey_integrations.dart';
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
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';

import 'support/quote_test_support.dart';
import 'support/test_database.dart' show testSettings;
import 'support/workout_test_support.dart';
import 'support/reduced_motion_tests.dart';

/// Verifies the production shell's Home "Start workout" remains a one-tap
/// plan-less focus session and never detours through the F-026 planner.
void main() {
  useReducedMotionInTests();
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(configureTestSqlite);

  late ApprovedExerciseCatalogData catalogData;
  late TaxonomyCatalog catalog;
  late WorkoutVocabulary vocabulary;
  late ApprovedQuoteLibrary quoteLibrary;

  setUpAll(() async {
    final loader = AssetExerciseDataSource();
    catalogData = await loader.load();
    catalog = await loader.readCatalog(locale: 'en');
    vocabulary = await WorkoutVocabulary.load();
    quoteLibrary = loadAcceptedQuoteLibrary();
  });

  testWidgets(
    'Home Start workout opens the focus session directly, not the planner',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final db = openMemoryDatabase();
      final localDay = FixedLocalDayService(
        nowUtc: DateTime.utc(2026, 1, 6, 12),
        localDate: LocalDate(2026, 1, 6),
      );
      final dataSource = AssetExerciseDataSource(preloadedData: catalogData);
      final profileRepository = DriftProfileRepository(db, localDay);
      await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
      final planRepository = DriftWorkoutPlanRepository(
        db,
        localDayService: localDay,
        exerciseReferences: dataSource,
      );
      final sessionRepository = DriftWorkoutSessionRepository(
        db,
        localDayService: localDay,
        exerciseReferences: dataSource,
      );
      final mealRepository = DriftMealRepository(db, localDay);
      final sleepRepository = DriftSleepRepository(db, localDay);
      final hydrationRepository = DriftHydrationRepository(db, localDay);
      final integrations = ZenMonkeyIntegrations(
        database: db,
        localDayService: localDay,
        profileRepository: profileRepository,
        workoutPlanRepository: planRepository,
        workoutSessionRepository: sessionRepository,
        mealRepository: mealRepository,
        sleepRepository: sleepRepository,
        hydrationRepository: hydrationRepository,
        exerciseTaxonomy: dataSource,
        exerciseReferenceCatalog: dataSource,
        quoteLibrarySource: StaticQuoteLibrarySource(quoteLibrary),
      );

      await tester.pumpWidget(
        ZenMonkeyApp(
          profileRepository: profileRepository,
          usageEventRepository: DriftUsageEventRepository(
            db,
            localDay,
            allowedScreenIds: AppScreens.allowed,
          ),
          profileReset: profileRepository,
          localDayService: localDay,
          exerciseLibrary: dataSource,
          exerciseTaxonomy: dataSource,
          exerciseWiki: AssetExerciseWikiRepository(library: dataSource),
          workoutPlanRepository: planRepository,
          workoutSessionRepository: sessionRepository,
          mealRepository: mealRepository,
          sleepRepository: sleepRepository,
          hydrationRepository: hydrationRepository,
          integrations: integrations,
          workoutVocabulary: vocabulary,
          workoutCatalog: catalog,
        ),
      );
      await tester.pumpAndSettle();

      final start = find.byKey(const ValueKey('home.quick.start'));
      expect(start, findsOneWidget);
      await tester.tap(start);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('workout.mode.page')), findsOneWidget);
      expect(find.byKey(const ValueKey('workout.quick.sheet')), findsNothing);
      expect(
        find.byKey(const ValueKey('workout.session.quick_list')),
        findsNothing,
      );
      final sessions = await tester.runAsync(
        () => sessionRepository
            .watchSessions(
              dateRange: LocalDateRange(
                start: LocalDate(2026, 1, 1),
                end: LocalDate(2026, 1, 6),
              ),
            )
            .first,
      );
      expect(sessions, hasLength(1));
      expect(sessions!.single.planId, isNull);
      // Let the completed session query release its Drift stream before the
      // next watch query starts.
      await tester.pump();
      final plans = await tester.runAsync(
        () => planRepository.watchPlans().first,
      );
      expect(plans, isEmpty);
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('workout.session.discard')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Discard'));
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 100));
    },
  );
}
