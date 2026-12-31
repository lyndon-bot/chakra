import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'local_day.dart';
import 'repository_types.dart';
import 'weight_repository.dart';

/// Drift-backed implementation of [WeightRepository] over `weight_logs`.
class DriftWeightRepository implements WeightRepository {
  /// Creates the repository over [database] and the shared local-day service.
  DriftWeightRepository(this._database, this._localDay);

  final db.AppDatabase _database;
  final LocalDayService _localDay;

  @override
  Stream<List<WeightEntry>> watchEntries() {
    final query = _database.select(_database.weightLogs)
      ..orderBy([
        (table) => OrderingTerm.asc(table.localDate),
        (table) => OrderingTerm.asc(table.occurredAt),
        (table) => OrderingTerm.asc(table.id),
      ]);
    return query.watch().map((rows) => [for (final row in rows) _map(row)]);
  }

  @override
  Future<List<WeightEntry>> readEntries() async {
    final query = _database.select(_database.weightLogs)
      ..orderBy([
        (table) => OrderingTerm.asc(table.localDate),
        (table) => OrderingTerm.asc(table.occurredAt),
        (table) => OrderingTerm.asc(table.id),
      ]);
    final rows = await query.get();
    return [for (final row in rows) _map(row)];
  }

  @override
  Future<int> logWeight(WeightEntryDraft draft) async {
    _validate(draft);
    final now = _localDay.nowUtc().toUtc();
    return _database
        .into(_database.weightLogs)
        .insert(
          db.WeightLogsCompanion.insert(
            localDate: draft.localDate.iso8601,
            weightValue: draft.weightValue,
            weightUnit: Value(draft.weightUnit.name),
            bodyFatPct: Value(draft.bodyFatPct),
            muscleDensityRating: Value(draft.muscleDensityRating),
            origin: Value(draft.origin.name),
            occurredAt: draft.occurredAtUtc.toUtc(),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  @override
  Future<void> updateWeight(int weightLogId, WeightEntryDraft draft) async {
    _validate(draft);
    final now = _localDay.nowUtc().toUtc();
    final updated =
        await (_database.update(
          _database.weightLogs,
        )..where((table) => table.id.equals(weightLogId))).write(
          db.WeightLogsCompanion(
            localDate: Value(draft.localDate.iso8601),
            weightValue: Value(draft.weightValue),
            weightUnit: Value(draft.weightUnit.name),
            bodyFatPct: Value(draft.bodyFatPct),
            muscleDensityRating: Value(draft.muscleDensityRating),
            origin: Value(draft.origin.name),
            occurredAt: Value(draft.occurredAtUtc.toUtc()),
            updatedAt: Value(now),
          ),
        );
    if (updated == 0) {
      throw const RepositoryInvariantException(
        'weight_log_not_found',
        'The weight row to update does not exist.',
      );
    }
  }

  @override
  Future<void> deleteWeight(int weightLogId) async {
    await (_database.delete(
      _database.weightLogs,
    )..where((table) => table.id.equals(weightLogId))).go();
  }

  void _validate(WeightEntryDraft draft) {
    if (!draft.weightValue.isFinite || draft.weightValue <= 0) {
      throw const RepositoryInvariantException(
        'weight_value_positive',
        'Weight must be a positive finite number.',
      );
    }
    final fat = draft.bodyFatPct;
    if (fat != null && (!fat.isFinite || fat < 0 || fat > 80)) {
      throw const RepositoryInvariantException(
        'body_fat_percent_range',
        'Body-fat percentage must be between 0 and 80 when supplied.',
      );
    }
    final density = draft.muscleDensityRating;
    if (density != null && (density < 1 || density > 5)) {
      throw const RepositoryInvariantException(
        'muscle_density_range',
        'Muscle-density rating must be between 1 and 5 when supplied.',
      );
    }
    if (draft.localDate != _localDay.localDateAt(draft.occurredAtUtc.toUtc())) {
      throw const RepositoryInvariantException(
        'local_date_mismatch',
        'The captured local date must be the local date of the event instant.',
      );
    }
  }

  WeightEntry _map(db.WeightLog row) {
    return WeightEntry(
      id: row.id,
      localDate: LocalDate.parse(row.localDate),
      weightValue: row.weightValue,
      weightUnit: row.weightUnit == 'lb' ? WeightUnit.lb : WeightUnit.kg,
      bodyFatPct: row.bodyFatPct,
      muscleDensityRating: row.muscleDensityRating,
      origin: row.origin == 'imported'
          ? RecordOrigin.imported
          : RecordOrigin.manual,
      occurredAtUtc: row.occurredAt.toUtc(),
      createdAtUtc: row.createdAt.toUtc(),
      updatedAtUtc: row.updatedAt.toUtc(),
    );
  }
}
