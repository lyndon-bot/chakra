/// Drift-backed workout plan repository over schema v2 plan/block/item tables.
///
/// Saves replace the whole plan aggregate atomically, validate P1.11 §3.4 block
/// rules against the approved canonical exercise/taxonomy catalog, and seed
/// only the approved reference rows needed for the exercise foreign keys.
/// Exercise class stays on the exercise catalog and is never stored as a block
/// type. No rewards or analytics formulas are evaluated here.
library;

import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/workout/workout_validation.dart';
import '../app_database.dart' as db;
import 'drift_exercise_reference_seeder.dart';
import 'exercise_reference_catalog.dart';
import 'local_day.dart';
import 'repository_types.dart';
import 'workout_mapping.dart';
import 'workout_plan_repository.dart';

/// Production [WorkoutPlanRepository] over `workout_plans`, `workout_blocks`,
/// and `workout_block_items`.
final class DriftWorkoutPlanRepository implements WorkoutPlanRepository {
  /// Creates the repository with the shared local-day service and approved
  /// reference catalog.
  DriftWorkoutPlanRepository(
    this._database, {
    required LocalDayService localDayService,
    required ExerciseReferenceCatalog exerciseReferences,
  }) : _localDay = localDayService,
       _exerciseReferences = exerciseReferences;

  final db.AppDatabase _database;
  final LocalDayService _localDay;
  final ExerciseReferenceCatalog _exerciseReferences;
  late final DriftExerciseReferenceSeeder _seeder =
      DriftExerciseReferenceSeeder(_database, _exerciseReferences);

  @override
  Stream<List<WorkoutPlanSummary>> watchPlans({bool? activeOnly}) {
    final query = _database.select(_database.workoutPlans);
    if (activeOnly == true) {
      query.where((table) => table.active.equals(true));
    }
    query.orderBy([
      (table) => OrderingTerm.asc(table.name),
      (table) => OrderingTerm.asc(table.id),
    ]);
    return query.watch().map(
      (rows) => rows.map(_summaryFromRow).toList(growable: false),
    );
  }

  @override
  Stream<WorkoutPlan?> watchPlan(int planId) {
    return _planJoin(planId).watch().map(_planFromRows);
  }

  @override
  Future<WorkoutPlan?> readPlan(int planId) async {
    final rows = await _planJoin(planId).get();
    return _planFromRows(rows);
  }

  @override
  Future<int> savePlan(WorkoutPlanDraft draft, {int? planId}) async {
    final data = await _exerciseReferences.load();
    final reference = WorkoutReferenceIndex(
      muscleGroupIds: {for (final group in data.taxonomy.groups) group.id},
      exerciseEquipmentSubtypes: {
        for (final exercise in data.exercises)
          exercise.id: exercise.equipmentVariantSubtypeIds,
      },
    );
    validateWorkoutPlanDraft(draft, reference);

    final exerciseIds = <String>{
      for (final block in draft.blocks)
        for (final item in block.items) item.exerciseId,
    };
    for (final exerciseId in exerciseIds) {
      await _seeder.ensureExercise(exerciseId);
    }

    final now = _localDay.nowUtc().toUtc();
    final coverageJson = draft.targetMuscleGroupIds.isEmpty
        ? null
        : jsonEncode(draft.targetMuscleGroupIds.toList()..sort());
    final name = draft.name.trim();
    final notes = _normalizeOptionalText(draft.notes);

    return _database.transaction(() async {
      final int savedPlanId;
      if (planId == null) {
        savedPlanId = await _database
            .into(_database.workoutPlans)
            .insert(
              db.WorkoutPlansCompanion.insert(
                name: name,
                dayOfWeek: Value(draft.dayOfWeek),
                targetFrequencyPerWeek: Value(draft.targetFrequencyPerWeek),
                targetMuscleCoverageJson: Value(coverageJson),
                notes: Value(notes),
                active: Value(draft.active),
                createdAt: Value(now),
                updatedAt: Value(now),
              ),
            );
      } else {
        final existing = await (_database.select(
          _database.workoutPlans,
        )..where((table) => table.id.equals(planId))).getSingleOrNull();
        if (existing == null) {
          throw RepositoryInvariantException(
            'plan_not_found',
            'Workout plan $planId does not exist.',
          );
        }
        await (_database.update(
          _database.workoutPlans,
        )..where((table) => table.id.equals(planId))).write(
          db.WorkoutPlansCompanion(
            name: Value(name),
            dayOfWeek: Value(draft.dayOfWeek),
            targetFrequencyPerWeek: Value(draft.targetFrequencyPerWeek),
            targetMuscleCoverageJson: Value(coverageJson),
            notes: Value(notes),
            active: Value(draft.active),
            updatedAt: Value(now),
          ),
        );
        await (_database.delete(
          _database.workoutBlocks,
        )..where((table) => table.planId.equals(planId))).go();
        savedPlanId = planId;
      }

      for (var blockIndex = 0; blockIndex < draft.blocks.length; blockIndex++) {
        final block = draft.blocks[blockIndex];
        final blockId = await _database
            .into(_database.workoutBlocks)
            .insert(
              db.WorkoutBlocksCompanion.insert(
                planId: savedPlanId,
                blockType: workoutBlockTypeToken(block.type),
                orderIndex: blockIndex,
                rounds: Value(block.rounds),
                notes: Value(_normalizeOptionalText(block.notes)),
              ),
            );
        for (var itemIndex = 0; itemIndex < block.items.length; itemIndex++) {
          final item = block.items[itemIndex];
          final load = loadToColumns(item.targetLoad);
          await _database
              .into(_database.workoutBlockItems)
              .insert(
                db.WorkoutBlockItemsCompanion.insert(
                  blockId: blockId,
                  exerciseId: item.exerciseId,
                  equipmentSubtypeId: Value(item.equipmentSubtypeId),
                  orderIndex: itemIndex,
                  targetSets: item.targetSets,
                  targetRepsMin: Value(item.targetRepsMin),
                  targetRepsMax: Value(item.targetRepsMax),
                  targetDurationSeconds: Value(item.targetDurationSeconds),
                  targetLoadMode: Value(load.mode),
                  targetLoadValue: Value(load.value),
                  targetLoadUnit: Value(load.unit),
                  targetRpe: Value(item.targetRpe),
                  restSeconds: Value(item.restSeconds),
                ),
              );
        }
      }
      return savedPlanId;
    });
  }

