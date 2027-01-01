import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/analytics_source_repository.dart';
import 'package:zen_monkey/data/repositories/drift_analytics_source_repository.dart';
import 'package:zen_monkey/data/repositories/drift_avatar_state_repository.dart';
import 'package:zen_monkey/data/repositories/drift_economy_repository.dart';
import 'package:zen_monkey/data/repositories/drift_meal_repository.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_sleep_repository.dart';
import 'package:zen_monkey/data/repositories/drift_usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/drift_hydration_repository.dart';
import 'package:zen_monkey/data/repositories/economy_repository.dart';
import 'package:zen_monkey/data/repositories/goal_repository.dart';
import 'package:zen_monkey/data/repositories/hydration_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/sleep_repository.dart';
import 'package:zen_monkey/data/repositories/usage_event_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/data/repositories/zen_analytics_domain_outputs.dart';
import 'package:zen_monkey/app/app_screens.dart';

import 'avatar_test_support.dart';
import 'support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftProfileRepository profileRepository;
  late DriftMealRepository mealRepository;
  late DriftSleepRepository sleepRepository;
  late DriftHydrationRepository hydrationRepository;
  late DriftEconomyRepository economyRepository;
  late DriftUsageEventRepository usageRepository;
  late DriftAnalyticsSourceRepository source;

  setUp(() async {
    configureTestSqlite();
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 12),
      localDate: LocalDate(2026, 12, 30),
    );
    profileRepository = DriftProfileRepository(database, localDay);
    mealRepository = DriftMealRepository(database, localDay);
    sleepRepository = DriftSleepRepository(database, localDay);
    hydrationRepository = DriftHydrationRepository(database, localDay);
    economyRepository = DriftEconomyRepository(database);
    usageRepository = DriftUsageEventRepository(
      database,
      localDay,
      allowedScreenIds: AppScreens.allowed,
    );
    source = DriftAnalyticsSourceRepository(
      database,
      localDayService: localDay,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test(
    'maps schema v2 rows, origins, goals, ledger, profile and consent',
    () async {
      await profileRepository.saveProfile(testSettings(timeZone: 'UTC'));
      final range = LocalDateRange(
        start: LocalDate(2026, 12, 29),
        end: LocalDate(2026, 12, 30),
      );

      final mealId = await mealRepository.logMeal(
        MealLogDraft(
          mealType: 'Lunch',
          colors: {MealColor.red, MealColor.green, MealColor.whiteBrown},
          processingLevel: ProcessingLevel.whole,
          wholeFoodRatio: 0.8,
          fiberRichness: MealQualityRating.medium,
          proteinSourceQuality: ProteinSourceQuality.high,
          waterContent: MealQualityRating.low,
          notes: 'private note is not exposed',
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 12),
          origin: RecordOrigin.manual,
        ),
      );
      await mealRepository.logMeal(
        MealLogDraft(
          mealType: 'Imported',
          colors: {MealColor.red},
          processingLevel: null,
          wholeFoodRatio: null,
          fiberRichness: null,
          proteinSourceQuality: null,
          waterContent: null,
          notes: null,
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 13),
          origin: RecordOrigin.imported,
        ),
      );
      final sleepId = await sleepRepository.logSleep(
        SleepLogDraft(
          sleepStartUtc: DateTime.utc(2026, 12, 29, 23),
          sleepEndUtc: DateTime.utc(2026, 12, 30, 7),
          localNightDate: LocalDate(2026, 12, 30),
          durationMin: 480,
          qualityScore: 4,
          recoveryFeeling: 4,
          recoveryScore: 88,
          notes: 'private sleep note',
          occurredAtUtc: DateTime.utc(2026, 12, 30, 7),
          origin: RecordOrigin.manual,
        ),
      );
      await hydrationRepository.logWater(
        WaterLogDraft(
          cups: 2,
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
          origin: RecordOrigin.imported,
        ),
      );
      await economyRepository.appendEntry(
        ZenLedgerEntryDraft(
          kind: ZenTransactionKind.workout,
          amount: 20,
          sourceEventId: 'seed:workout:1',
          exerciseId: 'ex-1',
          exerciseName: 'Squat',
          effort: EffortTier.steady,
          note: null,
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 10),
        ),
      );
      await database
          .into(database.goals)
          .insert(
            GoalsCompanion.insert(
              goalType: 'habit',
              metricKey: const Value('M-SLP-01'),
              targetValue: const Value(5),
              period: const Value('week'),
              periodStart: const Value('2026-12-28'),
              periodEnd: const Value('2027-01-03'),
            ),
          );

      final profile = await source.readProfileSnapshot();
      expect(profile, isNotNull);
      expect(profile!.waterTargetCups, 8);
      expect(profile.sleepTargetMin, 420);
      expect(profile.timeZone, 'UTC');

      final meals = await source.readMeals(range: range);
      expect(meals, hasLength(2));
      final manualMeal = meals.firstWhere((meal) => meal.id == mealId);
      expect(manualMeal.colors, {
        MealColor.red,
        MealColor.green,
        MealColor.whiteBrown,
      });
      expect(manualMeal.processingLevel, ProcessingLevel.whole);
      expect(manualMeal.fiberRichness, MealQualityRating.medium);
      expect(manualMeal.origin, RecordOrigin.manual);
      expect(
        meals.where((meal) => meal.origin == RecordOrigin.imported),
        hasLength(1),
      );

      final sleep = await source.readSleepNights(range: range);
      expect(sleep, hasLength(1));
      expect(sleep.single.id, sleepId);
      expect(sleep.single.recoveryScore, 88);
      expect(sleep.single.recoveryFeeling, 4);

      final water = await source.readWaterLogs(range: range);
      expect(water, hasLength(1));
      expect(water.single.cups, 2);
      expect(water.single.origin, RecordOrigin.imported);

      final ledger = await source.readLedgerEntries(range: range);
      expect(ledger, hasLength(1));
      expect(ledger.single.kind, ZenTransactionKind.workout);
      expect(ledger.single.amount, 20);
      expect(ledger.single.effort, EffortTier.steady);

      final goals = await source.readGoalRows(activeOnly: true);
      expect(goals, hasLength(1));
      expect(goals.single.type, GoalType.habit);
      expect(goals.single.metricKey, 'M-SLP-01');
      expect(goals.single.periodStart, LocalDate(2026, 12, 28));

      expect(await source.readUsageContext(range: range), isEmpty);
      await usageRepository.enableOptIn();
      final recorded = await usageRepository.recordScreenView(
        ScreenViewDraft(
          screenId: AppScreens.home,
          occurredAtUtc: DateTime.utc(2026, 12, 30, 12),
          localDate: LocalDate(2026, 12, 30),
        ),
      );
      expect(recorded.status, UsageEventRecordStatus.recorded);
      final context = await source.readUsageContext(range: range);
      expect(context, hasLength(1));
      expect(context.single.screenId, AppScreens.home);

      final provenance = await source.resolveProvenance([
        AnalyticsSourceRef(type: AnalyticsRefType.meal, sourceId: mealId),
        AnalyticsSourceRef(type: AnalyticsRefType.sleep, sourceId: sleepId),
        AnalyticsSourceRef(type: AnalyticsRefType.usageEvent, sourceId: 999),
      ]);
      expect(provenance.records, hasLength(2));
      expect(provenance.missingRefs, hasLength(1));
      await usageRepository.disableAndPurge();
      expect(await source.readUsageContext(range: range), isEmpty);
    },
  );

  test(
    'domain outputs delegate approved economy and persisted avatar state',
    () async {
      final avatarRepository = DriftAvatarStateRepository(database);
      await avatarRepository.saveAvatarState(
        completeAvatarState().toRepositoryState(DateTime.utc(2026, 12, 30, 12)),
      );
      await economyRepository.appendEntry(
        ZenLedgerEntryDraft(
          kind: ZenTransactionKind.workout,
          amount: 30,
          sourceEventId: 'seed:workout:2',
          exerciseId: null,
          exerciseName: null,
          effort: EffortTier.hard,
          note: null,
          localDate: LocalDate(2026, 12, 30),
          occurredAtUtc: DateTime.utc(2026, 12, 30, 10),
        ),
      );
      final outputs = ZenAnalyticsDomainOutputs(
        economyRepository: economyRepository,
        avatarStateRepository: avatarRepository,
      );

      final balance = await outputs.readBalance(
        through: LocalDate(2026, 12, 30),
      );
      expect(balance, isNotNull);
      expect(balance!.balance, 30);
      final scoreboard = await outputs.readScoreboard(
        today: LocalDate(2026, 12, 30),
      );
      expect(scoreboard, isNotNull);
      expect(scoreboard!.currentWorkoutStreak, 1);

      final avatar = await outputs.readAvatarState(
        asOf: LocalDate(2026, 12, 30),
      );
      expect(avatar, isNotNull);
      expect(avatar!.zenStability.isKnown, isTrue);
      expect(avatar.stage, 4);
      expect(
        await outputs.readActiveGoal(today: LocalDate(2026, 12, 30)),
        isNull,
      );
      expect(await outputs.readExerciseMapping('ex-1'), isNull);
    },
  );

  test(
    'analytics workout-set rows expose automatic timing read-only',
    () async {
      await database
          .into(database.equipmentFamilies)
          .insert(
            EquipmentFamiliesCompanion.insert(
              id: 'free_weights',
              displayNameKey: 'equipment.family.free_weights',
            ),
          );
      await database
          .into(database.equipmentSubtypes)
          .insert(
            EquipmentSubtypesCompanion.insert(
              id: 'barbell',
              familyId: 'free_weights',
              displayNameKey: 'equipment.subtype.barbell',
            ),
          );
      await database
          .into(database.exerciseEntries)
          .insert(
            ExerciseEntriesCompanion.insert(
              id: 'Timing_Test_Exercise',
              sourceId: 'Timing_Test_Exercise',
              sourceName: 'Timing Test Exercise',
              sourceRef: 'test@local',
              canonicalNameKey: 'exercise.timing_test_exercise',
              exerciseClass: 'compound',
              trainingCategory: 'strength',
              movementPattern: 'horizontal_push',
              primaryEquipmentSubtypeId: 'barbell',
              summaryKey: 'wiki.exercise.timing_test_exercise.summary',
              techniqueSummaryKey:
                  'wiki.exercise.timing_test_exercise.technique',
              reviewState: 'reviewed',
              lastReviewed: const Value('2026-12-30'),
            ),
          );
      final sessionId = await database
          .into(database.workoutLogs)
          .insert(
            WorkoutLogsCompanion.insert(
              kind: 'strength',
              localDate: '2026-12-30',
            ),
          );
      final startedAt = DateTime.utc(2026, 12, 30, 9);
      final completedAt = DateTime.utc(2026, 12, 30, 9, 1);
      await database
          .into(database.workoutSetLogs)
          .insert(
            WorkoutSetLogsCompanion.insert(
              workoutLogId: sessionId,
              exerciseId: 'Timing_Test_Exercise',
              setIndex: 0,
              localDate: '2026-12-30',
              reps: const Value(10),
              completedAt: Value(completedAt),
              startedAt: Value(startedAt),
              activeSeconds: const Value(42),
            ),
          );
      await database
          .into(database.workoutSetLogs)
          .insert(
            WorkoutSetLogsCompanion.insert(
              workoutLogId: sessionId,
              exerciseId: 'Timing_Test_Exercise',
              setIndex: 1,
              localDate: '2026-12-30',
              reps: const Value(10),
              completedAt: Value(completedAt.add(const Duration(minutes: 2))),
              origin: const Value('imported'),
            ),
          );
      await database
          .into(database.workoutSetLogs)
          .insert(
            WorkoutSetLogsCompanion.insert(
              workoutLogId: sessionId,
              exerciseId: 'Timing_Test_Exercise',
              setIndex: 2,
              localDate: '2026-12-30',
              reps: const Value(10),
            ),
          );

      final range = LocalDateRange(
        start: LocalDate(2026, 12, 29),
        end: LocalDate(2026, 12, 30),
      );
      final completed = await source.readWorkoutSets(range: range);
      expect(completed, hasLength(2));
      final timed = completed.singleWhere((row) => row.setIndex == 0);
      expect(timed.startedAtUtc, startedAt);
      expect(timed.activeSeconds, 42);
      expect(timed.completedAtUtc, completedAt);
      final legacy = completed.singleWhere((row) => row.setIndex == 1);
      expect(legacy.startedAtUtc, isNull);
      expect(legacy.activeSeconds, isNull);
      expect(legacy.origin, RecordOrigin.imported);

      final withIncomplete = await source.readWorkoutSets(
        range: range,
        includeIncomplete: true,
      );
      expect(withIncomplete, hasLength(3));
      final incomplete = withIncomplete.singleWhere((row) => row.setIndex == 2);
      expect(incomplete.completedAtUtc, isNull);
      expect(incomplete.startedAtUtc, isNull);
      expect(incomplete.activeSeconds, isNull);
    },
  );
}
