import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'milestone_repository.dart';
import 'repository_types.dart';

/// Drift-backed production [MilestoneRepository] over the existing
/// `milestones` table.
///
/// Recording is idempotent by the stable unique `key`; an existing row is
/// returned without a second insert. The repository does not evaluate trigger
/// conditions, does not write the Zen ledger, and never creates milestones
/// from imported/starter history (only explicit domain calls reach it).
/// Milestone unlock state is separate from `quotes.unlocked` spending state.
class DriftMilestoneRepository implements MilestoneRepository {
  /// Creates the repository over [database].
  DriftMilestoneRepository(this._database);

  final db.AppDatabase _database;

  @override
  Stream<List<Milestone>> watchMilestones({bool? unseenOnly}) {
    final query = _database.select(_database.milestones);
    if (unseenOnly == true) {
      query.where((table) => table.seen.equals(false));
    } else if (unseenOnly == false) {
      query.where((table) => table.seen.equals(true));
    }
    query.orderBy([
      (table) => OrderingTerm.desc(table.triggeredAt),
      (table) => OrderingTerm.desc(table.id),
    ]);
    return query.watch().map(
      (rows) => [for (final row in rows) _mapMilestone(row)],
    );
  }

  @override
  Future<Milestone?> findMilestone(String milestoneKey) async {
    final row = await _findRow(milestoneKey);
    return row == null ? null : _mapMilestone(row);
  }

  @override
  Future<MilestoneRecordResult> recordMilestone(MilestoneDraft draft) async {
    final key = draft.milestoneKey.trim();
    if (key.isEmpty) {
      throw const RepositoryInvariantException(
        'milestone_key_required',
        'A stable milestone key is required.',
      );
    }
    final quoteId = draft.quoteId?.trim();
    if (quoteId != null && quoteId.isEmpty) {
      throw const RepositoryInvariantException(
        'milestone_quote_id_invalid',
        'A linked quote ID must be non-empty when supplied.',
      );
    }
    if (quoteId != null) {
      final quote = await (_database.select(
        _database.quotes,
      )..where((table) => table.id.equals(quoteId))).getSingleOrNull();
      if (quote == null) {
        throw RepositoryInvariantException(
          'milestone_quote_not_found',
          'Linked quote $quoteId is not present in the local quote library.',
        );
      }
    }
    final triggeredAt = draft.triggeredAtUtc.toUtc();

    return _database.transaction(() async {
      final existing = await _findRow(key);
      if (existing != null) {
        return MilestoneAlreadyRecorded(_mapMilestone(existing));
      }
      try {
        final id = await _database
            .into(_database.milestones)
            .insert(
              db.MilestonesCompanion.insert(
                milestoneKey: key,
                triggeredAt: triggeredAt,
                quoteId: Value(quoteId),
                seen: const Value(false),
              ),
            );
        return MilestoneRecorded(
          Milestone(
            id: id,
            milestoneKey: key,
            triggeredAtUtc: triggeredAt,
            quoteId: quoteId,
            seen: false,
          ),
        );
      } catch (_) {
        // A concurrent writer may have inserted the same unique key.
        final raced = await _findRow(key);
        if (raced != null) {
          return MilestoneAlreadyRecorded(_mapMilestone(raced));
        }
        rethrow;
      }
    });
  }

  @override
  Future<void> markSeen(int milestoneId) async {
    final updated =
        await (_database.update(_database.milestones)
              ..where((table) => table.id.equals(milestoneId)))
            .write(const db.MilestonesCompanion(seen: Value(true)));
    if (updated == 0) {
      throw RepositoryInvariantException(
        'milestone_not_found',
        'Milestone $milestoneId does not exist.',
      );
    }
  }

  @override
  Future<void> markAllSeen() async {
    await (_database.update(_database.milestones)
          ..where((table) => table.seen.equals(false)))
        .write(const db.MilestonesCompanion(seen: Value(true)));
  }

  Future<db.Milestone?> _findRow(String key) {
    final query = _database.select(_database.milestones)
      ..where((table) => table.milestoneKey.equals(key.trim()));
    return query.getSingleOrNull();
  }

  Milestone _mapMilestone(db.Milestone row) {
    return Milestone(
      id: row.id,
      milestoneKey: row.milestoneKey,
      triggeredAtUtc: row.triggeredAt.toUtc(),
      quoteId: row.quoteId,
      seen: row.seen,
    );
  }
}
