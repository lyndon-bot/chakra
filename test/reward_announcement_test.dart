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
import 'package:zen_monkey/domain/economy/zen_economy_service.dart';

import 'support/economy_test_support.dart';
import 'support/test_database.dart';

WorkoutSessionDetail _singleSession(
  int id,
  LocalDate date, {
  EffortTier? effortTier = EffortTier.steady,
  RecordOrigin origin = RecordOrigin.manual,
  bool completed = true,
  String exerciseId = 'Leg_Press',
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
      ),
    ],
  );
}

List<WorkoutSessionDetail> _coverageWeek(
  FakeExerciseTaxonomyRepository taxonomy,
) {
  final details = <WorkoutSessionDetail>[];
  final start = LocalDate(2026, 12, 28);
  var group = 0;
  for (var day = 0; day < 3; day++) {
    final date = LocalDate(start.year, start.month, start.day + day);
    final sessionId = day + 1;
    final sets = <WorkoutSet>[];
    for (var index = 0; index < 8; index++) {
      group++;
      final exerciseId = 'ex_$group';
      final groupId = 'group_$group';
      taxonomy.mappings[exerciseId] = fakeExerciseMapping(
        exerciseId,
        targetGroupIds: [groupId],
      );
      sets.add(
        economySet(
          id: day * 100 + index + 1,
          sessionId: sessionId,
          exerciseId: exerciseId,
          localDate: date,
        ),
      );
    }
    details.add(
      economyDetail(
        session: economySession(id: sessionId, localDate: date),
        sets: sets,
      ),
    );
  }
  return details;
}

