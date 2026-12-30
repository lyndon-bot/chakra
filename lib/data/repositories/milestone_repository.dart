/// Milestone trigger/read contract.
///
/// Milestone definitions and trigger conditions belong to the approved domain
/// (P1.9/P2.6). The repository records at most one row per stable milestone key
/// and never auto-triggers from imported/starter history.
library;

/// A triggered milestone.
final class Milestone {
  /// Creates a milestone read model.
  const Milestone({
    required this.id,
    required this.milestoneKey,
    required this.triggeredAtUtc,
    required this.quoteId,
    required this.seen,
  });

  /// Stable local row ID.
  final int id;

  /// Stable unique milestone key.
  final String milestoneKey;

  /// UTC trigger timestamp.
  final DateTime triggeredAtUtc;

  /// Optional unlocked quote ID.
  final String? quoteId;

  /// Whether the user has seen the milestone.
  final bool seen;
}

/// Input for recording a triggered milestone.
final class MilestoneDraft {
  /// Creates a milestone draft.
  const MilestoneDraft({
    required this.milestoneKey,
    required this.triggeredAtUtc,
    required this.quoteId,
  });

  /// Stable unique milestone key.
  final String milestoneKey;

  /// UTC trigger timestamp.
  final DateTime triggeredAtUtc;

  /// Optional unlocked quote ID.
  final String? quoteId;
}

/// Result of a milestone record attempt.
sealed class MilestoneRecordResult {
  const MilestoneRecordResult();
}

/// A new milestone row was recorded.
final class MilestoneRecorded extends MilestoneRecordResult {
  /// Creates a recorded result.
  const MilestoneRecorded(this.milestone);

  /// Newly recorded milestone.
  final Milestone milestone;
}

/// The milestone key was already recorded; no duplicate row was inserted.
final class MilestoneAlreadyRecorded extends MilestoneRecordResult {
  /// Creates a duplicate result.
  const MilestoneAlreadyRecorded(this.milestone);

  /// Existing milestone.
  final Milestone milestone;
}

/// Milestone repository (aggregate root: `milestones`).
///
/// Recording is idempotent by [MilestoneDraft.milestoneKey]. Only approved
/// in-app domain triggers may call [recordMilestone]; imported history is
/// excluded. The repository does not evaluate trigger definitions or award
/// coins. Milestone writes invalidate quote/home analytics caches.
abstract interface class MilestoneRepository {
  /// Watches milestones, optionally only unseen ones.
  Stream<List<Milestone>> watchMilestones({bool? unseenOnly});

  /// Finds a milestone by its stable key.
  Future<Milestone?> findMilestone(String milestoneKey);

  /// Records a triggered milestone idempotently.
  Future<MilestoneRecordResult> recordMilestone(MilestoneDraft draft);

  /// Marks one milestone as seen.
  Future<void> markSeen(int milestoneId);

  /// Marks all milestones as seen.
  Future<void> markAllSeen();
}
