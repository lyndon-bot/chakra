import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'local_day.dart';
import 'repository_types.dart';
import 'usage_event_repository.dart';

/// Drift-backed production implementation of [UsageEventRepository] over
/// schema v2's `usage_events` table and `user_profiles.usage_events_opt_in`.
///
/// This repository is the single writer of consent. Events are off by default,
/// limited to the injected screen allowlist, and purge atomically with disable.
class DriftUsageEventRepository implements UsageEventRepository {
  /// Creates the repository with the app's allowlisted screen IDs.
  DriftUsageEventRepository(
    this._database,
    this._localDay, {
    required Set<String> allowedScreenIds,
  }) : _allowedScreenIds = Set.unmodifiable(allowedScreenIds);

  final db.AppDatabase _database;
  final LocalDayService _localDay;
  final Set<String> _allowedScreenIds;

  Future<db.UserProfile?> _readProfileRow() {
    final query = _database.select(_database.userProfiles)
      ..orderBy([(table) => OrderingTerm.asc(table.id)])
      ..limit(1);
    return query.getSingleOrNull();
  }

  @override
  Stream<bool> watchOptIn() {
    final query = _database.select(_database.userProfiles)
      ..orderBy([(table) => OrderingTerm.asc(table.id)])
      ..limit(1);
    return query.watchSingleOrNull().map((row) {
      return row?.usageEventsOptIn ?? false;
    });
  }

  @override
  Future<bool> isOptInEnabled() async {
    final row = await _readProfileRow();
    return row?.usageEventsOptIn ?? false;
  }

  @override
  Future<void> enableOptIn() async {
    final row = await _readProfileRow();
    if (row == null) {
      throw const RepositoryInvariantException(
        'profile_required',
        'Create a local profile before enabling local usage context.',
      );
    }
    await (_database.update(
      _database.userProfiles,
    )..where((table) => table.id.equals(row.id))).write(
      db.UserProfilesCompanion(
        usageEventsOptIn: const Value(true),
        updatedAt: Value(_localDay.nowUtc()),
      ),
    );
  }

  @override
  Future<int> disableAndPurge() {
    return _database.transaction(() async {
      final row = await _readProfileRow();
      if (row != null) {
        await (_database.update(
          _database.userProfiles,
        )..where((table) => table.id.equals(row.id))).write(
          db.UserProfilesCompanion(
            usageEventsOptIn: const Value(false),
            updatedAt: Value(_localDay.nowUtc()),
          ),
        );
      }
      return _database.delete(_database.usageEvents).go();
    });
  }

  @override
  Future<UsageEventRecordResult> recordScreenView(ScreenViewDraft draft) async {
    final row = await _readProfileRow();
    if (row == null || !row.usageEventsOptIn) {
      return const UsageEventRecordResult(
        status: UsageEventRecordStatus.optedOut,
      );
    }
    if (!_allowedScreenIds.contains(draft.screenId)) {
      return const UsageEventRecordResult(
        status: UsageEventRecordStatus.screenNotAllowed,
      );
    }

    final occurredAtUtc = draft.occurredAtUtc.toUtc();
    final createdAtUtc = _localDay.nowUtc();
    final id = await _database
        .into(_database.usageEvents)
        .insert(
          db.UsageEventsCompanion.insert(
            eventType: const Value(UsageEventPolicy.screenViewType),
            screenId: draft.screenId,
            occurredAt: occurredAtUtc,
            localDate: draft.localDate.iso8601,
            createdAt: Value(createdAtUtc),
          ),
        );

    return UsageEventRecordResult(
      status: UsageEventRecordStatus.recorded,
      event: UsageEvent(
        id: id,
        screenId: draft.screenId,
        occurredAtUtc: occurredAtUtc,
        localDate: draft.localDate,
        createdAtUtc: createdAtUtc,
      ),
    );
  }

  @override
  Stream<List<UsageEvent>> watchEvents({required LocalDateRange range}) {
    // The EXISTS clause keeps context reads gated by consent and reactive to
    // both tables, so disable/purge immediately yields an empty list.
    final stream = _database.customSelect(
      '''
SELECT e.id, e.screen_id, e.occurred_at, e.local_date, e.created_at
FROM usage_events e
WHERE e.local_date >= ? AND e.local_date <= ?
  AND EXISTS (
    SELECT 1 FROM user_profiles p WHERE p.usage_events_opt_in = 1
  )
ORDER BY e.occurred_at ASC, e.id ASC
''',
      variables: [
        Variable.withString(range.start.iso8601),
        Variable.withString(range.end.iso8601),
      ],
      readsFrom: {_database.usageEvents, _database.userProfiles},
    );
    return stream.watch().map((rows) {
      return [
        for (final row in rows)
          UsageEvent(
            id: row.read<int>('id'),
            screenId: row.read<String>('screen_id'),
            occurredAtUtc: row.read<DateTime>('occurred_at').toUtc(),
            localDate: LocalDate.parse(row.read<String>('local_date')),
            createdAtUtc: row.read<DateTime>('created_at').toUtc(),
          ),
      ];
    });
  }

  @override
  Future<int> purgeExpired({required LocalDate today}) async {
    final cutoff = _subtractLocalDays(today, UsageEventPolicy.retentionDays);
    return (_database.delete(
          _database.usageEvents,
        )..where((table) => table.localDate.isSmallerThanValue(cutoff.iso8601)))
        .go();
  }

  /// Civil-date arithmetic for the approved retention window; local dates are
  /// calendar dates, so UTC date arithmetic avoids DST length effects.
  LocalDate _subtractLocalDays(LocalDate date, int days) {
    final shifted = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).subtract(Duration(days: days));
    return LocalDate(shifted.year, shifted.month, shifted.day);
  }
}
