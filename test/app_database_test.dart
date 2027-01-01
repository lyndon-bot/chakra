import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/open.dart';
import 'package:zen_monkey/data/app_database.dart';

AppDatabase _memoryDatabase() => AppDatabase(NativeDatabase.memory());

Future<void> _seedTaxonomy(AppDatabase db) async {
  await db
      .into(db.equipmentFamilies)
      .insert(
        EquipmentFamiliesCompanion.insert(
          id: 'free_weights',
          displayNameKey: 'equipment.family.free_weights',
        ),
      );
  await db
      .into(db.equipmentSubtypes)
      .insert(
        EquipmentSubtypesCompanion.insert(
          id: 'barbell',
          familyId: 'free_weights',
          displayNameKey: 'equipment.subtype.barbell',
        ),
      );
  await db
      .into(db.muscleGroups)
      .insert(
        MuscleGroupsCompanion.insert(
          id: 'chest',
          displayNameKey: 'group.chest',
        ),
      );
  await db
      .into(db.muscleRegions)
      .insert(
        MuscleRegionsCompanion.insert(
          id: 'pectoralis-major',
          tissueType: 'muscle',
          canonicalNameKey: 'region.pectoralis_major',
          shortNameKey: 'Pectoralis major',
          primaryGroupId: 'chest',
        ),
      );
  await db
      .into(db.exerciseEntries)
      .insert(
        ExerciseEntriesCompanion.insert(
          id: 'Barbell_Bench_Press',
          sourceId: 'Barbell_Bench_Press',
          sourceName: 'Barbell Bench Press',
          sourceRef: 'free-exercise-db@a304abf2',
          canonicalNameKey: 'exercise.barbell_bench_press',
          exerciseClass: 'compound',
          trainingCategory: 'strength',
          movementPattern: 'horizontal_push',
          primaryEquipmentSubtypeId: 'barbell',
          summaryKey: 'wiki.exercise.barbell_bench_press.summary',
          techniqueSummaryKey: 'wiki.exercise.barbell_bench_press.technique',
          reviewState: 'reviewed',
          lastReviewed: const Value('2026-12-30'),
        ),
      );
  await db
      .into(db.exerciseMuscleContributions)
      .insert(
        ExerciseMuscleContributionsCompanion.insert(
          exerciseId: 'Barbell_Bench_Press',
          regionId: 'pectoralis-major',
          contribution: 1.0,
        ),
      );
}

