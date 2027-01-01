import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/open.dart';
import 'package:zen_monkey/data/app_database.dart';

/// Instantiates the tracked schema snapshots for Drift's [SchemaVerifier].
///
/// drift_dev's generated `schema_vN.dart` helpers currently fail to compile
/// for this schema because the generated `localized_text` table defines a
/// `text` column that clashes with Drift's `Table.text`. Instead of modifying
/// generated code, this helper executes the `fixed_sql` DDL stored in the
/// committed `zen_monkey_v1.json` / `zen_monkey_v2.json` / `zen_monkey_v3.json` /
/// `zen_monkey_v4.json` / `zen_monkey_v5.json` snapshots. The
/// verifier therefore still compares the migrated database against the real v5
/// schema snapshot.
final class _SnapshotSchemaHelper implements SchemaInstantiationHelper {
  _SnapshotSchemaHelper(this._schemas);

  final Map<int, List<String>> _schemas;

  @override
  GeneratedDatabase databaseForVersion(QueryExecutor db, int version) {
    final statements = _schemas[version];
    if (statements == null) {
      throw MissingSchemaException(version, _schemas.keys.toList());
    }
    return _SnapshotDatabase(db, version, statements);
  }
}

final class _SnapshotDatabase extends GeneratedDatabase {
  _SnapshotDatabase(super.executor, this._version, this._statements);

  final int _version;
  final List<String> _statements;

  @override
  int get schemaVersion => _version;

  @override
  Iterable<TableInfo> get allTables => const [];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      for (final statement in _statements) {
        await customStatement(statement);
      }
    },
  );
}

List<String> _snapshotStatements(String path) {
  final snapshot =
      jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  final fixedSql = (snapshot['fixed_sql'] as List).cast<Map<String, dynamic>>();
  return [
    for (final entity in fixedSql)
      for (final sql in (entity['sql'] as List).cast<Map<String, dynamic>>())
        if (sql['dialect'] == 'sqlite') sql['sql'] as String,
  ];
}

