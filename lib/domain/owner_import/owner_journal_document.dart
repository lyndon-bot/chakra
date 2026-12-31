/// Value objects and provenance keys for the owner-authorized journal import.
///
/// These types describe the local owner-journal preview JSON shape only. They
/// contain no personal journal content: parsing/inspection happens on-device,
/// and committed tests use synthetic fixtures.
library;

import '../../data/repositories/local_day.dart';

/// Prefix of the machine-readable first line written into imported session
/// notes. Schema v2 has no import-source column, so the stable source key is
/// preserved in the existing `workout_logs.notes` field.
const String ownerImportNotesMarkerPrefix =
    '[zen-monkey-owner-journal-import v1 key=';

/// Stable, idempotent source key for one imported dated session.
///
/// Recorded-date sessions and inferred early sessions use distinct prefixes so
/// they can never collide, even if an inferred date happened to equal a
/// recorded one. The key is bound to the session date, not to file order.
String ownerImportSourceKeyFor({
  required bool inferred,
  required LocalDate date,
}) {
  final sourceClass = inferred ? 'inferred' : 'session';
  return 'owner_import:$sourceClass:${date.iso8601}';
}

/// First-line note marker for [sourceKey].
String ownerImportNotesMarker(String sourceKey) =>
    '$ownerImportNotesMarkerPrefix$sourceKey]';

/// Parses the owner-import source key from [notes], or returns `null` for any
/// ordinary or non-import session note.
String? ownerImportSourceKeyFromNotes(String? notes) {
  if (notes == null) return null;
  final firstLine = notes.split('\n').first.trim();
  if (!firstLine.startsWith(ownerImportNotesMarkerPrefix) ||
      !firstLine.endsWith(']')) {
    return null;
  }
  final key = firstLine
      .substring(ownerImportNotesMarkerPrefix.length, firstLine.length - 1)
      .trim();
  return key.isEmpty ? null : key;
}

/// One source entry from an owner-journal preview session.
final class OwnerJournalEntry {
  /// Creates a source entry.
  const OwnerJournalEntry({
    required this.raw,
    required this.name,
    required this.kind,
    required this.canonicalId,
    required this.canonicalName,
    required this.sets,
    required this.reps,
    required this.loadKg,
    this.groups = const [],
  });

  /// Original line or mapped raw text from the preview file.
  final String raw;

  /// Normalized source label for the entry.
  final String name;

  /// Source line kind (`exercise`, `cardio`, `mobility`, `header`, `note`).
  final String kind;

  /// Optional canonical exercise ID already present in the source file.
  final String? canonicalId;

  /// Optional canonical display name already present in the source file.
  final String? canonicalName;

  /// Optional parsed set count from the source file.
  final int? sets;

  /// Optional parsed reps count from the source file.
  final int? reps;

  /// Optional parsed load in kilograms from the source file.
  final double? loadKg;

  /// Canonical muscle-group IDs supplied by the owner journal itself.
  ///
  /// These are kept separate from the approved exercise's body map: they are
  /// the source's own tags and are shown even if the exercise is remapped.
  final List<String> groups;

  /// Whether this entry is an exercise line eligible for canonical mapping.
  bool get isExercise => kind == 'exercise';

  /// Number of production set rows this entry can honestly represent.
  ///
  /// A set row requires reps or duration. The owner-journal preview shape has
  /// no duration field; entries without reps create no sets. When `sets` is
  /// absent but reps are present, the entry is treated as one recorded set.
  /// A non-positive `sets` value also creates no sets.
  int get reportedSetCount {
    if (reps == null) return 0;
    final count = sets;
    if (count == null) return 1;
    return count > 0 ? count : 0;
  }
}

/// One source session from the owner-journal preview shape.
final class OwnerJournalSession {
  /// Creates a source session.
  const OwnerJournalSession({
    required this.dateLabel,
    required this.focus,
    required this.dateIso,
    required this.inferredDate,
    required this.dateConfidence,
    required this.entries,
  });

  /// Human date label from the source file.
  final String dateLabel;

  /// Optional focus text from the source file.
  final String focus;

  /// Captured ISO date string (`YYYY-MM-DD`), when present.
  final String? dateIso;

  /// Whether this session came from the inferred early-session section (or
  /// carried `inferred_date: true`).
  final bool inferredDate;

  /// Optional source date-confidence label.
  final String? dateConfidence;

  /// Source entries in file order.
  final List<OwnerJournalEntry> entries;

  /// Parsed local date, or `null` when the source has no valid `date_iso`.
  ///
  /// Missing or invalid dates are never replaced with today or another date.
  LocalDate? get localDate {
    final iso = dateIso;
    if (iso == null || iso.isEmpty) return null;
    return LocalDate.tryParse(iso);
  }

  /// Stable source key for this session, or `null` when it has no valid date.
  String? get sourceKey {
    final date = localDate;
    if (date == null) return null;
    return ownerImportSourceKeyFor(inferred: inferredDate, date: date);
  }
}

/// Parsed owner-journal preview document.
final class OwnerJournalDocument {
  /// Creates a parsed document.
  const OwnerJournalDocument({
    required this.sessions,
    required this.undatedEntryCount,
    required this.metaYearRecorded,
    required this.metaYearInferred,
    required this.metaInferredYear,
    required this.metaDatedSessionCount,
  });

  /// Recorded-date sessions followed by inferred early sessions, each flagged
  /// by its own [OwnerJournalSession.inferredDate].
  final List<OwnerJournalSession> sessions;

  /// Entries in the top-level `undated_entries` provenance list.
  ///
  /// They are intentionally not imported separately because they have no
  /// date. The inferred session regrouping is imported instead when it carries
  /// a `date_iso`.
  final int undatedEntryCount;

  /// Source metadata flag `year_recorded`, when present.
  final bool? metaYearRecorded;

  /// Source metadata flag `year_inferred`, when present.
  final bool? metaYearInferred;

  /// Source metadata inferred year, when present.
  final int? metaInferredYear;

  /// Source metadata `dated_sessions` count, when present.
  final int? metaDatedSessionCount;

  /// Whether the source year is inferred rather than recorded.
  bool get yearIsInferred =>
      metaYearInferred == true || metaYearRecorded == false;
}
