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
import 'features/feedback/feedback_service.dart';
import 'features/feedback/feedback_settings.dart';
import 'features/feedback/zen_sound_service.dart';
import 'features/notifications/daily_wisdom_notification_service.dart';
import 'features/notifications/daily_wisdom_notification_settings.dart';
import 'features/notifications/daily_wisdom_scheduler.dart';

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
  // assets. It never makes network calls; P5.2 seeds the accepted wiki tables
  // locally below so they are available for production/DB reads.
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

  // F-020 local feedback preferences: haptics on, sounds off by default.
  // Loading before runApp avoids a first-frame settings flash; a load failure
  // keeps the safe defaults and never blocks startup.
  final feedbackService = FeedbackService(
    store: const SharedPreferencesFeedbackSettingsStore(),
    platform: const SystemFeedbackPlatform(),
  );
  await feedbackService.load();

  // T6 local-only interaction sounds. The handler is attached so save
  // confirmations use the bundled data-add sound instead of the OS click; the
  // service remains silent unless the user enables Sounds (off by default) and
  // the native channel also honors Android silent mode and media volume.
  final interactionSounds = ZenSoundService(
    feedback: feedbackService,
    platform: const ChannelZenSoundPlatform(),
  );
  feedbackService.attachInteractionSounds(interactionSounds);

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

  // F-022 opt-in local daily-wisdom reminders. Off by default; construction and
  // startup are non-blocking. The service loads its preference and refreshes
  // the 60-day schedule only after the first frame (see ZenMonkeyApp).
  final dailyWisdomNotifications = DailyWisdomNotificationService(
    store: const SharedPreferencesDailyWisdomNotificationSettingsStore(),
    scheduler: FlutterLocalNotificationsScheduler(),
    timeZoneProvider: const FlutterLocalTimeZoneProvider(),
    quoteRepository: integrations.quoteRepository,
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

  // P5.2 production seed of the accepted P1.12 wiki tables. The fast path is
  // count-based; a full seed happens only when the accepted counts are absent
  // or partial. Failure leaves the asset-backed wiki UI working.
  try {
    await integrations.seedApprovedWiki();
  } catch (_) {
    // The asset-backed wiki remains available until a valid seed completes.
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
      feedbackService: feedbackService,
      dailyWisdomNotifications: dailyWisdomNotifications,
      soundHandler: interactionSounds,
      showLaunchReveal: true,
    ),
  );
}
