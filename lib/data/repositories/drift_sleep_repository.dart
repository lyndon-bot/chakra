import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'local_day.dart';
import 'repository_types.dart';
import 'sleep_repository.dart';

/// Drift-backed production implementation of [SleepRepository] over schema
/// v2's `sleep_logs` table.
///
/// The repository enforces the data-boundary invariants from P1.5: sleep end
/// is after sleep start, the captured local wake date matches the shared D-07
/// local-day service's projection of sleep end, optional duration is
/// non-negative, quality and recovery feeling are 1–5, and the recovery score
/// is a 0–100 domain cache. It never evaluates the D-08 recovery formula; it
/// only persists the score supplied by the recovery domain (or `null`).
class DriftSleepRepository implements SleepRepository {
  /// Creates the repository over [database] and the injected D-07 date service.
  DriftSleepRepository(this._database, this._localDay);

  final db.AppDatabase _database;
  final LocalDayService _localDay;

  @override
  Stream<List<SleepLog>> watchSleepLogs({required LocalDateRange nightRange}) {
    final query = _database.select(_database.sleepLogs)
      ..where(
        (table) => table.localNightDate.isBetweenValues(
          nightRange.start.iso8601,
          nightRange.end.iso8601,
        ),
      )
      ..orderBy([
        (table) => OrderingTerm.asc(table.localNightDate),
        (table) => OrderingTerm.asc(table.id),
      ]);
    return query.watch().map((rows) => [for (final row in rows) _map(row)]);
  }

  @override
  Future<SleepLog?> readSleepLog(int sleepLogId) async {
    final query = _database.select(_database.sleepLogs)
      ..where((table) => table.id.equals(sleepLogId));
    final row = await query.getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<int> logSleep(SleepLogDraft draft) async {
    _validate(draft);
    final now = _localDay.nowUtc().toUtc();
    return _database
        .into(_database.sleepLogs)
        .insert(
          db.SleepLogsCompanion.insert(
            sleepStart: draft.sleepStartUtc.toUtc(),
            sleepEnd: draft.sleepEndUtc.toUtc(),
            localNightDate: draft.localNightDate.iso8601,
            durationMin: Value(draft.durationMin),
            qualityScore: Value(draft.qualityScore),
            recoveryFeeling: Value(draft.recoveryFeeling),
            recoveryScore: Value(draft.recoveryScore),
            notes: Value(draft.notes),
            origin: Value(draft.origin.name),
            occurredAt: draft.occurredAtUtc.toUtc(),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
  }

  @override
  Future<void> updateSleep(int sleepLogId, SleepLogDraft draft) async {
    _validate(draft);
    final now = _localDay.nowUtc().toUtc();
    final updated =
        await (_database.update(
          _database.sleepLogs,
        )..where((table) => table.id.equals(sleepLogId))).write(
          db.SleepLogsCompanion(
            sleepStart: Value(draft.sleepStartUtc.toUtc()),
            sleepEnd: Value(draft.sleepEndUtc.toUtc()),
            localNightDate: Value(draft.localNightDate.iso8601),
            durationMin: Value(draft.durationMin),
            qualityScore: Value(draft.qualityScore),
            recoveryFeeling: Value(draft.recoveryFeeling),
            recoveryScore: Value(draft.recoveryScore),
            notes: Value(draft.notes),
            origin: Value(draft.origin.name),
            occurredAt: Value(draft.occurredAtUtc.toUtc()),
            // createdAt deliberately omitted to preserve the source row's
            // creation timestamp; updatedAt advances from the injected clock.
            updatedAt: Value(now),
          ),
        );
    if (updated == 0) {
      throw const RepositoryInvariantException(
        'sleep_log_not_found',
        'The sleep log to update does not exist.',
      );
    }
  }

  @override
  Future<void> deleteSleep(int sleepLogId) async {
    await (_database.delete(
      _database.sleepLogs,
    )..where((table) => table.id.equals(sleepLogId))).go();
  }

  void _validate(SleepLogDraft draft) {
    final sleepStart = draft.sleepStartUtc.toUtc();
    final sleepEnd = draft.sleepEndUtc.toUtc();
    if (!sleepEnd.isAfter(sleepStart)) {
      throw const RepositoryInvariantException(
        'sleep_end_after_start',
        'Sleep end must be after sleep start.',
      );
    }
    if (draft.localNightDate != _localDay.localDateAt(sleepEnd)) {
      throw const RepositoryInvariantException(
        'local_night_date_mismatch',
        'The captured local night date must be the local wake date of sleep end.',
      );
    }
    final durationMin = draft.durationMin;
    if (durationMin != null && durationMin < 0) {
      throw const RepositoryInvariantException(
        'sleep_duration_non_negative',
        'Sleep duration must be zero or more minutes when present.',
      );
    }
    final quality = draft.qualityScore;
    if (quality != null && (quality < 1 || quality > 5)) {
      throw const RepositoryInvariantException(
        'sleep_quality_range',
        'Sleep quality must be between 1 and 5 when present.',
      );
    }
    final feeling = draft.recoveryFeeling;
    if (feeling != null && (feeling < 1 || feeling > 5)) {
      throw const RepositoryInvariantException(
        'recovery_feeling_range',
        'Recovery feeling must be between 1 and 5 when present.',
      );
    }
    final recoveryScore = draft.recoveryScore;
    if (recoveryScore != null &&
        (!recoveryScore.isFinite || recoveryScore < 0 || recoveryScore > 100)) {
      throw const RepositoryInvariantException(
        'recovery_score_range',
        'Recovery score must be within 0–100 when present.',
      );
    }
  }

  SleepLog _map(db.SleepLog row) {
    return SleepLog(
      id: row.id,
      sleepStartUtc: row.sleepStart.toUtc(),
      sleepEndUtc: row.sleepEnd.toUtc(),
      localNightDate: LocalDate.parse(row.localNightDate),
      durationMin: row.durationMin,
      qualityScore: row.qualityScore,
      recoveryFeeling: row.recoveryFeeling,
      recoveryScore: row.recoveryScore,
      notes: row.notes,
      origin: _origin(row.origin),
      occurredAtUtc: row.occurredAt.toUtc(),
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
        throw StateError('Unsupported sleep log origin: $value');
    }
  }
}