void main() {
  setUpAll(() {
    if (Platform.isLinux) {
      open.overrideFor(
        OperatingSystem.linux,
        () => DynamicLibrary.open('libsqlite3.so.0'),
      );
    }
  });

  test('schema v5 creates all tables, indexes, and append-only triggers', () async {
    final db = _memoryDatabase();
    addTearDown(db.close);

    final tables =
        (await db
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'table'",
                )
                .get())
            .map((row) => row.read<String>('name'))
            .toSet();
    expect(
      tables,
      containsAll([
        'user_profiles',
        'weight_logs',
        'meal_logs',
        'sleep_logs',
        'water_logs',
        'goals',
        'workout_plans',
        'workout_logs',
        'workout_blocks',
        'workout_block_items',
        'workout_set_logs',
        'workout_rep_timings',
        'owner_import_entries',
        'zen_transactions',
        'milestones',
        'quotes',
        'monkey_state',
        'muscle_groups',
        'muscle_regions',
        'muscle_group_memberships',
        'body_areas',
        'muscle_group_body_areas',
        'equipment_families',
        'equipment_subtypes',
        'exercise_entries',
        'exercise_muscle_contributions',
        'exercise_equipment_variants',
        'exercise_body_areas',
        'exercise_source_tokens',
        'wiki_claims',
        'wiki_citations',
        'wiki_claim_citations',
        'wiki_terms',
        'wiki_term_aliases',
        'localized_text',
        'usage_events',
      ]),
    );

    final triggers =
        (await db
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'trigger'",
                )
                .get())
            .map((row) => row.read<String>('name'))
            .toSet();
    expect(
      triggers,
      containsAll(['zen_transactions_no_update', 'zen_transactions_no_delete']),
    );
    expect(db.schemaVersion, 5);

    final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fk.data.values.first, 1);
    final recursive = await db
        .customSelect('PRAGMA recursive_triggers')
        .getSingle();
    expect(recursive.data.values.first, 1);

    final snapshot =
        jsonDecode(
              File('test/drift_schemas/zen_monkey_v5.json').readAsStringSync(),
            )
            as Map<String, dynamic>;
    final entities = (snapshot['entities'] as List)
        .cast<Map<String, dynamic>>();
    final expected = <String, Set<String>>{
      'table': {},
      'index': {},
      'trigger': {},
    };
    for (final entity in entities) {
      final type = entity['type'] as String;
      if (expected.containsKey(type)) {
        expected[type]!.add((entity['data'] as Map)['name'] as String);
      }
    }
    final actualTables =
        (await db
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
                )
                .get())
            .map((row) => row.read<String>('name'))
            .toSet();
    final actualIndexes =
        (await db
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'index' AND name NOT LIKE 'sqlite_%'",
                )
                .get())
            .map((row) => row.read<String>('name'))
            .toSet();
    final actualTriggers =
        (await db
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'trigger'",
                )
                .get())
            .map((row) => row.read<String>('name'))
            .toSet();
    expect(actualTables, expected['table']);
    expect(actualIndexes, expected['index']);
    expect(actualTriggers, expected['trigger']);
    expect(actualTables, hasLength(36));
    expect(
      actualIndexes,
      hasLength(28),
      reason: 'rep timings use a table UNIQUE constraint, not a new index',
    );
    expect(actualTriggers, hasLength(2));
  });

  test('D-21 fields and workout set/load fields round-trip', () async {
    final db = _memoryDatabase();
    addTearDown(db.close);
    await _seedTaxonomy(db);

    final workoutId = await db
        .into(db.workoutLogs)
        .insert(
          WorkoutLogsCompanion.insert(
            kind: 'strength',
            localDate: '2026-12-30',
            effortTier: const Value('steady'),
            origin: const Value('manual'),
          ),
        );
    await db
        .into(db.workoutSetLogs)
        .insert(
          WorkoutSetLogsCompanion.insert(
            workoutLogId: workoutId,
            exerciseId: 'Barbell_Bench_Press',
            setIndex: 0,
            localDate: '2026-12-30',
            reps: const Value(8),
            loadMode: const Value('external'),
            loadValue: const Value(50),
            loadUnit: const Value('kg'),
            completedAt: Value(DateTime.utc(2026, 12, 30, 18)),
          ),
        );

    final mealId = await db
        .into(db.mealLogs)
        .insert(
          MealLogsCompanion.insert(
            localDate: '2026-12-30',
            occurredAt: DateTime.utc(2026, 12, 30, 19),
            processingLevel: const Value('minimally_processed'),
            fiberRichness: const Value('high'),
            proteinSourceQuality: const Value('mixed'),
            waterContent: const Value('medium'),
            colorTagsJson: const Value('["red","green","white_brown"]'),
          ),
        );
    final meal = await (db.select(
      db.mealLogs,
    )..where((row) => row.id.equals(mealId))).getSingle();
    expect(meal.fiberRichness, 'high');
    expect(meal.proteinSourceQuality, 'mixed');
    expect(meal.waterContent, 'medium');

    final set = await (db.select(db.workoutSetLogs)).getSingle();
    expect(set.reps, 8);
    expect(set.loadMode, 'external');
    expect(set.loadValue, 50);
    expect(set.loadUnit, 'kg');

    var threw = false;
    try {
      await db
          .into(db.mealLogs)
          .insert(
            MealLogsCompanion.insert(
              localDate: '2026-12-30',
              occurredAt: DateTime.utc(2026, 12, 30, 20),
              fiberRichness: const Value('very_high'),
            ),
          );
    } catch (_) {
      threw = true;
    }
    expect(threw, isTrue, reason: 'nutrition quality enum must be checked');
  });

  test('F-027 set timing round-trips and enforces v5 checks', () async {
    final db = _memoryDatabase();
    addTearDown(db.close);
    await _seedTaxonomy(db);

    final workoutId = await db
        .into(db.workoutLogs)
        .insert(
          WorkoutLogsCompanion.insert(
            kind: 'strength',
            localDate: '2026-12-31',
          ),
        );
    Future<int> insertSet({
      int setIndex = 1,
      DateTime? completedAt,
      int? timingActiveMs,
    }) {
      return db
          .into(db.workoutSetLogs)
          .insert(
            WorkoutSetLogsCompanion.insert(
              workoutLogId: workoutId,
              exerciseId: 'Barbell_Bench_Press',
              setIndex: setIndex,
              localDate: '2026-12-31',
              reps: const Value(10),
              completedAt: Value(completedAt),
              timingActiveMs: Value(timingActiveMs),
            ),
          );
    }

    final timedId = await insertSet(
      setIndex: 0,
      completedAt: DateTime.utc(2026, 12, 31, 10, 5),
      timingActiveMs: 42000,
    );
    final timed = await (db.select(
      db.workoutSetLogs,
    )..where((row) => row.id.equals(timedId))).getSingle();
    expect(timed.timingActiveMs, 42000);

    // Completed zero timing is stored, while untimed rows stay null.
    final zeroId = await insertSet(
      setIndex: 2,
      completedAt: DateTime.utc(2026, 12, 31, 10, 10),
      timingActiveMs: 0,
    );
    final zero = await (db.select(
      db.workoutSetLogs,
    )..where((row) => row.id.equals(zeroId))).getSingle();
    expect(zero.timingActiveMs, 0);

    final legacyId = await insertSet(
      setIndex: 3,
      completedAt: DateTime.utc(2026, 12, 31, 10, 15),
    );
    final legacy = await (db.select(
      db.workoutSetLogs,
    )..where((row) => row.id.equals(legacyId))).getSingle();
    expect(
      legacy.timingActiveMs,
      isNull,
      reason: 'pre-v5/imported completed rows remain untimed',
    );

    await insertSet(setIndex: 4);
    await _expectInsertFails(
      () => insertSet(
        setIndex: 5,
        completedAt: DateTime.utc(2026, 12, 31, 10, 20),
        timingActiveMs: -1,
      ),
      'timing_active_ms must be non-negative',
    );
    await _expectInsertFails(
      () => insertSet(setIndex: 6, timingActiveMs: 500),
      'incomplete sets must not carry timing',
    );
  });

  test(
    'F-027 rep timings enforce unique indexes, checks, FK, and cascade',
    () async {
      final db = _memoryDatabase();
      addTearDown(db.close);
      await _seedTaxonomy(db);

      final workoutId = await db
          .into(db.workoutLogs)
          .insert(
            WorkoutLogsCompanion.insert(
              kind: 'strength',
              localDate: '2026-12-31',
            ),
          );
      Future<int> insertSet(int setIndex) {
        return db
            .into(db.workoutSetLogs)
            .insert(
              WorkoutSetLogsCompanion.insert(
                workoutLogId: workoutId,
                exerciseId: 'Barbell_Bench_Press',
                setIndex: setIndex,
                localDate: '2026-12-31',
                reps: const Value(2),
                completedAt: Value(DateTime.utc(2026, 12, 31, 10, 5)),
                timingActiveMs: const Value(1200),
              ),
            );
      }

      Future<int> insertRep({
        required int setLogId,
        required int repIndex,
        required int activeMs,
      }) {
        return db
            .into(db.workoutRepTimings)
            .insert(
              WorkoutRepTimingsCompanion.insert(
                setLogId: setLogId,
                repIndex: repIndex,
                activeMs: activeMs,
              ),
            );
      }

      final setId = await insertSet(0);
      final otherSetId = await insertSet(1);
      await insertRep(setLogId: setId, repIndex: 0, activeMs: 500);
      await insertRep(setLogId: setId, repIndex: 1, activeMs: 300);
      final saved = await (db.select(
        db.workoutRepTimings,
      )..orderBy([(row) => OrderingTerm.asc(row.repIndex)])).get();
      expect(saved, hasLength(2));
      expect(saved.first.setLogId, setId);
      expect(saved.first.repIndex, 0);
      expect(saved.first.activeMs, 500);
      expect(saved.last.repIndex, 1);
      expect(saved.last.activeMs, 300);

      await _expectInsertFails(
        () => insertRep(setLogId: setId, repIndex: 0, activeMs: 100),
        'duplicate (set_log_id, rep_index) must be rejected',
      );
      await _expectInsertFails(
        () => insertRep(setLogId: setId, repIndex: -1, activeMs: 100),
        'rep_index must be non-negative',
      );
      await _expectInsertFails(
        () => insertRep(setLogId: setId, repIndex: 2, activeMs: -1),
        'active_ms must be non-negative',
      );
      await _expectInsertFails(
        () => insertRep(setLogId: 9999, repIndex: 0, activeMs: 100),
        'rep timing set FK must reject orphans',
      );

      // The same rep index is valid for a different set.
      await insertRep(setLogId: otherSetId, repIndex: 0, activeMs: 650);

      // Deleting a set cascades to its rep rows only.
      await (db.delete(
        db.workoutSetLogs,
      )..where((row) => row.id.equals(setId))).go();
      final remaining = await db.select(db.workoutRepTimings).get();
      expect(remaining, hasLength(1));
      expect(remaining.single.setLogId, otherSetId);

      // Deleting the session cascades through sets to rep rows.
      await (db.delete(
        db.workoutLogs,
      )..where((row) => row.id.equals(workoutId))).go();
      expect(await db.select(db.workoutSetLogs).get(), isEmpty);
      expect(await db.select(db.workoutRepTimings).get(), isEmpty);
    },
  );

  test(
    'foreign keys, enum checks, contribution weights, and append-only ledger',
    () async {
      final db = _memoryDatabase();
      addTearDown(db.close);

      var threw = false;
      try {
        await db
            .into(db.muscleRegions)
            .insert(
              MuscleRegionsCompanion.insert(
                id: 'orphan',
                tissueType: 'muscle',
                canonicalNameKey: 'region.orphan',
                shortNameKey: 'Orphan',
                primaryGroupId: 'missing-group',
              ),
            );
      } catch (_) {
        threw = true;
      }
      expect(threw, isTrue, reason: 'foreign key must reject orphan region');

      await _seedTaxonomy(db);
      await db
          .into(db.muscleRegions)
          .insert(
            MuscleRegionsCompanion.insert(
              id: 'trapezius',
              tissueType: 'muscle',
              canonicalNameKey: 'region.trapezius',
              shortNameKey: 'Trapezius',
              primaryGroupId: 'chest',
            ),
          );
      threw = false;
      try {
        await db
            .into(db.exerciseMuscleContributions)
            .insert(
              ExerciseMuscleContributionsCompanion.insert(
                exerciseId: 'Barbell_Bench_Press',
                regionId: 'trapezius',
                contribution: 0.5,
              ),
            );
      } catch (_) {
        threw = true;
      }
      expect(threw, isTrue, reason: 'contribution weights are 0.3/0.6/1.0');

      final txId = await db
          .into(db.zenTransactions)
          .insert(
            ZenTransactionsCompanion.insert(
              kind: 'workout',
              amount: 20,
              sourceEventId: 'workout:test:1',
              localDate: '2026-12-30',
              createdAt: DateTime.utc(2026, 12, 30, 20),
              balanceAfter: 20,
            ),
          );

      threw = false;
      try {
        await (db.update(db.zenTransactions)
              ..where((row) => row.id.equals(txId)))
            .write(const ZenTransactionsCompanion(note: Value('changed')));
      } catch (_) {
        threw = true;
      }
      expect(threw, isTrue, reason: 'append-only update trigger must abort');

      threw = false;
      try {
        await (db.delete(
          db.zenTransactions,
        )..where((row) => row.id.equals(txId))).go();
      } catch (_) {
        threw = true;
      }
      expect(threw, isTrue, reason: 'append-only delete trigger must abort');

      threw = false;
      try {
        await db
            .into(db.zenTransactions)
            .insert(
              ZenTransactionsCompanion.insert(
                kind: 'workout',
                amount: 30,
                sourceEventId: 'workout:test:1',
                localDate: '2026-12-30',
                createdAt: DateTime.utc(2026, 12, 30, 21),
                balanceAfter: 30,
              ),
              mode: InsertMode.insertOrReplace,
            );
      } catch (_) {
        threw = true;
      }
      expect(
        threw,
        isTrue,
        reason: 'INSERT OR REPLACE must not bypass the append-only ledger',
      );
      final rows = await db.select(db.zenTransactions).get();
      expect(rows, hasLength(1));
      expect(rows.single.amount, 20);
    },
  );

  test('review metadata and primary-variant invariants are enforced', () async {
    final db = _memoryDatabase();
    addTearDown(db.close);
    await _seedTaxonomy(db);

    var threw = false;
    try {
      await db
          .into(db.localizedText)
          .insert(
            LocalizedTextCompanion.insert(
              key: 'exercise.test.summary',
              locale: 'en',
              valueText: 'Review metadata required',
              reviewState: 'reviewed',
            ),
          );
    } catch (_) {
      threw = true;
    }
    expect(
      threw,
      isTrue,
      reason: 'reviewed/approved content requires last_reviewed',
    );

    await db
        .into(db.equipmentSubtypes)
        .insert(
          EquipmentSubtypesCompanion.insert(
            id: 'dumbbell',
            familyId: 'free_weights',
            displayNameKey: 'equipment.subtype.dumbbell',
          ),
        );
    await db
        .into(db.exerciseEquipmentVariants)
        .insert(
          ExerciseEquipmentVariantsCompanion.insert(
            exerciseId: 'Barbell_Bench_Press',
            equipmentSubtypeId: 'barbell',
            isPrimary: const Value(true),
          ),
        );
    threw = false;
    try {
      await db
          .into(db.exerciseEquipmentVariants)
          .insert(
            ExerciseEquipmentVariantsCompanion.insert(
              exerciseId: 'Barbell_Bench_Press',
              equipmentSubtypeId: 'dumbbell',
              isPrimary: const Value(true),
            ),
          );
    } catch (_) {
      threw = true;
    }
    expect(
      threw,
      isTrue,
      reason: 'at most one primary equipment variant per exercise',
    );
  });

  test('unregistered schema transitions fail fast', () async {
    final db = _memoryDatabase();
    addTearDown(db.close);

    await expectLater(
      db.migration.onUpgrade(Migrator(db), 2, 1),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      db.migration.onUpgrade(Migrator(db), 0, 2),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      db.migration.onUpgrade(Migrator(db), 5, 6),
      throwsA(isA<StateError>()),
    );
    await expectLater(
      db.migration.onUpgrade(Migrator(db), 5, 4),
      throwsA(isA<StateError>()),
    );
  });

  test('P1.9 recovery-feeling and goal lifecycle fields round-trip', () async {
    final db = _memoryDatabase();
    addTearDown(db.close);

    final sleepId = await db
        .into(db.sleepLogs)
        .insert(
          SleepLogsCompanion.insert(
            sleepStart: DateTime.utc(2026, 12, 29, 23),
            sleepEnd: DateTime.utc(2026, 12, 30, 7),
            localNightDate: '2026-12-30',
            durationMin: const Value(480),
            qualityScore: const Value(4),
            recoveryFeeling: const Value(3),
            recoveryScore: const Value(76),
            notes: const Value('synthetic night'),
            occurredAt: DateTime.utc(2026, 12, 30, 7),
          ),
        );
    final sleep = await (db.select(
      db.sleepLogs,
    )..where((row) => row.id.equals(sleepId))).getSingle();
    expect(sleep.recoveryFeeling, 3);
    expect(sleep.recoveryScore, 76);
    expect(sleep.qualityScore, 4);

    final unknownSleepId = await db
        .into(db.sleepLogs)
        .insert(
          SleepLogsCompanion.insert(
            sleepStart: DateTime.utc(2026, 12, 30, 23),
            sleepEnd: DateTime.utc(2026, 12, 31, 7),
            localNightDate: '2026-12-31',
            occurredAt: DateTime.utc(2026, 12, 31, 7),
          ),
        );
    final unknownSleep = await (db.select(
      db.sleepLogs,
    )..where((row) => row.id.equals(unknownSleepId))).getSingle();
    expect(unknownSleep.recoveryFeeling, isNull);
    expect(unknownSleep.recoveryScore, isNull);
    expect(unknownSleep.qualityScore, isNull);

    final goalId = await db
        .into(db.goals)
        .insert(
          GoalsCompanion.insert(
            goalType: 'habit',
            title: const Value('Hydration target days'),
            metricKey: const Value('M-HYD-01'),
            targetValue: const Value(5),
            currentValue: const Value(3),
            period: const Value('week'),
            periodStart: const Value('2026-12-28'),
            periodEnd: const Value('2027-01-03'),
            recurrence: const Value('periodic'),
            status: const Value('active'),
          ),
        );
    final goal = await (db.select(
      db.goals,
    )..where((row) => row.id.equals(goalId))).getSingle();
    expect(goal.metricKey, 'M-HYD-01');
    expect(goal.recurrence, 'periodic');
    expect(goal.status, 'active');
    expect(goal.completedAt, isNull);
    expect(goal.active, isTrue);

    final completedId = await db
        .into(db.goals)
        .insert(
          GoalsCompanion.insert(
            goalType: 'trend',
            title: const Value('Stability level'),
            metricKey: const Value('zen_stability'),
            targetValue: const Value(60),
            recurrence: const Value('once'),
            status: const Value('completed'),
            completedAt: const Value('2026-12-30'),
            active: const Value(false),
          ),
        );
    final completed = await (db.select(
      db.goals,
    )..where((row) => row.id.equals(completedId))).getSingle();
    expect(completed.metricKey, 'zen_stability');
    expect(completed.status, 'completed');
    expect(completed.completedAt, '2026-12-30');
    expect(completed.active, isFalse);

    final defaultGoalId = await db
        .into(db.goals)
        .insert(GoalsCompanion.insert(goalType: 'balance'));
    final defaultGoal = await (db.select(
      db.goals,
    )..where((row) => row.id.equals(defaultGoalId))).getSingle();
    expect(defaultGoal.metricKey, isNull);
    expect(defaultGoal.recurrence, 'once');
    expect(defaultGoal.status, 'active');
    expect(defaultGoal.completedAt, isNull);
    expect(defaultGoal.active, isTrue);
  });

  test('P1.9 recovery-feeling and goal checks reject invalid rows', () async {
    final db = _memoryDatabase();
    addTearDown(db.close);

    Future<void> insertSleep({int? recoveryFeeling, double? recoveryScore}) {
      return db
          .into(db.sleepLogs)
          .insert(
            SleepLogsCompanion.insert(
              sleepStart: DateTime.utc(2026, 12, 29, 23),
              sleepEnd: DateTime.utc(2026, 12, 30, 7),
              localNightDate: '2026-12-30',
              occurredAt: DateTime.utc(2026, 12, 30, 7),
              recoveryFeeling: Value(recoveryFeeling),
              recoveryScore: Value(recoveryScore),
            ),
          );
    }

    Future<void> insertGoal({
      String recurrence = 'once',
      String status = 'active',
      bool active = true,
      String? completedAt,
    }) {
      return db
          .into(db.goals)
          .insert(
            GoalsCompanion.insert(
              goalType: 'habit',
              recurrence: Value(recurrence),
              status: Value(status),
              active: Value(active),
              completedAt: Value(completedAt),
            ),
          );
    }

    await _expectInsertFails(
      () => insertSleep(recoveryFeeling: 0),
      'recovery feeling is 1-5',
    );
    await _expectInsertFails(
      () => insertSleep(recoveryFeeling: 6),
      'recovery feeling is 1-5',
    );
    await _expectInsertFails(
      () => insertSleep(recoveryScore: -1),
      'recovery score is 0-100',
    );
    await _expectInsertFails(
      () => insertSleep(recoveryScore: 101),
      'recovery score is 0-100',
    );
    await _expectInsertFails(
      () => insertGoal(recurrence: 'weekly'),
      'goal recurrence is once/periodic',
    );
    await _expectInsertFails(
      () => insertGoal(status: 'paused', active: false),
      'goal status is active/completed/archived',
    );
    await _expectInsertFails(
      () => insertGoal(
        status: 'completed',
        active: false,
        completedAt: '2026-12-3',
      ),
      'completed_at is a 10-character local date',
    );
    await _expectInsertFails(
      () => insertGoal(active: false),
      'active mirrors status=active',
    );
    await _expectInsertFails(
      () => insertGoal(status: 'archived', active: true),
      'active mirrors status=active',
    );
  });
}

Future<void> _expectInsertFails(
  Future<void> Function() action,
  String reason,
) async {
  var threw = false;
  try {
    await action();
  } catch (_) {
    threw = true;
  }
  expect(threw, isTrue, reason: reason);
}
