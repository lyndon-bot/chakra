import 'package:flutter/material.dart';

import 'app/app_screens.dart';
import 'app/zen_monkey_app.dart';
import 'app/zen_monkey_integrations.dart';
import 'data/app_database.dart';
import 'data/repositories/asset_exercise_data_source.dart';
import 'data/repositories/asset_exercise_wiki_repository.dart';
import 'data/repositories/device_local_day_service.dart';
import 'data/repositories/drift_hydration_repository.dart';
import 'data/repositories/drift_meal_repository.dart';
import 'data/repositories/drift_profile_repository.dart';
import 'data/repositories/drift_sleep_repository.dart';
import 'data/repositories/drift_usage_event_repository.dart';
import 'data/repositories/drift_workout_plan_repository.dart';
import 'data/repositories/drift_workout_session_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final database = AppDatabase.open();
  final localDayService = DeviceLocalDayService();
  final profileRepository = DriftProfileRepository(database, localDayService);
  final usageEventRepository = DriftUsageEventRepository(
    database,
    localDayService,
    allowedScreenIds: AppScreens.allowed,
  );

  // One shared approved reference source for the workout library, taxonomy,
  // and structural exercise seeding used by the plan/session repositories.
  final exerciseData = AssetExerciseDataSource();
  // Local-only P2.12 exercise/muscle/term wiki read adapter over accepted
  // assets. It never seeds production wiki tables or makes network calls.
  final exerciseWiki = AssetExerciseWikiRepository(library: exerciseData);
  final workoutPlanRepository = DriftWorkoutPlanRepository(
    database,
    localDayService: localDayService,
    exerciseReferences: exerciseData,
  );
  final workoutSessionRepository = DriftWorkoutSessionRepository(
    database,
    localDayService: localDayService,
    exerciseReferences: exerciseData,
  );
  final mealRepository = DriftMealRepository(database, localDayService);
  final sleepRepository = DriftSleepRepository(database, localDayService);
  final hydrationRepository = DriftHydrationRepository(
    database,
    localDayService,
  );

  final integrations = ZenMonkeyIntegrations(
    database: database,
    localDayService: localDayService,
    profileRepository: profileRepository,
    workoutPlanRepository: workoutPlanRepository,
    workoutSessionRepository: workoutSessionRepository,
    mealRepository: mealRepository,
    sleepRepository: sleepRepository,
    hydrationRepository: hydrationRepository,
    exerciseTaxonomy: exerciseData,
    exerciseReferenceCatalog: exerciseData,
  );

  // Explicit local seeding of the accepted P1.8 quote library. This validates
  // the whole approved asset before writing and never seeds a profile or
  // starter history. If the local asset cannot be seeded, the app still opens
  // and the Zen Awakening view shows its honest local empty/error state.
  try {
    await integrations.seedApprovedQuotes();
  } catch (_) {
    // Local quote cards remain unavailable until a valid approved seed exists.
  }

  runApp(
    ZenMonkeyApp(
      profileRepository: profileRepository,
      usageEventRepository: usageEventRepository,
      profileReset: profileRepository,
      localDayService: localDayService,
      onTimeZoneChanged: (timeZone) => localDayService.timeZone = timeZone,
      exerciseLibrary: exerciseData,
      exerciseTaxonomy: exerciseData,
      exerciseWiki: exerciseWiki,
      workoutPlanRepository: workoutPlanRepository,
      workoutSessionRepository: workoutSessionRepository,
      mealRepository: mealRepository,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
      integrations: integrations,
    ),
  );
}
