import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' as db;
import 'package:zen_monkey/data/repositories/drift_economy_repository.dart';
import 'package:zen_monkey/data/repositories/drift_hydration_repository.dart';
import 'package:zen_monkey/data/repositories/drift_meal_repository.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/drift_sleep_repository.dart';
import 'package:zen_monkey/data/repositories/economy_repository.dart';
import 'package:zen_monkey/data/repositories/hydration_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/sleep_repository.dart';
import 'package:zen_monkey/data/repositories/workout_session_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/economy/zen_coin_rules.dart';
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';

import 'support/economy_test_support.dart';
import 'support/test_database.dart';

List<WorkoutSessionDetail> _coverageWeekDetails(
  FakeExerciseTaxonomyRepository taxonomy, {
  int groups = 24,
  bool group24Supporting = false,
  RecordOrigin origin = RecordOrigin.manual,
  RecordOrigin setOrigin = RecordOrigin.manual,
  LocalDate? weekStart,
}) {
  final details = <WorkoutSessionDetail>[];
  final start = weekStart ?? LocalDate(2026, 12, 28);
  final dates = [
    start,
    LocalDate(start.year, start.month, start.day + 1),
    LocalDate(start.year, start.month, start.day + 2),
  ];
  var group = 0;
  for (var day = 0; day < 3; day++) {
    final sessionId = day + 1;
    final date = dates[day];
    final sets = <WorkoutSet>[];
    for (var index = 0; index < 8 && group < groups; index++) {
      group++;
      final exerciseId = 'ex_$group';
      final groupId = 'group_$group';
      if (group == 24 && group24Supporting) {
        taxonomy.mappings[exerciseId] = fakeExerciseMapping(
          exerciseId,
          supportingGroupIds: [groupId],
        );
      } else {
        taxonomy.mappings[exerciseId] = fakeExerciseMapping(
          exerciseId,
          targetGroupIds: [groupId],
        );
      }
      sets.add(
        economySet(
          id: day * 100 + index + 1,
          sessionId: sessionId,
          exerciseId: exerciseId,
          localDate: date,
          completedAtUtc: DateTime.utc(
            date.year,
            date.month,
            date.day,
            17,
            index,
          ),
          origin: setOrigin,
        ),
      );
    }
    details.add(
      economyDetail(
        session: economySession(id: sessionId, localDate: date, origin: origin),
        sets: sets,
      ),
    );
  }
  return details;
}

WorkoutSessionDetail _singleSession(
  int id,
  LocalDate date, {
  EffortTier? effortTier = EffortTier.steady,
  RecordOrigin origin = RecordOrigin.manual,
  bool completed = true,
  RecordOrigin setOrigin = RecordOrigin.manual,
  String exerciseId = 'Leg_Press',
  DateTime? completedAtUtc,
}) {
  return economyDetail(
    session: economySession(
      id: id,
      localDate: date,
      effortTier: effortTier,
      origin: origin,
    ),
    sets: [
      economySet(
        id: id * 10,
        sessionId: id,
        exerciseId: exerciseId,
        localDate: date,
        completed: completed,
        completedAtUtc: completedAtUtc,
        origin: setOrigin,
      ),
    ],
  );
}

Future<void> _seedCoins(ZenEconomyService service, int count) async {
  for (var index = 0; index < count; index++) {
    final outcome = await service.recordWorkoutCompletion(
      sourceEventId: 'seed:$index',
      effort: EffortTier.hard,
      localDate: LocalDate(2026, 12, 30),
      occurredAtUtc: DateTime.utc(2026, 12, 30, 18),
    );
    expect(outcome.awarded, isTrue);
  }
}

