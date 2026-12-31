import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'hydration_repository.dart';
import 'local_day.dart';
import 'repository_types.dart';

/// Drift-backed production implementation of [HydrationRepository] over
/// schema v2's `water_logs` table.
///
/// The repository validates positive cups and that the captured local date
/// matches the shared D-07 local-day service's projection of the event UTC
/// instant. Daily cup totals are a source-row aggregate; the repository does
/// not compare the total against the profile target or award any reward.
class DriftHydrationRepository implements HydrationRepository {
  /// Creates the repository over [database] and the injected D-07 date service.
  DriftHydrationRepository(this._database, this._localDay);

  final db.AppDatabase _database;
  final LocalDayService _localDay;

  @override
  Stream<List<WaterLog>> watchLogs({required LocalDateRange range}) {
    final query = _database.select(_database.waterLogs)
      ..where(
        (table) => table.localDate.isBetweenValues(
          range.start.iso8601,
          range.end.iso8601,
        ),
      )
      ..orderBy([
        (table) => OrderingTerm.asc(table.occurredAt),
        (table) => OrderingTerm.asc(table.id),
      ]);
    return query.watch().map((rows) => [for (final row in rows) _map(row)]);
  }

  @override
  Stream<HydrationDay> watchDay(LocalDate localDate) {
    final query = _database.select(_database.waterLogs)
      ..where((table) => table.localDate.equals(localDate.iso8601))
      ..orderBy([
        (table) => OrderingTerm.asc(table.occurredAt),
        (table) => OrderingTerm.asc(table.id),
      ]);
    return query.watch().map((rows) {
      final logs = [for (final row in rows) _map(row)];
      var totalCups = 0;
      for (final log in logs) {
        totalCups += log.cups;
      }
      return HydrationDay(
        localDate: localDate,
        totalCups: totalCups,
        logs: logs,
      );
    });
  }

  @override
  Future<int> logWater(WaterLogDraft draft) async {
    _validate(draft);
    final now = _localDay.nowUtc().toUtc();
    return _database
        .into(_database.waterLogs)
        .insert(
          db.WaterLogsCompanion.insert(
            cups: draft.cups,
            localDate: draft.localDate.iso8601,
            occurredAt: draft.occurredAtUtc.toUtc(),
            origin: Value(draft.origin.name),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  @override
  Future<void> updateWater(int waterLogId, WaterLogDraft draft) async {
    _validate(draft);
    final now = _localDay.nowUtc().toUtc();
    final updated =
        await (_database.update(
          _database.waterLogs,
        )..where((table) => table.id.equals(waterLogId))).write(
          db.WaterLogsCompanion(
            cups: Value(draft.cups),
            localDate: Value(draft.localDate.iso8601),
            occurredAt: Value(draft.occurredAtUtc.toUtc()),
            origin: Value(draft.origin.name),
            // createdAt deliberately omitted to preserve the row timestamp.
            updatedAt: Value(now),
          ),
        );
    if (updated == 0) {
      throw const RepositoryInvariantException(
        'hydration_log_not_found',
        'The hydration log to update does not exist.',
      );
    }
  }

  @override
  Future<void> deleteWater(int waterLogId) async {
    await (_database.delete(
      _database.waterLogs,
    )..where((table) => table.id.equals(waterLogId))).go();
  }

  void _validate(WaterLogDraft draft) {
    if (draft.cups <= 0) {
      throw const RepositoryInvariantException(
        'water_cups_positive',
        'Hydration logs must record at least one cup.',
      );
    }
    if (draft.localDate != _localDay.localDateAt(draft.occurredAtUtc.toUtc())) {
      throw const RepositoryInvariantException(
        'local_date_mismatch',
        'The captured local date must be the local date of the event instant.',
      );
    }
  }

  WaterLog _map(db.WaterLog row) {
    return WaterLog(
      id: row.id,
      cups: row.cups,
      localDate: LocalDate.parse(row.localDate),
      occurredAtUtc: row.occurredAt.toUtc(),
      origin: _origin(row.origin),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }

  RecordOrigin _origin(String value) {
    switch (value) {
      case 'manual':
        return RecordOrigin.manual;
      case 'imported':
        return RecordOrigin.imported;
      default:
        throw StateError('Unsupported water log origin: $value');
    }
  }
}
