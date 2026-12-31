import 'dart:convert';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart';
import 'package:zen_monkey/data/repositories/drift_milestone_repository.dart';
import 'package:zen_monkey/data/repositories/drift_milestone_source_reader.dart';
import 'package:zen_monkey/data/repositories/drift_profile_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/domain/milestones/milestone_definitions.dart';
import 'package:zen_monkey/domain/milestones/milestone_domain.dart';
import 'package:zen_monkey/domain/milestones/milestone_service.dart';
import 'package:zen_monkey/domain/milestones/milestone_source.dart';

import 'support/quote_test_support.dart';
import 'support/test_database.dart';

LocalDate _addDays(LocalDate date, int days) {
  final shifted = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(Duration(days: days));
  return LocalDate(shifted.year, shifted.month, shifted.day);
}

final class _FakeMuscleGroupResolver implements MilestoneMuscleGroupResolver {
  final Map<String, Set<String>> groupsByExercise = {};

  @override
  Future<Set<String>> resolveGroups(String exerciseId) async {
    return groupsByExercise[exerciseId] ?? const {};
  }
}

void main() {
  setUpAll(configureTestSqlite);

  late AppDatabase database;
  late FixedLocalDayService localDay;
  late DriftProfileRepository profileRepository;
  late DriftMilestoneRepository milestoneRepository;
  late DriftMilestoneSourceReader sourceReader;
  late MilestoneTriggerService service;
  late _FakeMuscleGroupResolver muscleGroups;
  late DateTime now;
  late LocalDate startDate;

  final primaryQuoteIds = [
    for (final definition in MilestoneDefinitions.all)
      definition.primaryQuoteId,
  ];

  setUp(() async {
    database = memoryDatabase();
    now = DateTime.utc(2026, 12, 30, 12);
    startDate = LocalDate(2026, 1, 1);
    localDay = FixedLocalDayService(instantUtc: now, localDate: startDate);
    profileRepository = DriftProfileRepository(database, localDay);
    await profileRepository.saveProfile(
      testSettings(
        sleepTargetMin: 420,
        sleepTargetMax: 540,
        waterTargetCups: 4,
      ),
    );
    for (final quoteId in primaryQuoteIds) {
      await insertMinimalQuote(database, quoteId);
    }
    muscleGroups = _FakeMuscleGroupResolver();
    sourceReader = DriftMilestoneSourceReader(
      database,
      profileRepository: profileRepository,
      muscleGroups: muscleGroups,
    );
    milestoneRepository = DriftMilestoneRepository(database);
    service = MilestoneTriggerService(
      milestoneRepository: milestoneRepository,
      sourceReader: sourceReader,
      localDayService: localDay,
    );
  });

  tearDown(() async {
    await database.close();
  });

  Future<int> insertWorkout({
    LocalDate? date,
    RecordOrigin origin = RecordOrigin.manual,
  }) {
    return database
        .into(database.workoutLogs)
        .insert(
          WorkoutLogsCompanion.insert(
            kind: 'strength',
            localDate: (date ?? startDate).iso8601,
            origin: Value(origin.name),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  Future<int> insertMeal(
    LocalDate date,
    List<String> colors, {
    RecordOrigin origin = RecordOrigin.manual,
  }) {
    return database
        .into(database.mealLogs)
        .insert(
          MealLogsCompanion.insert(
            colorTagsJson: Value(jsonEncode(colors)),
            localDate: date.iso8601,
            occurredAt: now,
            origin: Value(origin.name),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  Future<int> insertSleep(
    LocalDate date,
    int durationMin, {
    RecordOrigin origin = RecordOrigin.manual,
  }) {
    return database
        .into(database.sleepLogs)
        .insert(
          SleepLogsCompanion.insert(
            sleepStart: DateTime.utc(date.year, date.month, date.day, 0),
            sleepEnd: DateTime.utc(date.year, date.month, date.day, 8),
            localNightDate: date.iso8601,
            durationMin: Value(durationMin),
            origin: Value(origin.name),
            occurredAt: now,
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  Future<int> insertWater(
    LocalDate date,
    int cups, {
    RecordOrigin origin = RecordOrigin.manual,
  }) {
    return database
        .into(database.waterLogs)
        .insert(
          WaterLogsCompanion.insert(
            cups: cups,
            localDate: date.iso8601,
            occurredAt: now,
            origin: Value(origin.name),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> ensureReferenceTaxonomy() async {
    await database
        .into(database.equipmentFamilies)
        .insert(
          EquipmentFamiliesCompanion.insert(
            id: 'bodyweight_calisthenics',
            displayNameKey: 'equipment.family.bodyweight_calisthenics',
          ),
          mode: InsertMode.insertOrIgnore,
        );
    await database
        .into(database.equipmentSubtypes)
        .insert(
          EquipmentSubtypesCompanion.insert(
            id: 'bodyweight',
            familyId: 'bodyweight_calisthenics',
            displayNameKey: 'equipment.subtype.bodyweight',
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  Future<void> insertExerciseEntry(String id) async {
    await database
        .into(database.exerciseEntries)
        .insert(
          ExerciseEntriesCompanion.insert(
            id: id,
            sourceId: id,
            sourceName: id,
            sourceRef: 'synthetic@test',
            canonicalNameKey: 'exercise.$id',
            exerciseClass: 'compound',
            trainingCategory: 'strength',
            movementPattern: 'horizontal_push',
            primaryEquipmentSubtypeId: 'bodyweight',
            summaryKey: 'summary.$id',
            techniqueSummaryKey: 'technique.$id',
            reviewState: 'approved',
            lastReviewed: const Value('2026-12-30'),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  Future<int> insertSet({
    required int workoutLogId,
    required String exerciseId,
    LocalDate? date,
    RecordOrigin origin = RecordOrigin.manual,
    bool completed = true,
  }) {
    return database
        .into(database.workoutSetLogs)
        .insert(
          WorkoutSetLogsCompanion.insert(
            workoutLogId: workoutLogId,
            exerciseId: exerciseId,
            setIndex: 0,
            localDate: (date ?? startDate).iso8601,
            reps: const Value(5),
            completedAt: Value<DateTime?>(completed ? now : null),
            origin: Value(origin.name),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  test(
    'source reader uses manual rows only and current profile targets',
    () async {
      final day1 = startDate;
      final day2 = _addDays(startDate, 1);
      final day3 = _addDays(startDate, 2);
      final day4 = _addDays(startDate, 3);

      await insertWorkout(date: day1);
      await insertWorkout(date: day2, origin: RecordOrigin.imported);
      await insertMeal(day1, ['red', 'green']);
      await insertMeal(day1, ['blue_purple', 'white_brown']);
      await insertMeal(day2, ['red', 'green', 'orange_yellow']);
      await insertMeal(day3, [
        'red',
        'green',
        'blue_purple',
        'white_brown',
      ], origin: RecordOrigin.imported);
      await insertMeal(day1, ['red', 'green'], origin: RecordOrigin.imported);
      await insertSleep(day1, 480);
      await insertSleep(day2, 480, origin: RecordOrigin.imported);
      await insertSleep(day3, 300);
      await insertWater(day1, 2);
      await insertWater(day1, 2);
      await insertWater(day2, 3);
      await insertWater(day4, 10, origin: RecordOrigin.imported);

      final facts = await sourceReader.readFacts();
      expect(facts.manualWorkoutCount, 1);
      expect(facts.coveredMuscleGroupIds, isEmpty);
      final byDate = {for (final day in facts.days) day.localDate: day};
      expect(byDate.keys, containsAll([day1, day2, day3]));
      expect(byDate.containsKey(day4), isFalse);

      final first = byDate[day1]!;
      expect(first.hasManualWorkout, isTrue);
      expect(first.hasThreeColorMeal, isFalse);
      expect(first.dayColorCount, 4);
      expect(first.sleepTargetMet, isTrue);
      expect(first.hydrationTargetMet, isTrue);
      expect(first.fourDimensionTargetMet, isFalse);

      final second = byDate[day2]!;
      expect(second.hasManualWorkout, isFalse);
      expect(second.hasThreeColorMeal, isTrue);
      expect(second.dayColorCount, 3);
      expect(second.sleepTargetMet, isFalse);
      expect(second.hydrationTargetMet, isFalse);

      final third = byDate[day3]!;
      expect(third.hasManualWorkout, isFalse);
      expect(third.hasThreeColorMeal, isFalse);
      expect(third.dayColorCount, 0);
      expect(third.sleepTargetMet, isFalse);

      // Current profile targets are applied at evaluation time.
      await profileRepository.saveProfile(
        testSettings(
          sleepTargetMin: 420,
          sleepTargetMax: 540,
          waterTargetCups: 5,
        ),
      );
      final retargeted = await sourceReader.readFacts();
      final retargetedDay1 = retargeted.days.firstWhere(
        (day) => day.localDate == day1,
      );
      expect(retargetedDay1.hydrationTargetMet, isFalse);

      await profileRepository.saveProfile(
        testSettings(
          sleepTargetMin: null,
          sleepTargetMax: null,
          waterTargetCups: 4,
        ),
      );
      final noSleepTarget = await sourceReader.readFacts();
      expect(
        noSleepTarget.days
            .firstWhere((day) => day.localDate == day1)
            .sleepTargetMet,
        isFalse,
      );
    },
  );

  test('imported/starter history never triggers a milestone', () async {
    await ensureReferenceTaxonomy();
    final allGroups = MilestoneDefinitions.canonicalMuscleGroups;
    final importedSession = await insertWorkout(origin: RecordOrigin.imported);
    for (var index = 0; index < allGroups.length; index++) {
      final exerciseId = 'IMPORTED-EX-$index';
      await insertExerciseEntry(exerciseId);
      muscleGroups.groupsByExercise[exerciseId] = {allGroups[index]};
      await insertSet(
        workoutLogId: importedSession,
        exerciseId: exerciseId,
        origin: RecordOrigin.imported,
      );
    }
    for (var offset = 0; offset < 100; offset++) {
      await insertWorkout(
        date: _addDays(startDate, offset % 30),
        origin: RecordOrigin.imported,
      );
    }
    for (var offset = 0; offset < 30; offset++) {
      final date = _addDays(startDate, offset);
      await insertMeal(date, [
        'red',
        'green',
        'orange_yellow',
        'blue_purple',
      ], origin: RecordOrigin.imported);
      await insertSleep(date, 480, origin: RecordOrigin.imported);
      await insertWater(date, 4, origin: RecordOrigin.imported);
    }

    final facts = await sourceReader.readFacts();
    expect(facts.manualWorkoutCount, 0);
    expect(facts.coveredMuscleGroupIds, isEmpty);
    expect(facts.days, isEmpty);
    final outcome = await service.handleSourceEvent(
      sourceEventId: 'imported-history',
    );
    expect(outcome.status, MilestoneTriggerStatus.noNewMilestone);
    expect(await database.select(database.milestones).get(), isEmpty);
  });

  test(
    'one source event records at most one milestone and no duplicates',
    () async {
      for (var index = 0; index < 100; index++) {
        await insertWorkout(date: startDate);
      }
      for (var offset = 0; offset < 30; offset++) {
        await insertMeal(_addDays(startDate, offset), [
          'red',
          'green',
          'orange_yellow',
          'blue_purple',
        ]);
      }

      final first = await service.handleSourceEvent(sourceEventId: 'event:1');
      expect(first.status, MilestoneTriggerStatus.unlocked);
      expect(
        first.milestone!.milestoneKey,
        MilestoneKeys.hundredCumulativeWorkouts,
      );
      expect(first.definition!.primaryQuoteId, 'Q-033');
      expect(first.milestone!.quoteId, 'Q-033');
      expect(first.milestone!.seen, isFalse);
      expect(await database.select(database.milestones).get(), hasLength(1));
      // Milestone unlock references the quote but does not touch spending state.
      final quoteRow = await (database.select(
        database.quotes,
      )..where((table) => table.id.equals('Q-033'))).getSingle();
      expect(quoteRow.unlocked, isFalse);

      final duplicate = await service.handleSourceEvent(
        sourceEventId: 'event:1',
      );
      expect(duplicate.status, MilestoneTriggerStatus.duplicateSourceEvent);
      expect(await database.select(database.milestones).get(), hasLength(1));

      final second = await service.handleSourceEvent(sourceEventId: 'event:2');
      expect(second.status, MilestoneTriggerStatus.unlocked);
      expect(
        second.milestone!.milestoneKey,
        MilestoneKeys.thirtyConsecutiveDaysFourOrMoreColors,
      );
      expect(second.milestone!.quoteId, 'Q-032');
      expect(await database.select(database.milestones).get(), hasLength(2));

      final third = await service.handleSourceEvent(sourceEventId: 'event:3');
      expect(third.status, MilestoneTriggerStatus.noNewMilestone);
      expect(await database.select(database.milestones).get(), hasLength(2));
    },
  );

  test(
    'hundred cumulative manual workouts trigger the Seneca card once',
    () async {
      for (var index = 0; index < 100; index++) {
        await insertWorkout(date: startDate);
      }
      final outcome = await service.handleSourceEvent(sourceEventId: 'w:100');
      expect(outcome.status, MilestoneTriggerStatus.unlocked);
      expect(
        outcome.milestone!.milestoneKey,
        MilestoneKeys.hundredCumulativeWorkouts,
      );
      expect(outcome.milestone!.quoteId, 'Q-033');
      final rows = await database.select(database.milestones).get();
      expect(rows, hasLength(1));
      expect(rows.single.milestoneKey, MilestoneKeys.hundredCumulativeWorkouts);
    },
  );

  test('seven balanced manual days trigger the Laozi/Zhuangzi card', () async {
    for (var offset = 0; offset < 7; offset++) {
      final date = _addDays(startDate, offset);
      await insertWorkout(date: date);
      await insertMeal(date, ['red', 'green', 'orange_yellow']);
      await insertSleep(date, 480);
      await insertWater(date, 4);
    }
    final outcome = await service.handleSourceEvent(sourceEventId: 'days:7');
    expect(outcome.status, MilestoneTriggerStatus.unlocked);
    expect(
      outcome.milestone!.milestoneKey,
      MilestoneKeys.sevenConsecutiveFourDimensionTargets,
    );
    expect(outcome.milestone!.quoteId, 'Q-049');
  });

  test('fourteen sleep-target nights trigger the Zen card', () async {
    for (var offset = 0; offset < 14; offset++) {
      await insertSleep(_addDays(startDate, offset), 480);
    }
    final outcome = await service.handleSourceEvent(sourceEventId: 'sleep:14');
    expect(outcome.status, MilestoneTriggerStatus.unlocked);
    expect(
      outcome.milestone!.milestoneKey,
      MilestoneKeys.fourteenConsecutiveSleepTargets,
    );
    expect(outcome.milestone!.quoteId, 'Q-008');
  });

  test('thirty four-color manual days trigger the Hippocrates card', () async {
    for (var offset = 0; offset < 30; offset++) {
      await insertMeal(_addDays(startDate, offset), [
        'red',
        'green',
        'orange_yellow',
        'blue_purple',
      ]);
    }
    final outcome = await service.handleSourceEvent(sourceEventId: 'colors:30');
    expect(outcome.status, MilestoneTriggerStatus.unlocked);
    expect(
      outcome.milestone!.milestoneKey,
      MilestoneKeys.thirtyConsecutiveDaysFourOrMoreColors,
    );
    expect(outcome.milestone!.quoteId, 'Q-032');
  });

  test('full 24-group manual coverage triggers the Aristotle card', () async {
    await ensureReferenceTaxonomy();
    final session = await insertWorkout(date: startDate);
    final allGroups = MilestoneDefinitions.canonicalMuscleGroups;
    for (var index = 0; index < allGroups.length; index++) {
      final exerciseId = 'EX-$index';
      await insertExerciseEntry(exerciseId);
      muscleGroups.groupsByExercise[exerciseId] = {allGroups[index]};
      await insertSet(workoutLogId: session, exerciseId: exerciseId);
    }
    final outcome = await service.handleSourceEvent(sourceEventId: 'groups:24');
    expect(outcome.status, MilestoneTriggerStatus.unlocked);
    expect(
      outcome.milestone!.milestoneKey,
      MilestoneKeys.firstFullMuscleCoverage,
    );
    expect(outcome.milestone!.quoteId, 'Q-029');
  });

  test(
    'trigger fails clearly without the approved quote seed and writes nothing',
    () async {
      await database.delete(database.quotes).go();
      for (var index = 0; index < 100; index++) {
        await insertWorkout(date: startDate);
      }
      await expectLater(
        service.handleSourceEvent(sourceEventId: 'w:100-no-quote'),
        throwsA(
          isA<RepositoryInvariantException>().having(
            (error) => error.code,
            'code',
            'milestone_quote_not_found',
          ),
        ),
      );
      expect(await database.select(database.milestones).get(), isEmpty);
      await expectLater(
        service.handleSourceEvent(sourceEventId: '  '),
        throwsA(isA<ArgumentError>()),
      );
    },
  );

  test('evaluation is deterministic for the same manual facts', () async {
    for (var offset = 0; offset < 14; offset++) {
      await insertSleep(_addDays(startDate, offset), 480);
    }
    final facts = await sourceReader.readFacts();
    final first = evaluateMilestoneTriggers(facts);
    final second = evaluateMilestoneTriggers(facts);
    expect(first.eligibleKeys, second.eligibleKeys);
    expect(
      first.isEligible(MilestoneKeys.fourteenConsecutiveSleepTargets),
      isTrue,
    );
  });
}
