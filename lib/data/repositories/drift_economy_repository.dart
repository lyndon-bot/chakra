/// Drift-backed append-only Zen Coin ledger repository.
///
/// Implements the P1.5 [EconomyRepository] contract over schema v2
/// `zen_transactions` and the existing append-only update/delete triggers.
/// This repository owns ledger invariants only: unique source-event
/// idempotency, the no-negative-balance guard, sum-based balances, and
/// reactive reads. Reward amounts, weekly keys, streak, and scoreboard logic
/// come from the approved D-07 domain ([ZenScoreboardCalculator]); the
/// repository never defines reward formulas and has no update/delete API.
library;

import 'package:drift/drift.dart';

import '../../domain/economy/zen_coin_rules.dart';
import '../../domain/economy/zen_scoreboard_calculator.dart';
import '../app_database.dart' as db;
import 'economy_repository.dart';
import 'enum_tokens.dart';
import 'local_day.dart';
import 'repository_types.dart';
import 'workout_mapping.dart';

/// Production [EconomyRepository] over `zen_transactions`.
final class DriftEconomyRepository implements EconomyRepository {
  /// Creates the repository over [database].
  ///
  /// All dates and UTC timestamps are supplied by callers using the shared
  /// D-07 local-day service; the repository never calls wall-clock time.
  DriftEconomyRepository(
    this._database, {
    ZenScoreboardCalculator scoreboardCalculator =
        const ZenScoreboardCalculator(),
  }) : _scoreboardCalculator = scoreboardCalculator;

  final db.AppDatabase _database;
  final ZenScoreboardCalculator _scoreboardCalculator;

  @override
  Stream<int> watchBalance() {
    final query = _database.customSelect(
      'SELECT COALESCE(SUM(amount), 0) AS balance FROM zen_transactions',
      readsFrom: {_database.zenTransactions},
    );
    return query.watchSingle().map((row) => row.read<int>('balance'));
  }

  @override
  Future<ZenLedgerBalance> readBalance({LocalDate? through}) async {
    final query = _database.select(_database.zenTransactions);
    if (through != null) {
      query.where(
        (table) => table.localDate.isSmallerOrEqualValue(through.iso8601),
      );
    }
    final rows = await query.get();
    var balance = 0;
    var totalEarned = 0;
    var totalSpent = 0;
    for (final row in rows) {
      balance += row.amount;
      if (row.amount > 0) {
        totalEarned += row.amount;
      } else if (row.amount < 0) {
        totalSpent += -row.amount;
      }
    }
    return ZenLedgerBalance(
      balance: balance,
      totalEarned: totalEarned,
      totalSpent: totalSpent,
      through: through,
    );
  }

  @override
  Future<ZenLedgerAppendResult> appendEntry(ZenLedgerEntryDraft draft) async {
    _validateDraft(draft);
    final occurredAtUtc = draft.occurredAtUtc.toUtc();
    return _database.transaction(() async {
      final existing = await _findEntry(draft.sourceEventId);
      if (existing != null) {
        return ZenLedgerDuplicateSourceEvent(existingEntry: existing);
      }

      final balance = await _sumAll();
      final nextBalance = balance + draft.amount;
      if (nextBalance < 0) {
        return ZenLedgerInsufficientBalance(
          balance: balance,
          requestedAmount: draft.amount,
        );
      }

      try {
        final id = await _database
            .into(_database.zenTransactions)
            .insert(
              db.ZenTransactionsCompanion.insert(
                kind: zenTransactionKindToken(draft.kind),
                amount: draft.amount,
                sourceEventId: draft.sourceEventId,
                exerciseId: Value(draft.exerciseId),
                exerciseName: Value(draft.exerciseName),
                effort: Value(
                  draft.effort == null ? null : effortTierToken(draft.effort!),
                ),
                note: Value(draft.note),
                localDate: draft.localDate.iso8601,
                createdAt: occurredAtUtc,
                balanceAfter: nextBalance,
              ),
            );
        final entry = ZenLedgerEntry(
          id: id,
          kind: draft.kind,
          amount: draft.amount,
          sourceEventId: draft.sourceEventId,
          exerciseId: draft.exerciseId,
          exerciseName: draft.exerciseName,
          effort: draft.effort,
          note: draft.note,
          localDate: draft.localDate,
          createdAtUtc: occurredAtUtc,
          balanceAfter: nextBalance,
        );
        return ZenLedgerAppended(entry: entry, balance: nextBalance);
      } catch (_) {
        // The unique `source_event_id` index is the final idempotency guard
        // for concurrent writers. A concurrent duplicate resolves to the
        // existing entry instead of failing the caller.
        final raced = await _findEntry(draft.sourceEventId);
        if (raced != null) {
          return ZenLedgerDuplicateSourceEvent(existingEntry: raced);
        }
        rethrow;
      }
    });
  }

