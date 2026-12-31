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
/// `zen_monkey_v4.json` snapshots. The
/// verifier therefore still compares the migrated database against the real v2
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
    'schema v1 migrates to v4 preserving data, defaults, and ledger triggers',
    () async {
      final verifier = SchemaVerifier(
        _SnapshotSchemaHelper({
          1: _snapshotStatements('test/drift_schemas/zen_monkey_v1.json'),
          2: _snapshotStatements('test/drift_schemas/zen_monkey_v2.json'),
          3: _snapshotStatements('test/drift_schemas/zen_monkey_v3.json'),
          4: _snapshotStatements('test/drift_schemas/zen_monkey_v4.json'),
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

      await verifier.migrateAndValidate(db, 4);
      expect(db.schemaVersion, 4);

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
    'schema v2 migrates to v4 preserving profile, weight, and owner-import state',
    () async {
      final verifier = SchemaVerifier(
        _SnapshotSchemaHelper({
          2: _snapshotStatements('test/drift_schemas/zen_monkey_v2.json'),
          3: _snapshotStatements('test/drift_schemas/zen_monkey_v3.json'),
          4: _snapshotStatements('test/drift_schemas/zen_monkey_v4.json'),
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

      await verifier.migrateAndValidate(db, 4);
      expect(db.schemaVersion, 4);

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
    'schema v3 migrates to v4 adding body-composition columns and checks',
    () async {
      final verifier = SchemaVerifier(
        _SnapshotSchemaHelper({
          3: _snapshotStatements('test/drift_schemas/zen_monkey_v3.json'),
          4: _snapshotStatements('test/drift_schemas/zen_monkey_v4.json'),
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

      await verifier.migrateAndValidate(db, 4);
      expect(db.schemaVersion, 4);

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
}
