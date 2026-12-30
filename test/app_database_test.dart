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

  test('initial schema creates all P1.4 tables and append-only triggers', () async {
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
    expect(db.schemaVersion, 1);

    final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fk.data.values.first, 1);
    final recursive = await db
        .customSelect('PRAGMA recursive_triggers')
        .getSingle();
    expect(recursive.data.values.first, 1);

    final snapshot =
        jsonDecode(
              File('test/drift_schemas/zen_monkey_v1.json').readAsStringSync(),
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
}
