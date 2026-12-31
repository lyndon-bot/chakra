/// Conservative exercise mapping for the owner-authorized journal import.
///
/// 1. Honor a source `canonical_id` only when it is an approved P1.12 catalog
///    exercise ID.
/// 2. Otherwise try normalized name/alias matching against the approved
///    catalog: localized EN/ES names, source name, source ID, and canonical ID.
///    Normalization lowercases, folds common Latin diacritics, treats `&` as
///    `and`, replaces punctuation with spaces, and adds simple English
///    plural/singular and compact-token variants. A match is accepted only when
///    exactly one approved exercise resolves; ambiguous or unknown names stay
///    unresolved rather than being guessed.
library;

import '../../data/repositories/exercise_reference_catalog.dart';
import 'owner_journal_document.dart';

/// How an owner-journal entry mapped to an approved exercise.
enum OwnerJournalMappingMethod {
  /// Source `canonical_id` was an approved catalog ID.
  canonicalId,

  /// Normalized source name/alias uniquely matched the approved catalog.
  normalizedName,

  /// No honest canonical exercise could be resolved.
  unresolved,
}

/// Result of mapping one source entry.
final class OwnerJournalExerciseMatch {
  /// Creates a resolved or unresolved mapping result.
  const OwnerJournalExerciseMatch(this.exerciseId, this.method);

  /// Creates an unresolved result.
  const OwnerJournalExerciseMatch.unresolved()
    : exerciseId = null,
      method = OwnerJournalMappingMethod.unresolved;

  /// Approved canonical exercise ID, or `null`.
  final String? exerciseId;

  /// Resolution method.
  final OwnerJournalMappingMethod method;

  /// Whether a canonical exercise was resolved.
  bool get isResolved => exerciseId != null;
}

/// Deterministic matcher over the approved P1.12 exercise catalog.
final class OwnerJournalExerciseMatcher {
  /// Builds the matcher from approved catalog data.
  OwnerJournalExerciseMatcher(this._catalog)
    : _byId = {for (final record in _catalog.exercises) record.id: record} {
    for (final record in _catalog.exercises) {
      final aliases = <String>{
        ...record.localizedNames.values,
        record.sourceName,
        record.sourceId,
        record.id,
      };
      for (final alias in aliases) {
        for (final key in _aliasKeys(alias)) {
          _aliasIndex.putIfAbsent(key, () => <String>{}).add(record.id);
        }
      }
    }
  }

  final ApprovedExerciseCatalogData _catalog;
  final Map<String, ApprovedExerciseRecord> _byId;
  final Map<String, Set<String>> _aliasIndex = {};

  /// Whether [canonicalId] is an approved P1.12 exercise ID.
  bool hasExerciseId(String? canonicalId) {
    if (canonicalId == null) return false;
    return _byId.containsKey(canonicalId.trim());
  }

  /// Approved display name for a resolved ID (English with source fallback).
  String displayNameFor(String exerciseId) {
    final record = _byId[exerciseId];
    if (record == null) return exerciseId;
    final english = record.localizedNames['en'];
    if (english != null && english.trim().isNotEmpty) return english;
    return record.sourceName.isEmpty ? exerciseId : record.sourceName;
  }

  /// Maps one source entry conservatively.
  OwnerJournalExerciseMatch match(OwnerJournalEntry entry) {
    final canonicalId = entry.canonicalId?.trim();
    if (canonicalId != null &&
        canonicalId.isNotEmpty &&
        _byId.containsKey(canonicalId)) {
      return OwnerJournalExerciseMatch(
        canonicalId,
        OwnerJournalMappingMethod.canonicalId,
      );
    }

    var ambiguous = false;
    for (final candidate in [entry.name, entry.canonicalName]) {
      if (candidate == null || candidate.trim().isEmpty) continue;
      final ids = <String>{};
      for (final key in _aliasKeys(candidate)) {
        final matches = _aliasIndex[key];
        if (matches != null) ids.addAll(matches);
      }
      if (ids.length == 1) {
        return OwnerJournalExerciseMatch(
          ids.single,
          OwnerJournalMappingMethod.normalizedName,
        );
      }
      if (ids.length > 1) ambiguous = true;
    }
    if (ambiguous) return const OwnerJournalExerciseMatch.unresolved();
    return const OwnerJournalExerciseMatch.unresolved();
  }

  Set<String> _aliasKeys(String value) {
    final tokens = _normalizedTokens(value);
    if (tokens.isEmpty) return const {};
    final singular = [for (final token in tokens) _singularize(token)];
    final keys = <String>{
      tokens.join(' '),
      singular.join(' '),
      tokens.join(''),
      singular.join(''),
    };
    keys.removeWhere((key) => key.isEmpty);
    return keys;
  }
}

/// Normalized display/search form of an exercise label for the owner import.
///
/// Exposed for tests and documentation of the matcher.
String normalizeOwnerJournalExerciseName(String value) =>
    _normalizedTokens(value).join(' ');

const Map<String, String> _diacriticFolds = {
  'á': 'a',
  'à': 'a',
  'ä': 'a',
  'â': 'a',
  'ã': 'a',
  'å': 'a',
  'ā': 'a',
  'é': 'e',
  'è': 'e',
  'ë': 'e',
  'ê': 'e',
  'ē': 'e',
  'í': 'i',
  'ì': 'i',
  'ï': 'i',
  'î': 'i',
  'ī': 'i',
  'ó': 'o',
  'ò': 'o',
  'ö': 'o',
  'ô': 'o',
  'õ': 'o',
  'ō': 'o',
  'ú': 'u',
  'ù': 'u',
  'ü': 'u',
  'û': 'u',
  'ū': 'u',
  'ñ': 'n',
  'ç': 'c',
  'ý': 'y',
  'ÿ': 'y',
  'œ': 'oe',
  'æ': 'ae',
};

List<String> _normalizedTokens(String value) {
  final lowered = value.toLowerCase();
  final buffer = StringBuffer();
  for (final rune in lowered.runes) {
    final character = String.fromCharCode(rune);
    final folded = _diacriticFolds[character];
    if (folded != null) {
      buffer.write(folded);
    } else if (character == '&') {
      buffer.write(' and ');
    } else {
      buffer.write(character);
    }
  }
  final normalized = buffer
      .toString()
      .replaceAll(RegExp('[^a-z0-9]+'), ' ')
      .trim();
  if (normalized.isEmpty) return const [];
  return normalized.split(RegExp(r'\s+'));
}

String _singularize(String token) {
  if (token.length > 3) {
    if (token.endsWith('ies')) {
      return '${token.substring(0, token.length - 3)}y';
    }
    if (token.endsWith('s') && !token.endsWith('ss')) {
      return token.substring(0, token.length - 1);
    }
  }
  return token;
}
