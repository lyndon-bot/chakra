/// Sleep logging contract.
///
/// A sleep night is assigned to the local date on which sleep ends (the wake
/// date), so a night crossing midnight is one night. Duration, quality, and
/// recovery feeling are logging inputs; the recovery score is a D-08 domain
/// output and is never computed by the repository.
library;

import 'local_day.dart';
import 'repository_types.dart';

/// A logged sleep night.
final class SleepLog {
  /// Creates a sleep read model.
  const SleepLog({
    required this.id,
    required this.sleepStartUtc,
    required this.sleepEndUtc,
    required this.localNightDate,
    required this.durationMin,
    required this.qualityScore,
    required this.recoveryFeeling,
    required this.recoveryScore,
    required this.notes,
    required this.origin,
    required this.occurredAtUtc,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable local row ID.
  final int id;

  /// UTC sleep onset timestamp.
  final DateTime sleepStartUtc;

  /// UTC wake timestamp; strictly after [sleepStartUtc].
  final DateTime sleepEndUtc;

  /// Local wake date used by nightly analytics (one night across midnight).
  final LocalDate localNightDate;

  /// Optional duration in minutes; non-negative when present.
  final int? durationMin;

  /// Optional user quality score, 1–5; null is unknown.
  final int? qualityScore;

  /// Optional user recovery feeling, 1–5; null is unknown.
  ///
  /// This is a logging input to the D-08 recovery domain, stored separately
  /// from the derived [recoveryScore].
  final int? recoveryFeeling;

  /// Optional D-08 domain recovery score; null is unknown, never zero.
  ///
  /// The repository persists and returns this approved domain output but must
  /// not derive it or define its scale.
  final double? recoveryScore;

  /// Optional user note.
  final String? notes;

  /// Manual or imported origin; imported nights never earn rewards/streaks.
  final RecordOrigin origin;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC last-update timestamp.
  final DateTime updatedAtUtc;
}

/// Input for creating or replacing a sleep log.
final class SleepLogDraft {
  /// Creates a sleep log draft.
  const SleepLogDraft({
    required this.sleepStartUtc,
    required this.sleepEndUtc,
    required this.localNightDate,
    required this.durationMin,
    required this.qualityScore,
    required this.recoveryFeeling,
    required this.recoveryScore,
    required this.notes,
    required this.occurredAtUtc,
    required this.origin,
  });

  /// UTC sleep onset timestamp.
  final DateTime sleepStartUtc;

  /// UTC wake timestamp; must be after [sleepStartUtc].
  final DateTime sleepEndUtc;

  /// Captured local wake date using the shared D-07 local-day service.
  final LocalDate localNightDate;

  /// Optional duration in minutes, non-negative.
  final int? durationMin;

  /// Optional quality score, 1–5.
  final int? qualityScore;

  /// Optional recovery feeling, 1–5; null is unknown.
  final int? recoveryFeeling;

  /// Optional D-08 domain recovery score supplied by the approved domain.
  final double? recoveryScore;

  /// Optional user note.
  final String? notes;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Manual or imported origin.
  final RecordOrigin origin;
}

/// Sleep repository (aggregate root: `sleep_logs`).
///
/// Reads are keyed by [SleepLog.localNightDate]. Validation covers timestamp
/// ordering, quality and recovery-feeling ranges (1–5), non-negative duration,
/// local-night date, and origin. The repository never computes the D-08
/// recovery score; it only stores/returns the value produced by the approved
/// recovery domain.
abstract interface class SleepRepository {
  /// Watches sleep nights whose wake date is inside [nightRange].
  Stream<List<SleepLog>> watchSleepLogs({required LocalDateRange nightRange});

  /// Reads one sleep log for editing or provenance follow-up.
  Future<SleepLog?> readSleepLog(int sleepLogId);

  /// Creates a sleep log.
  Future<int> logSleep(SleepLogDraft draft);

  /// Replaces an existing sleep log.
  Future<void> updateSleep(int sleepLogId, SleepLogDraft draft);

  /// Deletes a sleep log; analytics provenance for this row becomes invalid.
  Future<void> deleteSleep(int sleepLogId);
}
