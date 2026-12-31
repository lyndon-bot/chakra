/// Strict parser/validator for the owner-journal preview JSON shape.
///
/// The accepted shape is the local review-profile mapping shape: a top-level
/// object with `meta` and `sessions` (plus optional `inferred_sessions` and
/// `undated_entries`). Unknown extra keys are allowed. Structural corruption
/// fails loudly with a [FormatException]; missing or invalid per-session dates
/// are retained as undated source rows so the preview/report can skip them
/// without inventing dates.
library;

import 'dart:convert';

import 'owner_journal_document.dart';

/// Parses the owner-journal preview JSON shape from local bytes.
final class OwnerJournalParser {
  const OwnerJournalParser._();

  /// Maximum accepted file size (15 MiB), matching the review import guard.
  static const int maxBytes = 15 * 1024 * 1024;

  /// Parses UTF-8 JSON [bytes] into an owner-journal document.
  static OwnerJournalDocument parseBytes(List<int> bytes) {
    if (bytes.length > maxBytes) {
      throw const FormatException('Owner journal file is too large.');
    }
    final String content;
    try {
      content = utf8.decode(bytes);
    } on FormatException {
      throw const FormatException('Owner journal file is not valid UTF-8.');
    }
    return parseString(content);
  }

  /// Parses a JSON string into an owner-journal document.
  static OwnerJournalDocument parseString(String content) {
    var normalized = content;
    if (normalized.startsWith('\uFEFF')) {
      normalized = normalized.substring(1);
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(normalized);
    } on FormatException {
      throw const FormatException('Owner journal file is not valid JSON.');
    }
    if (decoded is! Map) {
      throw const FormatException(
        'Owner journal file must contain a JSON object.',
      );
    }
    final map = Map<String, dynamic>.from(decoded);
    if (map['meta'] is! Map) {
      throw const FormatException(
        'Owner journal file is missing the "meta" object.',
      );
    }
    final rawSessions = map['sessions'];
    if (rawSessions is! List) {
      throw const FormatException(
        'Owner journal file is missing the "sessions" list.',
      );
    }
    final rawInferred = map['inferred_sessions'];
    if (rawInferred != null && rawInferred is! List) {
      throw const FormatException(
        'Owner journal "inferred_sessions" must be a list.',
      );
    }
    final rawUndated = map['undated_entries'];
    if (rawUndated != null && rawUndated is! List) {
      throw const FormatException(
        'Owner journal "undated_entries" must be a list.',
      );
    }

    final meta = Map<String, dynamic>.from(map['meta'] as Map);
    final sessions = <OwnerJournalSession>[
      ..._parseSessions(rawSessions, field: 'sessions', forceInferred: false),
      if (rawInferred is List)
        ..._parseSessions(
          rawInferred,
          field: 'inferred_sessions',
          forceInferred: true,
        ),
    ];
    final undatedCount = rawUndated is List ? rawUndated.length : 0;
    if (rawUndated is List) {
      for (var index = 0; index < rawUndated.length; index++) {
        _requireMap(rawUndated[index], 'undated_entries[$index]');
      }
    }

    return OwnerJournalDocument(
      sessions: List.unmodifiable(sessions),
      undatedEntryCount: undatedCount,
      metaYearRecorded: meta['year_recorded'] is bool
          ? meta['year_recorded'] as bool
          : null,
      metaYearInferred: meta['year_inferred'] is bool
          ? meta['year_inferred'] as bool
          : null,
      metaInferredYear: _intOrNull(meta['inferred_year']),
      metaDatedSessionCount: _intOrNull(meta['dated_sessions']),
    );
  }

  static List<OwnerJournalSession> _parseSessions(
    List<dynamic> raw, {
    required String field,
    required bool forceInferred,
  }) {
    final sessions = <OwnerJournalSession>[];
    for (var index = 0; index < raw.length; index++) {
      final map = _requireMap(raw[index], '$field[$index]');
      final entriesRaw = map['entries'];
      if (entriesRaw != null && entriesRaw is! List) {
        throw FormatException('$field[$index].entries must be a list.');
      }
      final entries = <OwnerJournalEntry>[];
      if (entriesRaw is List) {
        for (var entryIndex = 0; entryIndex < entriesRaw.length; entryIndex++) {
          entries.add(
            _parseEntry(
              _requireMap(
                entriesRaw[entryIndex],
                '$field[$index].entries[$entryIndex]',
              ),
            ),
          );
        }
      }
      final dateRaw = map['date_iso'];
      final dateIso = dateRaw is String && dateRaw.trim().isNotEmpty
          ? dateRaw.trim()
          : null;
      final dateConfidence = map['date_confidence'];
      sessions.add(
        OwnerJournalSession(
          dateLabel: _stringOrEmpty(map['date_label']),
          focus: _stringOrEmpty(map['focus']),
          dateIso: dateIso,
          inferredDate: forceInferred || map['inferred_date'] == true,
          dateConfidence: dateConfidence is String && dateConfidence.isNotEmpty
              ? dateConfidence
              : null,
          entries: List.unmodifiable(entries),
        ),
      );
    }
    return sessions;
  }

  static OwnerJournalEntry _parseEntry(Map<String, dynamic> map) {
    final kind = _stringOrEmpty(map['kind']).trim();
    return OwnerJournalEntry(
      raw: _stringOrEmpty(map['raw']),
      name: _stringOrEmpty(map['name']),
      kind: kind.isEmpty ? 'note' : kind,
      canonicalId: _optionalString(map['canonical_id']),
      canonicalName: _optionalString(map['canonical_name']),
      sets: _nonNegativeIntOrNull(map['sets']),
      reps: _nonNegativeIntOrNull(map['reps']),
      loadKg: _nonNegativeDoubleOrNull(map['load_kg']),
      groups: _stringList(map['groups']),
    );
  }

  static Map<String, dynamic> _requireMap(Object? value, String field) {
    if (value is Map) return Map<String, dynamic>.from(value);
    throw FormatException('Owner journal $field must be a JSON object.');
  }
}

String _stringOrEmpty(Object? value) => value is String ? value : '';

String? _optionalString(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  final values = <String>[];
  for (final raw in value) {
    if (raw is! String) continue;
    final trimmed = raw.trim();
    if (trimmed.isNotEmpty) values.add(trimmed);
  }
  return List.unmodifiable(values);
}

int? _intOrNull(Object? value) {
  if (value is int) return value;
  if (value is num && value.isFinite) return value.toInt();
  return null;
}

int? _nonNegativeIntOrNull(Object? value) {
  if (value is! num || !value.isFinite || value < 0) return null;
  return value is int ? value : value.round();
}

double? _nonNegativeDoubleOrNull(Object? value) {
  if (value is! num || !value.isFinite || value < 0) return null;
  return value.toDouble();
}
