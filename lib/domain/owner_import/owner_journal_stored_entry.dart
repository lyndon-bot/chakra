/// Local read model for one persisted owner-journal exercise entry.
library;

import 'owner_journal_mapper.dart';

/// One source exercise stored for an imported session.
///
/// The source name and source muscle groups are kept even when the current
/// canonical mapping is changed. This lets the UI show the journal's own
/// affected-body tags and offer a remap action without re-reading the private
/// import file.
final class OwnerJournalStoredEntry {
  /// Creates a stored entry view.
  const OwnerJournalStoredEntry({
    required this.id,
    required this.workoutLogId,
    required this.orderIndex,
    required this.sourceName,
    required this.nameKey,
    required this.sourceGroups,
    required this.canonicalExerciseId,
    required this.mappingMethod,
    required this.reportedSets,
    required this.reps,
    required this.loadKg,
  });

  /// Local row ID.
  final int id;

  /// Imported workout session ID.
  final int workoutLogId;

  /// Original entry index in the source session (stable ordering).
  final int orderIndex;

  /// Source display label from the owner journal.
  final String sourceName;

  /// Stable normalized key used to remap all occurrences of this label.
  final String nameKey;

  /// Canonical muscle-group IDs from the owner journal's own entry.
  final List<String> sourceGroups;

  /// Current approved exercise mapping, or `null` if still unresolved.
  final String? canonicalExerciseId;

  /// How the current mapping was chosen.
  final OwnerJournalMappingMethod mappingMethod;

  /// Number of imported set rows represented by this entry.
  final int reportedSets;

  /// Repetitions per set, when recorded.
  final int? reps;

  /// External load in kilograms, when recorded.
  final double? loadKg;

  /// Whether a canonical exercise is available for body-part display.
  bool get hasMapping => canonicalExerciseId != null;

  /// Whether the current mapping was chosen automatically by similarity.
  bool get isApproximate =>
      mappingMethod == OwnerJournalMappingMethod.similarity;
}

/// Aggregated view of one source exercise label across all imported sessions.
///
/// Used by the in-app mapping manager: remapping this label updates every
/// imported session that uses the same source name.
final class OwnerJournalMappingSummary {
  /// Creates a mapping summary.
  const OwnerJournalMappingSummary({
    required this.nameKey,
    required this.sourceName,
    required this.sourceGroups,
    required this.canonicalExerciseId,
    required this.mappingMethod,
    required this.entryCount,
    required this.sessionCount,
  });

  /// Stable normalized key shared by every occurrence of this source label.
  final String nameKey;

  /// Display label from the owner journal.
  final String sourceName;

  /// Canonical muscle-group IDs supplied by the source entries.
  final List<String> sourceGroups;

  /// Current approved exercise mapping, or `null` if unresolved.
  final String? canonicalExerciseId;

  /// How the current mapping was chosen.
  final OwnerJournalMappingMethod mappingMethod;

  /// Number of imported source entries with this label.
  final int entryCount;

  /// Number of imported sessions containing this label.
  final int sessionCount;

  /// Whether the mapping was auto-matched by similarity and may need review.
  bool get needsReview => mappingMethod == OwnerJournalMappingMethod.similarity;
}