void main() {
  setUpAll(() {
    if (Platform.isLinux) {
      open.overrideFor(
        OperatingSystem.linux,
        () => DynamicLibrary.open('libsqlite3.so.0'),
      );
    }
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  test(
    'schema v1 migrates to v5 preserving data, defaults, and ledger triggers',
    () async {
      final verifier = SchemaVerifier(
        _SnapshotSchemaHelper({
          1: _snapshotStatements('test/drift_schemas/zen_monkey_v1.json'),
          2: _snapshotStatements('test/drift_schemas/zen_monkey_v2.json'),
          3: _snapshotStatements('test/drift_schemas/zen_monkey_v3.json'),
          4: _snapshotStatements('test/drift_schemas/zen_monkey_v4.json'),
          5: _snapshotStatements('test/drift_schemas/zen_monkey_v5.json'),
        }),
      );
      final schema = await verifier.schemaAt(1);
      addTearDown(schema.close);

      final raw = schema.rawDatabase;
      final sleepStart =
          DateTime.utc(2026, 12, 29, 23).millisecondsSinceEpoch ~/ 1000;
      final sleepEnd =
          DateTime.utc(2026, 12, 30, 7).millisecondsSinceEpoch ~/ 1000;
      final createdAt =
          DateTime.utc(2026, 12, 30, 8).millisecondsSinceEpoch ~/ 1000;

      raw.execute(
        'INSERT INTO sleep_logs '
        '(sleep_start, sleep_end, local_night_date, duration_min, '
        'quality_score, recovery_score, notes, origin, occurred_at, '
        'created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          sleepStart,
          sleepEnd,
          '2026-12-30',
          480,
          4,
          76.5,
          'synthetic v1 night',
          'manual',
          sleepEnd,
          createdAt,
          createdAt,
        ],
      );
      raw.execute(
        'INSERT INTO sleep_logs '
        '(sleep_start, sleep_end, local_night_date, duration_min, '
        'quality_score, recovery_score, notes, origin, occurred_at, '
        'created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          sleepEnd,
          sleepEnd + 25200,
          '2026-12-31',
          420,
          2,
          150.0,
          null,
          'manual',
          sleepEnd + 25200,
          createdAt,
          createdAt,
        ],
      );

      raw.execute(
        'INSERT INTO goals '
        '(goal_type, title, target_value, current_value, unit, period, '
        'period_start, period_end, active, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'habit',
          'Weekly hydration',
          5,
          3,
          null,
          'week',
          '2026-12-28',
          '2027-01-03',
          1,
          createdAt,
          createdAt,
        ],
      );
      raw.execute(
        'INSERT INTO goals '
        '(goal_type, title, target_value, current_value, unit, period, '
        'period_start, period_end, active, created_at, updated_at) '
        'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        [
          'trend',
          'Stability level',
          60,
          30,
          null,
          'month',
          '2026-12-01',
          '2026-12-31',
          0,
          createdAt,
          createdAt,
        ],
      );

      raw.execute(
        'INSERT INTO zen_transactions '
        '(kind, amount, source_event_id, note, local_date, created_at, '
        'balance_after) VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['workout', 20, 'migration:test:1', null, '2026-12-30', createdAt, 20],
      );

      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 5);
      expect(db.schemaVersion, 5);

      final sleeps = await db.select(db.sleepLogs).get();
      expect(sleeps, hasLength(2));
      final preserved = sleeps.singleWhere(
        (row) => row.notes == 'synthetic v1 night',
      );
      expect(preserved.sleepStart.toUtc(), DateTime.utc(2026, 12, 29, 23));
      expect(preserved.sleepEnd.toUtc(), DateTime.utc(2026, 12, 30, 7));
      expect(preserved.localNightDate, '2026-12-30');
      expect(preserved.durationMin, 480);
      expect(preserved.qualityScore, 4);
      expect(preserved.recoveryFeeling, isNull);
      expect(preserved.recoveryScore, 76.5);
      final cleared = sleeps.singleWhere((row) => row.notes == null);
      expect(cleared.durationMin, 420);
      expect(cleared.qualityScore, 2);
      expect(cleared.recoveryFeeling, isNull);
      expect(
        cleared.recoveryScore,
        isNull,
        reason: 'v1 out-of-range recovery cache is cleared by the migration',
      );

      final goals = await db.select(db.goals).get();
      expect(goals, hasLength(2));
      final active = goals.singleWhere(
        (row) => row.title == 'Weekly hydration',
      );
      expect(active.goalType, 'habit');
      expect(active.metricKey, isNull);
      expect(active.recurrence, 'once');
      expect(active.status, 'active');
      expect(active.completedAt, isNull);
      expect(active.active, isTrue);
      expect(active.targetValue, 5);
      expect(active.currentValue, 3);
      expect(active.period, 'week');
      expect(active.periodStart, '2026-12-28');
      expect(active.periodEnd, '2027-01-03');
      final inactive = goals.singleWhere(
        (row) => row.title == 'Stability level',
      );
      expect(inactive.goalType, 'trend');
      expect(inactive.metricKey, isNull);
      expect(inactive.recurrence, 'once');
      expect(inactive.status, 'archived');
      expect(inactive.completedAt, isNull);
      expect(inactive.active, isFalse);
      expect(inactive.targetValue, 60);

      final triggerNames =
          (await db
                  .customSelect(
                    "SELECT name FROM sqlite_master WHERE type = 'trigger'",
                  )
                  .get())
              .map((row) => row.read<String>('name'))
              .toSet();
      expect(
        triggerNames,
        containsAll([
          'zen_transactions_no_update',
          'zen_transactions_no_delete',
        ]),
      );
      final ledger = await db.select(db.zenTransactions).getSingle();
      expect(ledger.amount, 20);
      var threw = false;
      try {
        await (db.update(db.zenTransactions)
              ..where((row) => row.id.equals(ledger.id)))
            .write(const ZenTransactionsCompanion(note: Value('changed')));
      } catch (_) {
        threw = true;
      }
      expect(
        threw,
        isTrue,
        reason: 'append-only update trigger must survive the migration',
      );

      threw = false;
      try {
        await db
            .into(db.sleepLogs)
            .insert(
              SleepLogsCompanion.insert(
                sleepStart: DateTime.utc(2026, 12, 30, 23),
                sleepEnd: DateTime.utc(2026, 12, 31, 7),
                localNightDate: '2026-12-31',
                recoveryFeeling: const Value(6),
                occurredAt: DateTime.utc(2026, 12, 31, 7),
              ),
            );
      } catch (_) {
        threw = true;
      }
      expect(
        threw,
        isTrue,
        reason: 'new recovery-feeling CHECK must apply after migration',
      );
      expect(await db.select(db.ownerImportEntries).get(), isEmpty);
    },
  );

  test(
    'schema v2 migrates to v5 preserving profile, weight, and owner-import state',
    () async {
      final verifier = SchemaVerifier(
        _SnapshotSchemaHelper({
          2: _snapshotStatements('test/drift_schemas/zen_monkey_v2.json'),
          3: _snapshotStatements('test/drift_schemas/zen_monkey_v3.json'),
          4: _snapshotStatements('test/drift_schemas/zen_monkey_v4.json'),
          5: _snapshotStatements('test/drift_schemas/zen_monkey_v5.json'),
        }),
      );
      final schema = await verifier.schemaAt(2);
      addTearDown(schema.close);

      final when = DateTime.utc(2026, 12, 30, 9).millisecondsSinceEpoch ~/ 1000;
      schema.rawDatabase.execute(
        "INSERT INTO user_profiles (name) VALUES ('Synthetic v2 profile')",
      );
      schema.rawDatabase.execute(
        'INSERT INTO weight_logs '
        '(local_date, weight_value, weight_unit, origin, occurred_at, '
        'created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['2026-12-30', 82.4, 'kg', 'manual', when, when, when],
      );

      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 5);
      expect(db.schemaVersion, 5);

      final profiles = await db.select(db.userProfiles).get();
      expect(profiles.map((row) => row.name), ['Synthetic v2 profile']);
      final weights = await db.select(db.weightLogs).get();
      expect(weights.single.weightValue, 82.4);
      expect(weights.single.bodyFatPct, isNull);
      expect(weights.single.muscleDensityRating, isNull);
      expect(await db.select(db.ownerImportEntries).get(), isEmpty);

      final ledgerTriggers =
          (await db
                  .customSelect(
                    "SELECT name FROM sqlite_master WHERE type = 'trigger'",
                  )
                  .get())
              .map((row) => row.read<String>('name'))
              .toSet();
      expect(
        ledgerTriggers,
        containsAll([
          'zen_transactions_no_update',
          'zen_transactions_no_delete',
        ]),
      );
    },
  );

  test(
    'schema v3 migrates to v5 adding body-composition, timing, and rep tables',
    () async {
      final verifier = SchemaVerifier(
        _SnapshotSchemaHelper({
          3: _snapshotStatements('test/drift_schemas/zen_monkey_v3.json'),
          4: _snapshotStatements('test/drift_schemas/zen_monkey_v4.json'),
          5: _snapshotStatements('test/drift_schemas/zen_monkey_v5.json'),
        }),
      );
      final schema = await verifier.schemaAt(3);
      addTearDown(schema.close);

      final when = DateTime.utc(2026, 12, 30, 9).millisecondsSinceEpoch ~/ 1000;
      schema.rawDatabase.execute(
        'INSERT INTO weight_logs '
        '(local_date, weight_value, weight_unit, origin, occurred_at, '
        'created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
        ['2026-12-30', 82.4, 'kg', 'manual', when, when, when],
      );

      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 5);
      expect(db.schemaVersion, 5);

      final weights = await db.select(db.weightLogs).get();
      expect(weights.single.weightValue, 82.4);
      expect(weights.single.bodyFatPct, isNull);
      expect(weights.single.muscleDensityRating, isNull);

      var threw = false;
      try {
        await (db.update(db.weightLogs)
              ..where((table) => table.id.equals(weights.single.id)))
            .write(const WeightLogsCompanion(bodyFatPct: Value(81)));
      } catch (_) {
        threw = true;
      }
      expect(
        threw,
        isTrue,
        reason: 'body-fat CHECK must apply after migration',
      );
    },
  );

  test('schema v4 migrates to v5 adding set timing and rep timings while '
      'preserving workout rows', () async {
    final verifier = SchemaVerifier(
      _SnapshotSchemaHelper({
        4: _snapshotStatements('test/drift_schemas/zen_monkey_v4.json'),
        5: _snapshotStatements('test/drift_schemas/zen_monkey_v5.json'),
      }),
    );
    final schema = await verifier.schemaAt(4);
    addTearDown(schema.close);

    final when = DateTime.utc(2026, 12, 30, 9).millisecondsSinceEpoch ~/ 1000;
    final completedAt =
        DateTime.utc(2026, 12, 30, 9, 30).millisecondsSinceEpoch ~/ 1000;
    schema.rawDatabase.execute(
      "INSERT INTO equipment_families (id, display_name_key) "
      "VALUES ('free_weights', 'equipment.family.free_weights')",
    );
    schema.rawDatabase.execute(
      "INSERT INTO equipment_subtypes (id, family_id, display_name_key) "
      "VALUES ('barbell', 'free_weights', 'equipment.subtype.barbell')",
    );
    schema.rawDatabase.execute(
      'INSERT INTO exercise_entries '
      '(id, source_id, source_name, source_ref, canonical_name_key, '
      'exercise_class, training_category, movement_pattern, '
      'primary_equipment_subtype_id, summary_key, technique_summary_key, '
      'review_state, last_reviewed) '
      "VALUES ('Barbell_Bench_Press', 'Barbell_Bench_Press', "
      "'Barbell Bench Press', 'free-exercise-db@a304abf2', "
      "'exercise.barbell_bench_press', 'compound', 'strength', "
      "'horizontal_push', 'barbell', "
      "'wiki.exercise.barbell_bench_press.summary', "
      "'wiki.exercise.barbell_bench_press.technique', 'reviewed', "
      "'2026-12-30')",
    );
    schema.rawDatabase.execute(
      'INSERT INTO workout_logs '
      '(kind, local_date, duration_min, origin, created_at, updated_at) '
      "VALUES ('strength', '2026-12-30', 45, 'manual', ?, ?)",
      [when, when],
    );
    schema.rawDatabase.execute(
      'INSERT INTO workout_set_logs '
      '(workout_log_id, exercise_id, set_index, local_date, reps, '
      'load_mode, completed_at, origin, created_at, updated_at) '
      "VALUES (1, 'Barbell_Bench_Press', 0, '2026-12-30', 8, 'none', ?, "
      "'manual', ?, ?)",
      [completedAt, when, when],
    );

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, 5);
    expect(db.schemaVersion, 5);

    final sets = await db.select(db.workoutSetLogs).get();
    expect(sets, hasLength(1));
    final preserved = sets.single;
    expect(preserved.exerciseId, 'Barbell_Bench_Press');
    expect(preserved.reps, 8);
    expect(preserved.completedAt?.toUtc(), DateTime.utc(2026, 12, 30, 9, 30));
    expect(
      preserved.timingActiveMs,
      isNull,
      reason: 'pre-v5 rows migrate without fabricated timing',
    );
    expect(preserved.origin, 'manual');

    final sessions = await db.select(db.workoutLogs).get();
    expect(sessions.single.durationMin, 45);

    // The new rep-timing table starts empty; existing data is not backfilled.
    expect(await db.select(db.workoutRepTimings).get(), isEmpty);

    // The new >= 0 and completed-only timing checks apply after migration.
    var threw = false;
    try {
      await (db.update(db.workoutSetLogs)
            ..where((table) => table.id.equals(preserved.id)))
          .write(const WorkoutSetLogsCompanion(timingActiveMs: Value(-1)));
    } catch (_) {
      threw = true;
    }
    expect(
      threw,
      isTrue,
      reason: 'timing_active_ms >= 0 CHECK must apply after migration',
    );

    threw = false;
    try {
      await db
          .into(db.workoutSetLogs)
          .insert(
            WorkoutSetLogsCompanion.insert(
              workoutLogId: 1,
              exerciseId: 'Barbell_Bench_Press',
              setIndex: 1,
              localDate: '2026-12-30',
              reps: const Value(8),
              timingActiveMs: const Value(500),
            ),
          );
    } catch (_) {
      threw = true;
    }
    expect(
      threw,
      isTrue,
      reason: 'completed-only timing CHECK must apply after migration',
    );

    // Valid timing (including recorded zero) and rep rows can be stored.
    final timedId = await db
        .into(db.workoutSetLogs)
        .insert(
          WorkoutSetLogsCompanion.insert(
            workoutLogId: 1,
            exerciseId: 'Barbell_Bench_Press',
            setIndex: 2,
            localDate: '2026-12-30',
            reps: const Value(2),
            completedAt: Value(DateTime.utc(2026, 12, 30, 9, 35)),
            timingActiveMs: const Value(0),
          ),
        );
    final timed = await (db.select(
      db.workoutSetLogs,
    )..where((table) => table.setIndex.equals(2))).getSingle();
    expect(timed.timingActiveMs, 0);

    await db
        .into(db.workoutRepTimings)
        .insert(
          WorkoutRepTimingsCompanion.insert(
            setLogId: timedId,
            repIndex: 0,
            activeMs: 0,
          ),
        );
    await db
        .into(db.workoutRepTimings)
        .insert(
          WorkoutRepTimingsCompanion.insert(
            setLogId: timedId,
            repIndex: 1,
            activeMs: 650,
          ),
        );
    final reps = await (db.select(
      db.workoutRepTimings,
    )..orderBy([(table) => OrderingTerm.asc(table.repIndex)])).get();
    expect(reps, hasLength(2));
    expect(reps.first.activeMs, 0);
    expect(reps.last.activeMs, 650);

    threw = false;
    try {
      await db
          .into(db.workoutRepTimings)
          .insert(
            WorkoutRepTimingsCompanion.insert(
              setLogId: timedId,
              repIndex: 0,
              activeMs: 100,
            ),
          );
    } catch (_) {
      threw = true;
    }
    expect(
      threw,
      isTrue,
      reason: 'unique (set_log_id, rep_index) must apply after migration',
    );

    threw = false;
    try {
      await db
          .into(db.workoutRepTimings)
          .insert(
            WorkoutRepTimingsCompanion.insert(
              setLogId: timedId,
              repIndex: 2,
              activeMs: -1,
            ),
          );
    } catch (_) {
      threw = true;
    }
    expect(
      threw,
      isTrue,
      reason: 'rep active_ms >= 0 CHECK must apply after migration',
    );

    // Deleting the set cascades to rep rows.
    await (db.delete(
      db.workoutSetLogs,
    )..where((table) => table.id.equals(timedId))).go();
    expect(await db.select(db.workoutRepTimings).get(), isEmpty);
  });
}