MealLogDraft _mealDraft({
  required LocalDate date,
  required Set<MealColor> colors,
  RecordOrigin origin = RecordOrigin.manual,
}) {
  return MealLogDraft(
    mealType: 'Dinner',
    colors: colors,
    processingLevel: null,
    wholeFoodRatio: null,
    fiberRichness: null,
    proteinSourceQuality: null,
    waterContent: null,
    notes: null,
    localDate: date,
    occurredAtUtc: DateTime.utc(date.year, date.month, date.day, 12),
    origin: origin,
  );
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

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
  late List<ZenRewardAppend> allEvents;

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
    allEvents = <ZenRewardAppend>[];
    service.rewardAppends.listen(allEvents.add);
  });

  tearDown(() async {
    await database.close();
  });

  test('new explicit action reward emits once with ledger balances', () async {
    final date = LocalDate(2026, 12, 30);
    final seed = await service.recordWorkoutCompletion(
      sourceEventId: 'workout_session:seed',
      effort: EffortTier.hard,
      localDate: date,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
    );
    expect(seed.awarded, isTrue);
    await _flush();
    allEvents.clear();

    final mealId = await meals.logMeal(
      _mealDraft(
        date: date,
        colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
      ),
    );
    final meal = await meals.readMeal(mealId);
    final outcome = await service.processMeal(meal!);
    await _flush();

    expect(outcome.awarded, isTrue);
    expect(allEvents, hasLength(1));
    final append = allEvents.single;
    expect(append.entry.kind, ZenTransactionKind.mealColors);
    expect(append.amount, 5);
    expect(append.entry.sourceEventId, 'meal_colors:$mealId');
    expect(append.balanceBefore, 30);
    expect(append.balanceAfter, 35);

    final duplicate = await service.processMeal(meal);
    await _flush();
    expect(duplicate.alreadyRecorded, isTrue);
    expect(allEvents, hasLength(1));

    // Two colors earn nothing and never emit.
    final zeroId = await meals.logMeal(
      _mealDraft(date: date, colors: const {MealColor.red, MealColor.green}),
    );
    final zeroMeal = await meals.readMeal(zeroId);
    final zero = await service.processMeal(zeroMeal!);
    await _flush();
    expect(zero.skipped, isTrue);
    expect(allEvents, hasLength(1));

    // Imported rows earn nothing and never emit.
    final importedId = await meals.logMeal(
      _mealDraft(
        date: date,
        colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
        origin: RecordOrigin.imported,
      ),
    );
    final importedMeal = await meals.readMeal(importedId);
    final imported = await service.processMeal(importedMeal!);
    await _flush();
    expect(imported.skipped, isTrue);
    expect(allEvents, hasLength(1));
  });

  test('workout reward emits once and imported sets never emit', () async {
    final date = LocalDate(2026, 12, 30);
    final detail = _singleSession(1, date);
    final awarded = await service.processWorkoutSession(detail);
    await _flush();
    expect(awarded.awarded, isTrue);
    expect(allEvents, hasLength(1));
    expect(allEvents.single.entry.kind, ZenTransactionKind.workout);
    expect(allEvents.single.amount, 20);
    expect(allEvents.single.balanceBefore, 0);
    expect(allEvents.single.balanceAfter, 20);

    await service.processWorkoutSession(detail);
    await _flush();
    expect(allEvents, hasLength(1));

    final noEffort = _singleSession(2, date, effortTier: null);
    expect((await service.processWorkoutSession(noEffort)).skipped, isTrue);
    final imported = _singleSession(3, date, origin: RecordOrigin.imported);
    expect((await service.processWorkoutSession(imported)).skipped, isTrue);
    final incomplete = _singleSession(4, date, completed: false);
    expect((await service.processWorkoutSession(incomplete)).skipped, isTrue);
    await _flush();
    expect(allEvents, hasLength(1));
  });

  test('owner import and weekly bonuses never announce a reveal', () async {
    final date = LocalDate(2026, 12, 30);
    final owner = await service.recordWorkoutCompletion(
      sourceEventId: 'owner_import:session:2026-12-30',
      effort: EffortTier.steady,
      localDate: date,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
    );
    expect(owner.awarded, isTrue);
    await _flush();
    expect(allEvents, isEmpty);

    final attendance = await service.processWeeklyAttendance(
      weekStart: LocalDate(2026, 12, 28),
      sessions: [
        _singleSession(1, LocalDate(2026, 12, 28)),
        _singleSession(2, LocalDate(2026, 12, 29)),
        _singleSession(3, LocalDate(2026, 12, 30)),
      ],
    );
    await _flush();
    expect(attendance.awarded, isTrue);
    expect(attendance.entry!.kind, ZenTransactionKind.weeklyAttendance);
    expect(allEvents, isEmpty);

    final blindSpot = await service.processBlindSpotWeek(
      weekStart: LocalDate(2026, 12, 28),
      sessions: _coverageWeek(taxonomy),
    );
    await _flush();
    expect(blindSpot.awarded, isTrue);
    expect(blindSpot.entry!.kind, ZenTransactionKind.blindSpotFreeWeek);
    expect(allEvents, isEmpty);
  });

  test(
    'reconcileWeek never emits without an explicit activity scope',
    () async {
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
        _mealDraft(
          date: date,
          colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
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
          cups: 8,
          localDate: date,
          occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
          origin: RecordOrigin.manual,
        ),
      );

      final outcomes = await service.reconcileWeek(
        weekStart: LocalDate(2026, 12, 28),
      );
      await _flush();

      expect(outcomes.where((outcome) => outcome.awarded), hasLength(3));
      expect(await economy.readEntries(), hasLength(3));
      expect(allEvents, isEmpty);

      await service.reconcileCurrentWeek();
      await _flush();
      expect(allEvents, isEmpty);
    },
  );

  test(
    'explicit activity scope announces only its matching action reward',
    () async {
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
        _mealDraft(
          date: date,
          colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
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

      await service.withExplicitActivity(
        kind: ZenTransactionKind.mealColors,
        action: () async {
          await service.reconcileWeek(weekStart: LocalDate(2026, 12, 28));
          await _flush();
          expect(allEvents, isEmpty);
        },
      );
      await _flush();

      expect(allEvents, hasLength(1));
      expect(allEvents.single.entry.kind, ZenTransactionKind.mealColors);
      expect(allEvents.single.entry.sourceEventId, 'meal_colors:$mealId');
      expect(allEvents.single.amount, 5);
      expect(await economy.readEntries(), hasLength(2));
    },
  );

  test('spends and zero-coin actions never announce', () async {
    final date = LocalDate(2026, 12, 30);
    await service.recordWorkoutCompletion(
      sourceEventId: 'workout_session:seed',
      effort: EffortTier.hard,
      localDate: date,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 9),
    );
    await _flush();
    allEvents.clear();

    final spend = await service.spend(
      kind: ZenTransactionKind.decoration,
      cost: 5,
      sourceEventId: 'spend:decoration:1',
      localDate: date,
      occurredAtUtc: DateTime.utc(2026, 12, 30, 10),
    );
    await _flush();
    expect(spend.recorded, isTrue);
    expect(allEvents, isEmpty);
  });
}
