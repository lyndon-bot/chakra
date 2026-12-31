import 'package:flutter/material.dart';

import 'app/app_screens.dart';
import 'app/zen_monkey_app.dart';
import 'data/app_database.dart';
import 'data/repositories/asset_exercise_data_source.dart';
import 'data/repositories/device_local_day_service.dart';
import 'data/repositories/drift_hydration_repository.dart';
import 'data/repositories/drift_meal_repository.dart';
import 'data/repositories/drift_profile_repository.dart';
import 'data/repositories/drift_sleep_repository.dart';
import 'data/repositories/drift_usage_event_repository.dart';
import 'data/repositories/drift_workout_plan_repository.dart';
import 'data/repositories/drift_workout_session_repository.dart';

void main() {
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

  runApp(
    ZenMonkeyApp(
      profileRepository: profileRepository,
      usageEventRepository: usageEventRepository,
      profileReset: profileRepository,
      localDayService: localDayService,
      onTimeZoneChanged: (timeZone) => localDayService.timeZone = timeZone,
      exerciseLibrary: exerciseData,
      exerciseTaxonomy: exerciseData,
      workoutPlanRepository: workoutPlanRepository,
      workoutSessionRepository: workoutSessionRepository,
      mealRepository: mealRepository,
      sleepRepository: sleepRepository,
      hydrationRepository: hydrationRepository,
    ),
  );
}