  @override
  Stream<List<ZenLedgerEntry>> watchEntries({int limit = 50}) {
    if (limit <= 0) {
      throw ArgumentError.value(limit, 'limit', 'must be positive');
    }
    final query = _database.select(_database.zenTransactions)
      ..orderBy([
        (table) => OrderingTerm.desc(table.createdAt),
        (table) => OrderingTerm.desc(table.id),
      ])
      ..limit(limit);
    return query.watch().map((rows) => [for (final row in rows) _mapRow(row)]);
  }

  @override
  Future<List<ZenLedgerEntry>> readEntries({LocalDateRange? range}) async {
    final query = _database.select(_database.zenTransactions);
    if (range != null) {
      query.where(
        (table) => table.localDate.isBetweenValues(
          range.start.iso8601,
          range.end.iso8601,
        ),
      );
    }
    query.orderBy([
      (table) => OrderingTerm.asc(table.createdAt),
      (table) => OrderingTerm.asc(table.id),
    ]);
    final rows = await query.get();
    return [for (final row in rows) _mapRow(row)];
  }

  @override
  Future<ZenLedgerEntry?> findEntryBySourceEventId(String sourceEventId) {
    return _findEntry(sourceEventId);
  }

  @override
  Future<ZenScoreboard> readScoreboard({required LocalDate today}) async {
    final entries = await readEntries();
    return _scoreboardCalculator.compute(entries: entries, today: today);
  }

  Future<ZenLedgerEntry?> _findEntry(String sourceEventId) async {
    final query = _database.select(_database.zenTransactions)
      ..where((table) => table.sourceEventId.equals(sourceEventId));
    final row = await query.getSingleOrNull();
    return row == null ? null : _mapRow(row);
  }

  Future<int> _sumAll() async {
    final rows = await _database.select(_database.zenTransactions).get();
    var sum = 0;
    for (final row in rows) {
      sum += row.amount;
    }
    return sum;
  }

  void _validateDraft(ZenLedgerEntryDraft draft) {
    if (draft.sourceEventId.trim().isEmpty) {
      throw const RepositoryInvariantException(
        'source_event_id_required',
        'A ledger entry requires a non-empty source event ID.',
      );
    }
    if (draft.amount == 0) {
      throw const RepositoryInvariantException(
        'amount_non_zero',
        'Ledger amounts must be non-zero.',
      );
    }
    final isReward = zenIsRewardKind(draft.kind);
    if (isReward && draft.amount < 0) {
      throw RepositoryInvariantException(
        'amount_sign_mismatch',
        'Reward kind ${draft.kind.name} requires a positive amount.',
      );
    }
    if (!isReward && draft.amount > 0) {
      throw RepositoryInvariantException(
        'amount_sign_mismatch',
        'Spending kind ${draft.kind.name} requires a negative amount.',
      );
    }
  }

  ZenLedgerEntry _mapRow(db.ZenTransaction row) {
    return ZenLedgerEntry(
      id: row.id,
      kind: parseZenTransactionKind(row.kind),
      amount: row.amount,
      sourceEventId: row.sourceEventId,
      exerciseId: row.exerciseId,
      exerciseName: row.exerciseName,
      effort: row.effort == null ? null : parseEffortTier(row.effort!),
      note: row.note,
      localDate: LocalDate.parse(row.localDate),
      createdAtUtc: row.createdAt.toUtc(),
      balanceAfter: row.balanceAfter,
    );
  }
}

/// Snake_case schema token for a D-07 transaction kind.
String zenTransactionKindToken(ZenTransactionKind kind) => enumValueToken(kind);

/// Parses a stored D-07 transaction kind token, failing fast on unknown data.
ZenTransactionKind parseZenTransactionKind(String token) {
  final parsed = parseEnumValueToken(ZenTransactionKind.values, token);
  if (parsed != null) return parsed;
  throw RepositoryInvariantException(
    'zen_transaction_kind_invalid',
    'Unsupported Zen transaction kind: $token',
  );
}