void main() {
  setUpAll(configureTestSqlite);

  late db.AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftEconomyRepository economy;
  late DriftMealRepository meals;
  late DriftSleepRepository sleep;
  late DriftHydrationRepository hydration;
  late DriftProfileRepository profiles;
  late FakeWorkoutSessionRepository workouts;
  late FakeExerciseTaxonomyRepository taxonomy;
  late ZenEconomyService service;

  setUp(() {
    database = memoryDatabase();
    localDay = FixedLocalDayService(
      instantUtc: DateTime.utc(2026, 12, 30, 18),
      localDate: LocalDate(2026, 12, 30),
    );
    economy = DriftEconomyRepository(database);
    meals = DriftMealRepository(database, localDay);
    sleep = DriftSleepRepository(database, localDay);
    hydration = DriftHydrationRepository(database, localDay);
    profiles = DriftProfileRepository(database, localDay);
    workouts = FakeWorkoutSessionRepository();
    taxonomy = FakeExerciseTaxonomyRepository(
      catalog: fakeTaxonomyCatalog(),
      mappings: {},
    );
    service = ZenEconomyService(
      economyRepository: economy,
      localDayService: localDay,
      profileRepository: profiles,
      workoutSessionRepository: workouts,
      mealRepository: meals,
      sleepRepository: sleep,
      hydrationRepository: hydration,
      exerciseTaxonomyRepository: taxonomy,
    );
  });

  tearDown(() async {
    await database.close();
  });

  test('direct workout completions use 10/20/30 and are idempotent', () async {
    final date = LocalDate(2026, 12, 30);
    final light = await service.recordWorkoutCompletion(
      sourceEventId: 'practice:1',
      effort: EffortTier.light,
      localDate: date,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
      exerciseId: 'Leg_Press',
      exerciseName: 'Leg Press',
    );
    final steady = await service.recordWorkoutCompletion(
      sourceEventId: 'practice:2',
      effort: EffortTier.steady,
      localDate: date,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 10),
    );
    final hard = await service.recordWorkoutCompletion(
      sourceEventId: 'practice:3',
      effort: EffortTier.hard,
      localDate: date,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 11),
    );
    expect(light.entry!.amount, 10);
    expect(steady.entry!.amount, 20);
    expect(hard.entry!.amount, 30);
    expect(light.entry!.kind, ZenTransactionKind.workout);
    expect(light.entry!.effort, EffortTier.light);
    expect(light.entry!.exerciseName, 'Leg Press');

    final duplicate = await service.recordWorkoutCompletion(
      sourceEventId: 'practice:2',
      effort: EffortTier.hard,
      localDate: date,
      occurredAtUtc: DateTime.utc(2026, 12, 31, 10),
    );
    expect(duplicate.alreadyRecorded, isTrue);
    expect(duplicate.entry!.amount, 20);
    expect(await economy.readEntries(), hasLength(3));
    expect((await economy.readBalance()).balance, 60);
  });

  test(
    'workout session source rewards once and excludes incomplete/imported',
    () async {
      final date = LocalDate(2026, 12, 30);
      final completedAt = DateTime.utc(2026, 12, 30, 17, 30);
      final detail = _singleSession(1, date, completedAtUtc: completedAt);
      final awarded = await service.processWorkoutSession(detail);
      expect(awarded.awarded, isTrue);
      final entry = awarded.entry!;
      expect(entry.kind, ZenTransactionKind.workout);
      expect(entry.amount, 20);
      expect(entry.sourceEventId, 'workout_session:1');
      expect(entry.effort, EffortTier.steady);
      expect(entry.exerciseId, 'Leg_Press');
      expect(entry.createdAtUtc, completedAt);
      expect(entry.localDate, date);

      final duplicate = await service.processWorkoutSession(detail);
      expect(duplicate.alreadyRecorded, isTrue);
      expect(await economy.readEntries(), hasLength(1));

      final incomplete = await service.processWorkoutSession(
        _singleSession(2, date, completed: false),
      );
      expect(incomplete.skipped, isTrue);
      expect(
        (incomplete as ZenRewardSkipped).reason,
        ZenRewardSkipReason.notCompletedWorkout,
      );

      final noEffort = await service.processWorkoutSession(
        _singleSession(3, date, effortTier: null),
      );
      expect(
        (noEffort as ZenRewardSkipped).reason,
        ZenRewardSkipReason.missingEffortTier,
      );

      final imported = await service.processWorkoutSession(
        _singleSession(4, date, origin: RecordOrigin.imported),
      );
      expect(
        (imported as ZenRewardSkipped).reason,
        ZenRewardSkipReason.importedOrigin,
      );

      final importedSet = await service.processWorkoutSession(
        _singleSession(5, date, setOrigin: RecordOrigin.imported),
      );
      expect(
        (importedSet as ZenRewardSkipped).reason,
        ZenRewardSkipReason.notCompletedWorkout,
      );
      expect(await economy.readEntries(), hasLength(1));
    },
  );

  test(
    'meal 3+ color reward requires manual rows and unknown colors skip',
    () async {
      final date = LocalDate(2026, 12, 30);
      final mealId = await meals.logMeal(
        MealLogDraft(
          mealType: 'Dinner',
          colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
          processingLevel: null,
          wholeFoodRatio: null,
          fiberRichness: null,
          proteinSourceQuality: null,
          waterContent: null,
          notes: null,
          localDate: date,
          occurredAtUtc: DateTime.utc(2026, 12, 30, 12),
          origin: RecordOrigin.manual,
        ),
      );
      final meal = (await meals.readMeal(mealId))!;
      final awarded = await service.processMeal(meal);
      expect(awarded.awarded, isTrue);
      final entry = awarded.entry!;
      expect(entry.kind, ZenTransactionKind.mealColors);
      expect(entry.amount, 5);
      expect(entry.sourceEventId, 'meal_colors:$mealId');
      expect(entry.localDate, date);
      expect(entry.createdAtUtc, DateTime.utc(2026, 12, 30, 12));

      final duplicate = await service.processMeal(meal);
      expect(duplicate.alreadyRecorded, isTrue);
      expect(await economy.readEntries(), hasLength(1));

      final twoColors = await service.processMeal(
        economyMealLog(
          id: 99,
          colors: const {MealColor.red, MealColor.green},
          date: date,
        ),
      );
      expect(
        (twoColors as ZenRewardSkipped).reason,
        ZenRewardSkipReason.insufficientMealColors,
      );
      final unknownColors = await service.processMeal(
        economyMealLog(id: 100, colors: const {}, date: date),
      );
      expect(
        (unknownColors as ZenRewardSkipped).reason,
        ZenRewardSkipReason.insufficientMealColors,
      );
      final imported = await service.processMeal(
        economyMealLog(
          id: 101,
          colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
          date: date,
          origin: RecordOrigin.imported,
        ),
      );
      expect(
        (imported as ZenRewardSkipped).reason,
        ZenRewardSkipReason.importedOrigin,
      );
      expect(await economy.readEntries(), hasLength(1));
    },
  );

  test(
    'sleep target reward is once per local night and excludes unknown data',
    () async {
      final profile = economyProfile();
      final night = LocalDate(2026, 12, 30);
      final met = await service.processSleepNight(
        economySleepLog(night: night, durationMin: 480),
        profile: profile,
      );
      expect(met.awarded, isTrue);
      final entry = met.entry!;
      expect(entry.kind, ZenTransactionKind.sleepTarget);
      expect(entry.amount, 10);
      expect(entry.sourceEventId, 'sleep_target:2026-12-30');
      expect(entry.localDate, night);

      final duplicateNight = await service.processSleepNight(
        economySleepLog(night: night, durationMin: 500),
        profile: profile,
      );
      expect(duplicateNight.alreadyRecorded, isTrue);
      expect(await economy.readEntries(), hasLength(1));

      final notMet = await service.processSleepNight(
        economySleepLog(night: LocalDate(2026, 12, 29), durationMin: 400),
        profile: profile,
      );
      expect(
        (notMet as ZenRewardSkipped).reason,
        ZenRewardSkipReason.sleepTargetNotMet,
      );

      final derived = await service.processSleepNight(
        economySleepLog(night: LocalDate(2026, 12, 28)),
        profile: profile,
      );
      expect(derived.awarded, isTrue);
      expect(derived.entry!.amount, 10);

      final noTarget = await service.processSleepNight(
        economySleepLog(night: LocalDate(2026, 12, 27), durationMin: 480),
        profile: economyProfile(sleepTargetMin: null),
      );
      expect(
        (noTarget as ZenRewardSkipped).reason,
        ZenRewardSkipReason.sleepTargetMissing,
      );

      final imported = await service.processSleepNight(
        economySleepLog(
          night: LocalDate(2026, 12, 26),
          durationMin: 480,
          origin: RecordOrigin.imported,
        ),
        profile: profile,
      );
      expect(
        (imported as ZenRewardSkipped).reason,
        ZenRewardSkipReason.importedOrigin,
      );
      expect(await economy.readEntries(), hasLength(2));
    },
  );

  test(
    'hydration target reward counts manual cups once per local day',
    () async {
      final profile = economyProfile(waterTargetCups: 8);
      final date = LocalDate(2026, 12, 30);
      final day = HydrationDay(
        localDate: date,
        totalCups: 8,
        logs: [
          economyWaterLog(
            id: 1,
            cups: 5,
            date: date,
            occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
          ),
          economyWaterLog(
            id: 2,
            cups: 3,
            date: date,
            occurredAtUtc: DateTime.utc(2026, 12, 30, 11),
          ),
        ],
      );
      final awarded = await service.processHydrationDay(day, profile: profile);
      expect(awarded.awarded, isTrue);
      final entry = awarded.entry!;
      expect(entry.kind, ZenTransactionKind.hydrationTarget);
      expect(entry.amount, 5);
      expect(entry.sourceEventId, 'hydration_target:2026-12-30');
      expect(entry.localDate, date);
      expect(entry.createdAtUtc, DateTime.utc(2026, 12, 30, 11));

      final duplicate = await service.processHydrationDay(
        day,
        profile: profile,
      );
      expect(duplicate.alreadyRecorded, isTrue);
      expect(await economy.readEntries(), hasLength(1));

      final belowTarget = await service.processHydrationDay(
        HydrationDay(
          localDate: LocalDate(2026, 12, 29),
          totalCups: 13,
          logs: [
            economyWaterLog(id: 3, cups: 3, date: LocalDate(2026, 12, 29)),
            economyWaterLog(
              id: 4,
              cups: 10,
              date: LocalDate(2026, 12, 29),
              origin: RecordOrigin.imported,
            ),
          ],
        ),
        profile: profile,
      );
      expect(
        (belowTarget as ZenRewardSkipped).reason,
        ZenRewardSkipReason.hydrationTargetNotMet,
      );

      final importedOnly = await service.processHydrationDay(
        HydrationDay(
          localDate: LocalDate(2026, 12, 28),
          totalCups: 8,
          logs: [
            economyWaterLog(
              id: 5,
              cups: 8,
              date: LocalDate(2026, 12, 28),
              origin: RecordOrigin.imported,
            ),
          ],
        ),
        profile: profile,
      );
      expect(
        (importedOnly as ZenRewardSkipped).reason,
        ZenRewardSkipReason.importedOrigin,
      );

      final noTargetDate = LocalDate(2026, 12, 27);
      final noTarget = await service.processHydrationDay(
        HydrationDay(
          localDate: noTargetDate,
          totalCups: 8,
          logs: [economyWaterLog(id: 6, cups: 8, date: noTargetDate)],
        ),
        profile: economyProfile(waterTargetCups: null),
      );
      expect(
        (noTarget as ZenRewardSkipped).reason,
        ZenRewardSkipReason.hydrationTargetMissing,
      );
    },
  );

  test(
    'weekly attendance awards once on the third distinct workout day',
    () async {
      final details = [
        _singleSession(
          1,
          LocalDate(2026, 12, 28),
          completedAtUtc: DateTime.utc(2026, 12, 28, 17),
        ),
        _singleSession(
          2,
          LocalDate(2026, 12, 29),
          completedAtUtc: DateTime.utc(2026, 12, 29, 17),
        ),
        _singleSession(
          3,
          LocalDate(2026, 12, 30),
          completedAtUtc: DateTime.utc(2026, 12, 30, 17, 30),
        ),
        // Same-day duplicate and out-of-week day must not change the threshold.
        _singleSession(
          4,
          LocalDate(2026, 12, 28),
          completedAtUtc: DateTime.utc(2026, 12, 28, 18),
        ),
        _singleSession(
          5,
          LocalDate(2026, 12, 27),
          completedAtUtc: DateTime.utc(2026, 12, 27, 17),
        ),
      ];
      final awarded = await service.processWeeklyAttendance(
        weekStart: LocalDate(2026, 12, 30),
        sessions: details,
      );
      expect(awarded.awarded, isTrue);
      final entry = awarded.entry!;
      expect(entry.kind, ZenTransactionKind.weeklyAttendance);
      expect(entry.amount, 50);
      expect(entry.sourceEventId, 'weekly_attendance:2026-12-28');
      expect(entry.localDate, LocalDate(2026, 12, 30));
      expect(entry.createdAtUtc, DateTime.utc(2026, 12, 30, 17, 30));

      final duplicate = await service.processWeeklyAttendance(
        weekStart: LocalDate(2026, 12, 28),
        sessions: details,
      );
      expect(duplicate.alreadyRecorded, isTrue);
      expect(await economy.readEntries(), hasLength(1));

      final freshWeek = await service.processWeeklyAttendance(
        weekStart: LocalDate(2027, 1, 4),
        sessions: [
          _singleSession(6, LocalDate(2027, 1, 4)),
          _singleSession(7, LocalDate(2027, 1, 5)),
          _singleSession(
            8,
            LocalDate(2027, 1, 6),
            origin: RecordOrigin.imported,
          ),
        ],
      );
      expect(
        (freshWeek as ZenRewardSkipped).reason,
        ZenRewardSkipReason.insufficientAttendanceDays,
      );
    },
  );

  test(
    'blind-spot-free week covers 24 groups including supporting groups',
    () async {
      final details = _coverageWeekDetails(taxonomy, group24Supporting: true);
      final awarded = await service.processBlindSpotWeek(
        weekStart: LocalDate(2026, 12, 28),
        sessions: details,
      );
      expect(awarded.awarded, isTrue);
      final entry = awarded.entry!;
      expect(entry.kind, ZenTransactionKind.blindSpotFreeWeek);
      expect(entry.amount, 30);
      expect(entry.sourceEventId, 'blind_spot_free_week:2026-12-28');
      expect(entry.localDate, LocalDate(2026, 12, 30));
      expect(taxonomy.catalogReads, 1);

      final duplicate = await service.processBlindSpotWeek(
        weekStart: LocalDate(2026, 12, 28),
        sessions: details,
      );
      expect(duplicate.alreadyRecorded, isTrue);
      expect(taxonomy.catalogReads, 1);
      expect(await economy.readEntries(), hasLength(1));

      final missing = await service.processBlindSpotWeek(
        weekStart: LocalDate(2026, 12, 21),
        sessions: _coverageWeekDetails(
          taxonomy,
          groups: 23,
          weekStart: LocalDate(2026, 12, 21),
        ),
      );
      expect(
        (missing as ZenRewardSkipped).reason,
        ZenRewardSkipReason.incompleteMuscleCoverage,
      );

      final imported = await service.processBlindSpotWeek(
        weekStart: LocalDate(2026, 12, 14),
        sessions: _coverageWeekDetails(
          taxonomy,
          origin: RecordOrigin.imported,
          setOrigin: RecordOrigin.imported,
          weekStart: LocalDate(2026, 12, 14),
        ),
      );
      expect(
        (imported as ZenRewardSkipped).reason,
        ZenRewardSkipReason.incompleteMuscleCoverage,
      );
    },
  );

  test('reconcileWeek orchestrates sources and is idempotent', () async {
    await profiles.saveProfile(
      testSettings(
        timeZone: 'UTC',
        sleepTargetMin: 420,
        sleepTargetMax: 540,
        waterTargetCups: 8,
      ),
    );
    final date = LocalDate(2026, 12, 30);
    final mealId = await meals.logMeal(
      MealLogDraft(
        mealType: 'Dinner',
        colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
        processingLevel: null,
        wholeFoodRatio: null,
        fiberRichness: null,
        proteinSourceQuality: null,
        waterContent: null,
        notes: null,
        localDate: date,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 12),
        origin: RecordOrigin.manual,
      ),
    );
    await sleep.logSleep(
      SleepLogDraft(
        sleepStartUtc: DateTime.utc(2026, 12, 29, 23),
        sleepEndUtc: DateTime.utc(2026, 12, 30, 7),
        localNightDate: date,
        durationMin: 480,
        qualityScore: null,
        recoveryFeeling: null,
        recoveryScore: null,
        notes: null,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 7),
        origin: RecordOrigin.manual,
      ),
    );
    await hydration.logWater(
      WaterLogDraft(
        cups: 5,
        localDate: date,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
        origin: RecordOrigin.manual,
      ),
    );
    await hydration.logWater(
      WaterLogDraft(
        cups: 3,
        localDate: date,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 11),
        origin: RecordOrigin.manual,
      ),
    );
    workouts.setDetails(_coverageWeekDetails(taxonomy));

    final outcomes = await service.reconcileWeek(
      weekStart: LocalDate(2026, 12, 28),
    );
    expect(outcomes, hasLength(8));
    expect(outcomes.every((outcome) => outcome.awarded), isTrue);
    final entries = await economy.readEntries();
    expect(entries, hasLength(8));
    expect((await economy.readBalance()).balance, 160);
    expect(
      entries.map((entry) => entry.kind).toList(),
      containsAll([
        ZenTransactionKind.workout,
        ZenTransactionKind.mealColors,
        ZenTransactionKind.sleepTarget,
        ZenTransactionKind.hydrationTarget,
        ZenTransactionKind.weeklyAttendance,
        ZenTransactionKind.blindSpotFreeWeek,
      ]),
    );
    expect(
      entries.where((entry) => entry.kind == ZenTransactionKind.workout),
      hasLength(3),
    );
    expect(
      entries.any(
        (entry) =>
            entry.sourceEventId == 'meal_colors:$mealId' && entry.amount == 5,
      ),
      isTrue,
    );
    expect(
      entries.any(
        (entry) =>
            entry.sourceEventId == 'sleep_target:2026-12-30' &&
            entry.amount == 10,
      ),
      isTrue,
    );
    expect(
      entries.any(
        (entry) =>
            entry.sourceEventId == 'hydration_target:2026-12-30' &&
            entry.amount == 5,
      ),
      isTrue,
    );

    final second = await service.reconcileWeek(
      weekStart: LocalDate(2026, 12, 28),
    );
    expect(second, hasLength(8));
    expect(second.every((outcome) => outcome.alreadyRecorded), isTrue);
    expect(await economy.readEntries(), hasLength(8));
    expect((await economy.readBalance()).balance, 160);
  });

  test('reconcileWeek never rewards imported-only history', () async {
    await profiles.saveProfile(
      testSettings(
        timeZone: 'UTC',
        sleepTargetMin: 420,
        sleepTargetMax: 540,
        waterTargetCups: 8,
      ),
    );
    final date = LocalDate(2026, 12, 30);
    await meals.logMeal(
      MealLogDraft(
        mealType: null,
        colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
        processingLevel: null,
        wholeFoodRatio: null,
        fiberRichness: null,
        proteinSourceQuality: null,
        waterContent: null,
        notes: null,
        localDate: date,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 12),
        origin: RecordOrigin.imported,
      ),
    );
    await sleep.logSleep(
      SleepLogDraft(
        sleepStartUtc: DateTime.utc(2026, 12, 29, 23),
        sleepEndUtc: DateTime.utc(2026, 12, 30, 7),
        localNightDate: date,
        durationMin: 480,
        qualityScore: null,
        recoveryFeeling: null,
        recoveryScore: null,
        notes: null,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 7),
        origin: RecordOrigin.imported,
      ),
    );
    await hydration.logWater(
      WaterLogDraft(
        cups: 8,
        localDate: date,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
        origin: RecordOrigin.imported,
      ),
    );
    workouts.setDetails(
      _coverageWeekDetails(
        taxonomy,
        origin: RecordOrigin.imported,
        setOrigin: RecordOrigin.imported,
      ),
    );

    final outcomes = await service.reconcileWeek(
      weekStart: LocalDate(2026, 12, 28),
    );
    expect(outcomes.any((outcome) => outcome.awarded), isFalse);
    expect(await economy.readEntries(), isEmpty);
    expect((await economy.readBalance()).balance, 0);
  });

  test(
    'retroactive logs cost 10, cap at two per local week, and reset Monday',
    () async {
      final today = LocalDate(2026, 12, 30);
      await _seedCoins(service, 2); // 60 coins.
      final first = await service.purchaseRetroactiveLog(
        localDate: today,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 18),
      );
      final second = await service.purchaseRetroactiveLog(
        localDate: today,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 19),
      );
      expect(first.recorded, isTrue);
      expect(second.recorded, isTrue);
      expect(first.entry!.kind, ZenTransactionKind.retroactiveLog);
      expect(first.entry!.amount, -10);
      expect(first.entry!.sourceEventId, 'retroactive_log:2026-12-28:1');
      expect(second.entry!.sourceEventId, 'retroactive_log:2026-12-28:2');
      expect((await economy.readBalance()).balance, 40);

      final allowance = await service.readRetroactiveAllowance(today: today);
      expect(allowance.usedThisWeek, 2);
      expect(allowance.remainingThisWeek, 0);
      expect(allowance.limitReached, isTrue);
      expect(allowance.weekStart, LocalDate(2026, 12, 28));
      expect(allowance.weekEnd, LocalDate(2027, 1, 3));

      final third = await service.purchaseRetroactiveLog(
        localDate: today,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 20),
      );
      expect(third, isA<ZenSpendRejected>());
      final rejected = third as ZenSpendRejected;
      expect(rejected.reason, ZenSpendRejectionReason.retroactiveWeeklyLimit);
      expect(rejected.usedThisWeek, 2);
      expect(rejected.balance, 40);
      expect(await economy.readEntries(), hasLength(4));

      // The next Monday starts a fresh local week.
      final nextWeek = await service.readRetroactiveAllowance(
        today: LocalDate(2027, 1, 4),
      );
      expect(nextWeek.usedThisWeek, 0);
      expect(nextWeek.remainingThisWeek, 2);
      final nextPurchase = await service.purchaseRetroactiveLog(
        localDate: LocalDate(2027, 1, 4),
        occurredAtUtc: DateTime.utc(2027, 1, 4, 9),
      );
      expect(nextPurchase.recorded, isTrue);
      expect(nextPurchase.entry!.sourceEventId, 'retroactive_log:2027-01-04:1');
      final nextAllowance = await service.readRetroactiveAllowance(
        today: LocalDate(2027, 1, 4),
      );
      expect(nextAllowance.usedThisWeek, 1);
    },
  );

  test('retroactive purchase idempotency and insufficient balance', () async {
    final today = LocalDate(2026, 12, 30);
    final noCoins = await service.purchaseRetroactiveLog(
      localDate: today,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 18),
    );
    expect(noCoins, isA<ZenSpendRejected>());
    expect(
      (noCoins as ZenSpendRejected).reason,
      ZenSpendRejectionReason.insufficientBalance,
    );
    expect(await economy.readEntries(), isEmpty);

    await _seedCoins(service, 1); // 30 coins.
    final first = await service.purchaseRetroactiveLog(
      sourceEventId: 'retroactive_log:custom:1',
      localDate: today,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 19),
    );
    expect(first.recorded, isTrue);
    final duplicate = await service.purchaseRetroactiveLog(
      sourceEventId: 'retroactive_log:custom:1',
      localDate: today,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 20),
    );
    expect(duplicate.alreadyRecorded, isTrue);
    expect(await economy.readEntries(), hasLength(2));
    expect((await economy.readBalance()).balance, 20);
    final allowance = await service.readRetroactiveAllowance(today: today);
    expect(allowance.usedThisWeek, 1);
  });

  test(
    'generic spending enforces kinds, price ranges, sign, and balance',
    () async {
      final today = LocalDate(2026, 12, 30);
      await _seedCoins(service, 1); // 30 coins.

      final invalidKind = await service.spend(
        kind: ZenTransactionKind.workout,
        cost: 10,
        sourceEventId: 'bad-kind',
        localDate: today,
      );
      expect(
        (invalidKind as ZenSpendRejected).reason,
        ZenSpendRejectionReason.invalidKind,
      );

      final invalidAmount = await service.spend(
        kind: ZenTransactionKind.spend,
        cost: 0,
        sourceEventId: 'bad-amount',
        localDate: today,
      );
      expect(
        (invalidAmount as ZenSpendRejected).reason,
        ZenSpendRejectionReason.invalidAmount,
      );

      final badCardPrice = await service.spend(
        kind: ZenTransactionKind.philosophyCard,
        cost: 19,
        sourceEventId: 'card-cheap',
        localDate: today,
      );
      expect(
        (badCardPrice as ZenSpendRejected).reason,
        ZenSpendRejectionReason.costOutOfRange,
      );

      final card = await service.spend(
        kind: ZenTransactionKind.philosophyCard,
        cost: 20,
        sourceEventId: 'card:1',
        localDate: today,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 19),
      );
      expect(card.recorded, isTrue);
      expect(card.entry!.kind, ZenTransactionKind.philosophyCard);
      expect(card.entry!.amount, -20);
      expect((await economy.readBalance()).balance, 10);

      final duplicate = await service.spend(
        kind: ZenTransactionKind.philosophyCard,
        cost: 20,
        sourceEventId: 'card:1',
        localDate: today,
      );
      expect(duplicate.alreadyRecorded, isTrue);
      expect((await economy.readBalance()).balance, 10);

      final insufficient = await service.spend(
        kind: ZenTransactionKind.spend,
        cost: 11,
        sourceEventId: 'spend:too-much',
        localDate: today,
      );
      expect(
        (insufficient as ZenSpendRejected).reason,
        ZenSpendRejectionReason.insufficientBalance,
      );
      expect(insufficient.balance, 10);
      expect(await economy.readEntries(), hasLength(2));

      final validRetroactiveSpend = await service.spend(
        kind: ZenTransactionKind.retroactiveLog,
        cost: zenRetroactiveLogCost,
        sourceEventId: 'retro:generic',
        localDate: today,
        occurredAtUtc: DateTime.utc(2026, 12, 30, 21),
      );
      expect(validRetroactiveSpend.recorded, isTrue);
      expect((await economy.readBalance()).balance, 0);
      expect(
        (await service.readRetroactiveAllowance(today: today)).usedThisWeek,
        1,
      );
    },
  );
}
