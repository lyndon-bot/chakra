/// Append-only Zen Coin ledger and scoreboard contract.
///
/// D-07 invariants enforced at the repository/domain boundary: the ledger is
/// append-only (no update/delete APIs), `sourceEventId` is unique so a reward
/// source event can create at most one entry, a spend that would make the
/// balance negative is rejected, the balance is the sum of entries (never the
/// cached `balance_after`), and imported/starter history never creates ledger
/// entries. Reward amounts come from the approved D-07 domain, not from
/// repository formulas.
library;

import 'local_day.dart';
import 'workout_types.dart';

/// D-07 transaction kinds from the accepted schema.
enum ZenTransactionKind {
  workout,
  mealColors,
  sleepTarget,
  hydrationTarget,
  weeklyAttendance,
  blindSpotFreeWeek,
  retroactiveLog,
  philosophyCard,
  decoration,
  spend,
}

/// An immutable ledger entry.
final class ZenLedgerEntry {
  /// Creates a ledger entry read model.
  const ZenLedgerEntry({
    required this.id,
    required this.kind,
    required this.amount,
    required this.sourceEventId,
    required this.exerciseId,
    required this.exerciseName,
    required this.effort,
    required this.note,
    required this.localDate,
    required this.createdAtUtc,
    required this.balanceAfter,
  });

  /// Stable local ledger row ID.
  final int id;

  /// D-07 transaction kind.
  final ZenTransactionKind kind;

  /// Signed amount: positive reward, negative spend; never zero.
  final int amount;

  /// Idempotency key; unique across the ledger.
  final String sourceEventId;

  /// Optional canonical exercise context.
  final String? exerciseId;

  /// Optional exercise-name context.
  final String? exerciseName;

  /// Optional effort tag context.
  final EffortTier? effort;

  /// Optional note.
  final String? note;

  /// Captured local date.
  final LocalDate localDate;

  /// UTC event/creation timestamp.
  final DateTime createdAtUtc;

  /// Audit balance after this entry; never authoritative for the balance.
  final int balanceAfter;
}

/// Input for appending one ledger entry.
///
/// There is no `balanceAfter` or origin field: the repository computes the
/// audit balance atomically, and only explicit in-app actions may append.
/// Imported history must never call this operation.
final class ZenLedgerEntryDraft {
  /// Creates a ledger append request.
  const ZenLedgerEntryDraft({
    required this.kind,
    required this.amount,
    required this.sourceEventId,
    required this.exerciseId,
    required this.exerciseName,
    required this.effort,
    required this.note,
    required this.localDate,
    required this.occurredAtUtc,
  });

  /// D-07 transaction kind.
  final ZenTransactionKind kind;

  /// Signed non-zero amount from the approved D-07 domain.
  final int amount;

  /// Idempotency key for the source event; required and non-empty.
  final String sourceEventId;

  /// Optional canonical exercise context.
  final String? exerciseId;

  /// Optional exercise-name context.
  final String? exerciseName;

  /// Optional effort tag context.
  final EffortTier? effort;

  /// Optional note.
  final String? note;

  /// Captured local date using the shared D-07 local-day service.
  final LocalDate localDate;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;
}

/// Result of appending a ledger entry.
sealed class ZenLedgerAppendResult {
  const ZenLedgerAppendResult();
}

/// The entry was appended and the balance was re-derived.
final class ZenLedgerAppended extends ZenLedgerAppendResult {
  /// Creates a successful append result.
  const ZenLedgerAppended({required this.entry, required this.balance});

  /// Newly appended entry.
  final ZenLedgerEntry entry;

  /// Authoritative balance after the append (sum of entries).
  final int balance;
}

/// The source event already produced an entry; no duplicate was inserted.
final class ZenLedgerDuplicateSourceEvent extends ZenLedgerAppendResult {
  /// Creates an idempotent duplicate result.
  const ZenLedgerDuplicateSourceEvent({required this.existingEntry});

  /// Existing entry for the source event.
  final ZenLedgerEntry existingEntry;
}

/// The append was rejected because it would make the balance negative.
final class ZenLedgerInsufficientBalance extends ZenLedgerAppendResult {
  /// Creates a rejected-spend result.
  const ZenLedgerInsufficientBalance({
    required this.balance,
    required this.requestedAmount,
  });

  /// Current authoritative balance.
  final int balance;

  /// Negative amount requested.
  final int requestedAmount;
}

/// Ledger balance at the current state or through a local date.
final class ZenLedgerBalance {
  /// Creates a balance snapshot.
  const ZenLedgerBalance({
    required this.balance,
    required this.totalEarned,
    required this.totalSpent,
    required this.through,
  });

  /// Sum of all included ledger entries; never negative.
  final int balance;

  /// Sum of positive included entries.
  final int totalEarned;

  /// Absolute sum of negative included entries.
  final int totalSpent;

  /// Inclusive local-date endpoint, or `null` for the current end state.
  final LocalDate? through;
}

/// D-07 scoreboard state consumed by the scoreboard UI and analytics.
///
/// All values are approved D-07 domain outputs computed from explicit local
/// actions; imported/starter history never contributes to streaks or rewards.
/// The repository must delegate streak/scoreboard logic to the approved domain
/// and must not define its own formula.
final class ZenScoreboard {
  /// Creates a scoreboard snapshot.
  const ZenScoreboard({
    required this.balance,
    required this.totalEarned,
    required this.totalSpent,
    required this.completedPracticeCount,
    required this.currentWorkoutStreak,
    required this.lastWorkoutLocalDate,
  });

  /// Authoritative balance (sum of ledger entries).
  final int balance;

  /// Lifetime positive entries.
  final int totalEarned;

  /// Lifetime negative entries (positive magnitude).
  final int totalSpent;

  /// Completed practice events from explicit in-app actions.
  final int completedPracticeCount;

  /// Consecutive local days ending today or yesterday with a workout event.
  final int currentWorkoutStreak;

  /// Local date of the last qualifying workout event, if any.
  final LocalDate? lastWorkoutLocalDate;
}

/// Zen economy repository (aggregate root: `zen_transactions`).
///
/// Append-only: this interface intentionally exposes no update, delete, or
/// upsert operations. Implementations must atomically check source-event
/// idempotency and the no-negative-balance invariant. Ledger writes invalidate
/// derived scoreboard/analytics caches.
abstract interface class EconomyRepository {
  /// Watches the authoritative balance (sum of entries).
  Stream<int> watchBalance();

  /// Reads balance totals through [through], or the current state when null.
  Future<ZenLedgerBalance> readBalance({LocalDate? through});

  /// Appends one entry idempotently.
  ///
  /// Returns [ZenLedgerDuplicateSourceEvent] without writing when the source
  /// event already exists, and [ZenLedgerInsufficientBalance] without writing
  /// when a spend would go below zero.
  Future<ZenLedgerAppendResult> appendEntry(ZenLedgerEntryDraft draft);

  /// Watches the latest [limit] entries, newest first (creation time then ID).
  /// Callers must not rely on `balanceAfter` as the authoritative balance.
  Stream<List<ZenLedgerEntry>> watchEntries({int limit = 50});

  /// Reads entries in an optional inclusive local-date range, oldest first
  /// (creation time then ID) for reconciliation/provenance walks.
  Future<List<ZenLedgerEntry>> readEntries({LocalDateRange? range});

  /// Finds an entry by idempotency key.
  Future<ZenLedgerEntry?> findEntryBySourceEventId(String sourceEventId);

  /// Reads the D-07 scoreboard/streak state at [today] from the approved domain.
  Future<ZenScoreboard> readScoreboard({required LocalDate today});
}
