/// Drift-backed workout session and completed-set repository.
///
/// Sessions and sets are explicit local actions over schema v5
/// `workout_logs` / `workout_set_logs` / `workout_rep_timings`. Actuals are
/// stored as entered and are never reconstructed from targets. Imported rows
/// keep their origin and are not excluded or rewarded here; the economy domain
/// owns that decision. No coin/milestone/streak or analytics calculation runs
/// in this repository. Automatic set timing is stored only for completed new
/// sets; updates preserve existing timing and clear it when made incomplete.
library;

import 'package:drift/drift.dart';

import '../../domain/workout/workout_validation.dart';
import '../app_database.dart' as db;
import 'drift_exercise_reference_seeder.dart';
import 'exercise_reference_catalog.dart';
import 'local_day.dart';
import 'repository_types.dart';
import 'workout_mapping.dart';
import 'workout_session_repository.dart';
import 'workout_types.dart';

/// Production [WorkoutSessionRepository] over `workout_logs` + sets.
final class DriftWorkoutSessionRepository implements WorkoutSessionRepository {
  /// Creates the repository with the shared local-day service and approved
  /// canonical exercise catalog.
  DriftWorkoutSessionRepository(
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
  Stream<List<WorkoutSession>> watchSessions({
    required LocalDateRange dateRange,
    WorkoutKind? kind,
  }) {
    final query = _database.select(_database.workoutLogs);
    final start = dateRange.start.iso8601;
    final end = dateRange.end.iso8601;
    query.where((table) {
      var expression =
          table.localDate.isBiggerOrEqualValue(start) &
          table.localDate.isSmallerOrEqualValue(end);
      if (kind != null) {
        expression = expression & table.kind.equals(workoutKindToken(kind));
      }
      return expression;
    });
    query.orderBy([
      (table) => OrderingTerm.asc(table.localDate),
      (table) => OrderingTerm.asc(table.id),
    ]);
    return query.watch().map(
      (rows) => rows.map(_sessionFromRow).toList(growable: false),
    );
  }

  @override
  Stream<WorkoutSessionDetail?> watchSession(int sessionId) {
    return _sessionJoin(sessionId).watch().map(_detailFromRows);
  }

  @override
  Future<WorkoutSessionDetail?> readSession(int sessionId) async {
    final rows = await _sessionJoin(sessionId).get();
    return _detailFromRows(rows);
  }

  @override
  Future<WorkoutSet?> latestCompletedSetForExercise({
    required String exerciseId,
    LoadMode? preferredLoadMode,
    int? excludeSessionId,
  }) async {
    if (preferredLoadMode != null) {
      final preferred = await _latestCompletedSetRow(
        exerciseId: exerciseId,
        loadMode: preferredLoadMode,
        excludeSessionId: excludeSessionId,
      );
      if (preferred != null) return _readSetWithRepTimings(preferred);
    }
    final fallback = await _latestCompletedSetRow(
      exerciseId: exerciseId,
      excludeSessionId: excludeSessionId,
    );
    return fallback == null ? null : _readSetWithRepTimings(fallback);
  }

  Future<db.WorkoutSetLog?> _latestCompletedSetRow({
    required String exerciseId,
    LoadMode? loadMode,
    int? excludeSessionId,
  }) async {
    final query = _database.select(_database.workoutSetLogs)
      ..where((table) {
        var expression =
            table.exerciseId.equals(exerciseId) & table.completedAt.isNotNull();
        if (loadMode != null) {
          expression =
              expression & table.loadMode.equals(loadModeToken(loadMode));
        }
        if (excludeSessionId != null) {
          expression =
              expression & table.workoutLogId.equals(excludeSessionId).not();
        }
        return expression;
      })
      ..orderBy([
        (table) => OrderingTerm.desc(table.localDate),
        (table) => OrderingTerm.desc(table.completedAt),
        (table) => OrderingTerm.desc(table.id),
      ])
      ..limit(1);
    final rows = await query.get();
    return rows.isEmpty ? null : rows.single;
  }

  @override
  Future<List<RecentCompletedExercise>> recentCompletedExercises({
    int limit = 3,
    int? excludeSessionId,
  }) async {
    if (limit <= 0) return const [];
    final query = _database.select(_database.workoutSetLogs)
      ..where((table) {
        var expression = table.completedAt.isNotNull();
        if (excludeSessionId != null) {
          expression =
              expression & table.workoutLogId.equals(excludeSessionId).not();
        }
        return expression;
      })
      ..orderBy([
        (table) => OrderingTerm.desc(table.localDate),
        (table) => OrderingTerm.desc(table.completedAt),
        (table) => OrderingTerm.desc(table.id),
      ]);
    final rows = await query.get();
    final seen = <String>{};
    final result = <RecentCompletedExercise>[];
    for (final row in rows) {
      if (!seen.add(row.exerciseId)) continue;
      result.add(
        RecentCompletedExercise(
          exerciseId: row.exerciseId,
          lastLocalDate: _readLocalDate(row.localDate),
          lastCompletedAtUtc: row.completedAt!.toUtc(),
        ),
      );
      if (result.length >= limit) break;
    }
    return List.unmodifiable(result);
  }

  @override
  Future<int> recordSession(WorkoutSessionDraft draft) async {
    validateWorkoutSessionDraft(draft);
    if (draft.planId != null) await _requirePlan(draft.planId!);
    final now = _localDay.nowUtc().toUtc();
    return _database
        .into(_database.workoutLogs)
        .insert(
          db.WorkoutLogsCompanion.insert(
            planId: Value(draft.planId),
            kind: workoutKindToken(draft.kind),
            localDate: draft.localDate.iso8601,
            startedAtUtc: Value(draft.startedAtUtc?.toUtc()),
            durationMin: Value(draft.durationMin),
            effortTier: Value(
              draft.effortTier == null
                  ? null
                  : effortTierToken(draft.effortTier!),
            ),
            rpe: Value(draft.rpe),
            notes: Value(_normalizeOptionalText(draft.notes)),
            origin: Value(recordOriginToken(draft.origin)),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  @override
  Future<void> updateSession(int sessionId, WorkoutSessionDraft draft) async {
    validateWorkoutSessionDraft(draft);
    final existing = await _requireSessionRow(sessionId);
    if (draft.planId != null) await _requirePlan(draft.planId!);
    final now = _localDay.nowUtc().toUtc();
    await (_database.update(
      _database.workoutLogs,
    )..where((table) => table.id.equals(sessionId))).write(
      db.WorkoutLogsCompanion(
        planId: Value(draft.planId),
        kind: Value(workoutKindToken(draft.kind)),
        localDate: Value(draft.localDate.iso8601),
        startedAtUtc: Value(draft.startedAtUtc?.toUtc()),
        durationMin: Value(draft.durationMin),
        effortTier: Value(
          draft.effortTier == null ? null : effortTierToken(draft.effortTier!),
        ),
        rpe: Value(draft.rpe),
        notes: Value(_normalizeOptionalText(draft.notes)),
        origin: Value(recordOriginToken(draft.origin)),
        updatedAt: Value(now),
      ),
    );
    // `existing` is read to enforce the not-found invariant; createdAt is
    // intentionally preserved by not writing it.
    assert(existing.id == sessionId);
  }

  @override
  Future<void> deleteSession(int sessionId) async {
    await (_database.delete(
      _database.workoutLogs,
    )..where((table) => table.id.equals(sessionId))).go();
  }

  @override
  Future<int> logSet(WorkoutSetDraft draft) async {
    validateWorkoutSetDraft(draft);
    final session = await _requireSessionRow(draft.workoutLogId);
    await _ensureApprovedExercise(draft.exerciseId);
    await _validateSetPlacement(
      session: session,
      exerciseId: draft.exerciseId,
      blockItemId: draft.blockItemId,
      roundIndex: draft.roundIndex,
    );
    final load = loadToColumns(draft.load);
    final now = _localDay.nowUtc().toUtc();
    final repTimings = _repTimingsToPersist(draft);
    return _database.transaction(() async {
      final setId = await _database
          .into(_database.workoutSetLogs)
          .insert(
            db.WorkoutSetLogsCompanion.insert(
              workoutLogId: draft.workoutLogId,
              blockItemId: Value(draft.blockItemId),
              roundIndex: Value(draft.roundIndex),
              exerciseId: draft.exerciseId,
              setIndex: draft.setIndex,
              localDate: draft.localDate.iso8601,
              reps: Value(draft.reps),
              durationSeconds: Value(draft.durationSeconds),
              loadMode: Value(load.mode),
              loadValue: Value(load.value),
              loadUnit: Value(load.unit),
              rpe: Value(draft.rpe),
              completedAt: Value(draft.completedAtUtc?.toUtc()),
              timingActiveMs: Value(draft.timingActiveMs),
              origin: Value(recordOriginToken(draft.origin)),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      for (final timing in repTimings) {
        await _database
            .into(_database.workoutRepTimings)
            .insert(
              db.WorkoutRepTimingsCompanion.insert(
                setLogId: setId,
                repIndex: timing.repIndex,
                activeMs: timing.activeMs,
              ),
            );
      }
      return setId;
    });
  }

  @override
  Future<void> updateSet(int setId, WorkoutSetDraft draft) async {
    validateWorkoutSetDraft(draft);
    final existing = await (_database.select(
      _database.workoutSetLogs,
    )..where((table) => table.id.equals(setId))).getSingleOrNull();
    if (existing == null) {
      throw RepositoryInvariantException(
        'set_not_found',
        'Workout set $setId does not exist.',
      );
    }
    final session = await _requireSessionRow(draft.workoutLogId);
    await _ensureApprovedExercise(draft.exerciseId);
    await _validateSetPlacement(
      session: session,
      exerciseId: draft.exerciseId,
      blockItemId: draft.blockItemId,
      roundIndex: draft.roundIndex,
    );
    final load = loadToColumns(draft.load);
    final now = _localDay.nowUtc().toUtc();
    final clearsTiming = draft.completedAtUtc == null;
    // F-027 invariant: stored rep rows must match the saved rep count. Editing
    // reps on a completed set preserves timing but removes rep rows when they
    // would no longer match; repeat edits with the same count are preserved.
    final existingRepRows = await (_database.select(
      _database.workoutRepTimings,
    )..where((table) => table.setLogId.equals(setId))).get();
    final keepsRepRows =
        !clearsTiming &&
        draft.reps != null &&
        draft.reps == existing.reps &&
        existingRepRows.length == draft.reps;
    await _database.transaction(() async {
      await (_database.update(
        _database.workoutSetLogs,
      )..where((table) => table.id.equals(setId))).write(
        db.WorkoutSetLogsCompanion(
          workoutLogId: Value(draft.workoutLogId),
          blockItemId: Value(draft.blockItemId),
          roundIndex: Value(draft.roundIndex),
          exerciseId: Value(draft.exerciseId),
          setIndex: Value(draft.setIndex),
          localDate: Value(draft.localDate.iso8601),
          reps: Value(draft.reps),
          durationSeconds: Value(draft.durationSeconds),
          loadMode: Value(load.mode),
          loadValue: Value(load.value),
          loadUnit: Value(load.unit),
          rpe: Value(draft.rpe),
          completedAt: Value(draft.completedAtUtc?.toUtc()),
          // Updates never create or replace automatic timing: a completed
          // update leaves the stored value untouched, while an incomplete
          // update clears it. Existing incomplete sets stay untimed.
          timingActiveMs: clearsTiming
              ? const Value<int?>(null)
              : const Value<int?>.absent(),
          origin: Value(recordOriginToken(draft.origin)),
          updatedAt: Value(now),
        ),
      );
      if (!keepsRepRows) {
        await (_database.delete(
          _database.workoutRepTimings,
        )..where((table) => table.setLogId.equals(setId))).go();
      }
    });
  }

  @override
  Future<void> markSetCompleted(
    int setId, {
    required DateTime completedAtUtc,
  }) async {
    final existing = await (_database.select(
      _database.workoutSetLogs,
    )..where((table) => table.id.equals(setId))).getSingleOrNull();
    if (existing == null) {
      throw RepositoryInvariantException(
        'set_not_found',
        'Workout set $setId does not exist.',
      );
    }
    final now = _localDay.nowUtc().toUtc();
    await (_database.update(
      _database.workoutSetLogs,
    )..where((table) => table.id.equals(setId))).write(
      db.WorkoutSetLogsCompanion(
        completedAt: Value(completedAtUtc.toUtc()),
        updatedAt: Value(now),
      ),
    );
  }

  @override
  Future<void> deleteSet(int setId) async {
    await (_database.delete(
      _database.workoutSetLogs,
    )..where((table) => table.id.equals(setId))).go();
  }

  Selectable<TypedResult> _sessionJoin(int sessionId) {
    return _database.select(_database.workoutLogs).join([
      leftOuterJoin(
        _database.workoutSetLogs,
        _database.workoutSetLogs.workoutLogId.equalsExp(
          _database.workoutLogs.id,
        ),
      ),
      leftOuterJoin(
        _database.workoutRepTimings,
        _database.workoutRepTimings.setLogId.equalsExp(
          _database.workoutSetLogs.id,
        ),
      ),
    ])..where(_database.workoutLogs.id.equals(sessionId));
  }

  WorkoutSessionDetail? _detailFromRows(List<TypedResult> rows) {
    if (rows.isEmpty) return null;
    final sessionRow = rows.first.readTable(_database.workoutLogs);
    final setRows = <int, db.WorkoutSetLog>{};
    final repsBySet = <int, List<WorkoutSetRepTiming>>{};
    for (final row in rows) {
      final setRow = row.readTableOrNull(_database.workoutSetLogs);
      if (setRow == null) continue;
      setRows.putIfAbsent(setRow.id, () => setRow);
      final repRow = row.readTableOrNull(_database.workoutRepTimings);
      if (repRow != null) {
        repsBySet
            .putIfAbsent(setRow.id, () => [])
            .add(_repTimingFromRow(repRow));
      }
    }
    final sets = [
      for (final row in setRows.values)
        _setFromRow(row, repTimings: repsBySet[row.id] ?? const []),
    ];
    sets.sort(_compareSets);
    return WorkoutSessionDetail(
      session: _sessionFromRow(sessionRow),
      sets: List.unmodifiable(sets),
    );
  }

  WorkoutSession _sessionFromRow(db.WorkoutLog row) {
    return WorkoutSession(
      id: row.id,
      planId: row.planId,
      kind: parseWorkoutKind(row.kind),
      localDate: _readLocalDate(row.localDate),
      startedAtUtc: row.startedAtUtc?.toUtc(),
      durationMin: row.durationMin,
      effortTier: row.effortTier == null
          ? null
          : parseEffortTier(row.effortTier!),
      rpe: row.rpe,
      notes: row.notes,
      origin: parseRecordOrigin(row.origin),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  Future<WorkoutSet> _readSetWithRepTimings(db.WorkoutSetLog row) async {
    final repRows =
        await (_database.select(_database.workoutRepTimings)
              ..where((table) => table.setLogId.equals(row.id))
              ..orderBy([(table) => OrderingTerm.asc(table.repIndex)]))
            .get();
    return _setFromRow(
      row,
      repTimings: [for (final rep in repRows) _repTimingFromRow(rep)],
    );
  }

  WorkoutSetRepTiming _repTimingFromRow(db.WorkoutRepTiming row) {
    return WorkoutSetRepTiming(
      id: row.id,
      setLogId: row.setLogId,
      repIndex: row.repIndex,
      activeMs: row.activeMs,
    );
  }

  /// Rep rows are stored only for a completed new set whose timing was
  /// started, whose saved reps are positive, and whose mark count equals reps.
  /// A mismatch or missing reps keeps set timing but omits every rep row.
  List<WorkoutRepTimingDraft> _repTimingsToPersist(WorkoutSetDraft draft) {
    final reps = draft.reps;
    if (draft.completedAtUtc == null ||
        draft.timingActiveMs == null ||
        reps == null ||
        reps <= 0 ||
        draft.repTimings.length != reps) {
      return const [];
    }
    return draft.repTimings;
  }

  WorkoutSet _setFromRow(
    db.WorkoutSetLog row, {
    List<WorkoutSetRepTiming> repTimings = const [],
  }) {
    final sortedReps = [...repTimings]
      ..sort((a, b) => a.repIndex.compareTo(b.repIndex));
    return WorkoutSet(
      id: row.id,
      workoutLogId: row.workoutLogId,
      blockItemId: row.blockItemId,
      roundIndex: row.roundIndex,
      exerciseId: row.exerciseId,
      setIndex: row.setIndex,
      localDate: _readLocalDate(row.localDate),
      reps: row.reps,
      durationSeconds: row.durationSeconds,
      load: loadFromColumns(
        mode: row.loadMode,
        value: row.loadValue,
        unit: row.loadUnit,
      ),
      rpe: row.rpe,
      completedAtUtc: row.completedAt?.toUtc(),
      origin: parseRecordOrigin(row.origin),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
      timingActiveMs: row.timingActiveMs,
      repTimings: List.unmodifiable(sortedReps),
    );
  }

  int _compareSets(WorkoutSet a, WorkoutSet b) {
    final aBlock = a.blockItemId;
    final bBlock = b.blockItemId;
    if (aBlock != null && bBlock == null) return -1;
    if (aBlock == null && bBlock != null) return 1;
    if (aBlock != null && bBlock != null) {
      final byBlock = aBlock.compareTo(bBlock);
      if (byBlock != 0) return byBlock;
    }
    final byRound = (a.roundIndex ?? -1).compareTo(b.roundIndex ?? -1);
    if (byRound != 0) return byRound;
    final bySetIndex = a.setIndex.compareTo(b.setIndex);
    if (bySetIndex != 0) return bySetIndex;
    return a.id.compareTo(b.id);
  }

  Future<db.WorkoutLog> _requireSessionRow(int sessionId) async {
    final row = await (_database.select(
      _database.workoutLogs,
    )..where((table) => table.id.equals(sessionId))).getSingleOrNull();
    if (row == null) {
      throw RepositoryInvariantException(
        'session_not_found',
        'Workout session $sessionId does not exist.',
      );
    }
    return row;
  }

  Future<void> _requirePlan(int planId) async {
    final row = await (_database.select(
      _database.workoutPlans,
    )..where((table) => table.id.equals(planId))).getSingleOrNull();
    if (row == null) {
      throw RepositoryInvariantException(
        'plan_not_found',
        'Workout plan $planId does not exist.',
      );
    }
  }

  Future<void> _ensureApprovedExercise(String exerciseId) async {
    final data = await _exerciseReferences.load();
    if (!data.exercisesById.containsKey(exerciseId)) {
      throw RepositoryInvariantException(
        'exercise_unknown',
        'Exercise $exerciseId is not an approved canonical exercise.',
      );
    }
    await _seeder.ensureExercise(exerciseId);
  }

  Future<void> _validateSetPlacement({
    required db.WorkoutLog session,
    required String exerciseId,
    required int? blockItemId,
    required int? roundIndex,
  }) async {
    if (blockItemId == null) {
      if (roundIndex != null) {
        throw const RepositoryInvariantException(
          'set_round_requires_block_item',
          'Round index requires a planned block item.',
        );
      }
      return;
    }
    final row =
        await (_database.select(_database.workoutBlockItems).join([
              innerJoin(
                _database.workoutBlocks,
                _database.workoutBlocks.id.equalsExp(
                  _database.workoutBlockItems.blockId,
                ),
              ),
            ])..where(_database.workoutBlockItems.id.equals(blockItemId)))
            .getSingleOrNull();
    if (row == null) {
      throw RepositoryInvariantException(
        'set_block_item_not_found',
        'Block item $blockItemId does not exist.',
      );
    }
    final item = row.readTable(_database.workoutBlockItems);
    final block = row.readTable(_database.workoutBlocks);
    if (session.planId == null || block.planId != session.planId) {
      throw const RepositoryInvariantException(
        'set_block_item_plan_mismatch',
        'Block item does not belong to this session plan.',
      );
    }
    if (item.exerciseId != exerciseId) {
      throw RepositoryInvariantException(
        'set_exercise_mismatch',
        'Set exercise $exerciseId does not match its block item '
            '${item.exerciseId}.',
      );
    }
    final blockType = parseWorkoutBlockType(block.blockType);
    if (blockType == WorkoutBlockType.straight) {
      if (roundIndex != null) {
        throw const RepositoryInvariantException(
          'set_round_index_not_allowed',
          'A straight block set must not carry a round index.',
        );
      }
      return;
    }
    if (roundIndex == null) {
      throw const RepositoryInvariantException(
        'set_round_required',
        'A superset/circuit set must record its round index.',
      );
    }
    final rounds = block.rounds;
    if (rounds == null || roundIndex < 0 || roundIndex >= rounds) {
      throw const RepositoryInvariantException(
        'set_round_index_invalid',
        'Round index must be within the block rounds.',
      );
    }
  }

  LocalDate _readLocalDate(String value) {
    final parsed = LocalDate.tryParse(value);
    if (parsed == null) {
      throw RepositoryInvariantException(
        'invalid_stored_value',
        'Invalid stored local date "$value".',
      );
    }
    return parsed;
  }

  static String? _normalizeOptionalText(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