  @override
  Future<void> deletePlan(int planId) async {
    await (_database.delete(
      _database.workoutPlans,
    )..where((table) => table.id.equals(planId))).go();
  }

  Selectable<TypedResult> _planJoin(int planId) {
    return _database.select(_database.workoutPlans).join([
        leftOuterJoin(
          _database.workoutBlocks,
          _database.workoutBlocks.planId.equalsExp(_database.workoutPlans.id),
        ),
        leftOuterJoin(
          _database.workoutBlockItems,
          _database.workoutBlockItems.blockId.equalsExp(
            _database.workoutBlocks.id,
          ),
        ),
      ])
      ..where(_database.workoutPlans.id.equals(planId))
      ..orderBy([
        OrderingTerm.asc(_database.workoutBlocks.orderIndex),
        OrderingTerm.asc(_database.workoutBlockItems.orderIndex),
      ]);
  }

  WorkoutPlan? _planFromRows(List<TypedResult> rows) {
    if (rows.isEmpty) return null;
    final planRow = rows.first.readTable(_database.workoutPlans);
    final blocks = <int, _BlockBuilder>{};
    for (final row in rows) {
      final blockRow = row.readTableOrNull(_database.workoutBlocks);
      if (blockRow == null) continue;
      final builder = blocks.putIfAbsent(
        blockRow.id,
        () => _BlockBuilder(blockRow),
      );
      final itemRow = row.readTableOrNull(_database.workoutBlockItems);
      if (itemRow != null) builder.items.add(itemRow);
    }
    final blockList = blocks.values.toList()
      ..sort((a, b) => a.row.orderIndex.compareTo(b.row.orderIndex));
    return WorkoutPlan(
      summary: _summaryFromRow(planRow),
      blocks: [
        for (final builder in blockList)
          WorkoutBlock(
            id: builder.row.id,
            type: parseWorkoutBlockType(builder.row.blockType),
            orderIndex: builder.row.orderIndex,
            rounds: builder.row.rounds,
            notes: builder.row.notes,
            items: [
              for (final item in builder.items)
                WorkoutBlockItem(
                  id: item.id,
                  exerciseId: item.exerciseId,
                  equipmentSubtypeId: item.equipmentSubtypeId,
                  orderIndex: item.orderIndex,
                  targetSets: item.targetSets,
                  targetRepsMin: item.targetRepsMin,
                  targetRepsMax: item.targetRepsMax,
                  targetDurationSeconds: item.targetDurationSeconds,
                  targetLoad: loadFromColumns(
                    mode: item.targetLoadMode,
                    value: item.targetLoadValue,
                    unit: item.targetLoadUnit,
                  ),
                  targetRpe: item.targetRpe,
                  restSeconds: item.restSeconds,
                ),
            ],
          ),
      ],
    );
  }

  WorkoutPlanSummary _summaryFromRow(db.WorkoutPlan row) {
    return WorkoutPlanSummary(
      id: row.id,
      name: row.name,
      dayOfWeek: row.dayOfWeek,
      targetFrequencyPerWeek: row.targetFrequencyPerWeek,
      targetMuscleGroupIds: _decodeCoverage(row.targetMuscleCoverageJson),
      notes: row.notes,
      active: row.active,
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  Set<String> _decodeCoverage(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const {};
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      throw const RepositoryInvariantException(
        'invalid_stored_value',
        'Invalid plan target muscle coverage JSON.',
      );
    }
    if (decoded is! List) {
      throw const RepositoryInvariantException(
        'invalid_stored_value',
        'Invalid plan target muscle coverage JSON.',
      );
    }
    return {
      for (final value in decoded)
        if (value is String) value,
    };
  }

  static String? _normalizeOptionalText(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

final class _BlockBuilder {
  _BlockBuilder(this.row);

  final db.WorkoutBlock row;
  final List<db.WorkoutBlockItem> items = [];
}
