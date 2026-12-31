/// Exercise mapping for the owner-authorized journal import.
///
/// 1. Honor a source `canonical_id` only when it is an approved P1.12 catalog
///    exercise ID.
/// 2. Try normalized name/alias matching against the approved catalog:
///    localized EN/ES names, source name, source ID, and canonical ID, plus a
///    small curated synonym list. Normalization lowercases, folds common Latin
///    diacritics, treats `&` as `and`, replaces punctuation with spaces, and
///    adds simple English plural/singular and compact-token variants. A match
///    is accepted only when exactly one approved exercise resolves.
/// 3. For names that are not in the catalog, fall back to a deterministic
///    similarity match using the journal's own muscle-group tags and the name
///    tokens. The result is flagged as `similarity` so the UI can show it as an
///    automatic mapping and the owner can remap it in the app.
library;

import 'dart:math' as math;

import '../../data/repositories/exercise_reference_catalog.dart';
import 'owner_journal_document.dart';

/// How an owner-journal entry mapped to an approved exercise.
enum OwnerJournalMappingMethod {
  /// Source `canonical_id` was an approved catalog ID.
  canonicalId,

  /// Normalized source name/alias uniquely matched the approved catalog.
  normalizedName,

  /// Best-effort mapping using name tokens and journal muscle groups.
  similarity,

  /// Owner remapped this source name in the app.
  manual,

  /// No honest canonical exercise could be resolved.
  unresolved;

  /// Stable database token for this mapping method.
  String get storageKey => switch (this) {
    OwnerJournalMappingMethod.canonicalId => 'canonical_id',
    OwnerJournalMappingMethod.normalizedName => 'normalized_name',
    OwnerJournalMappingMethod.similarity => 'similarity',
    OwnerJournalMappingMethod.manual => 'manual',
    OwnerJournalMappingMethod.unresolved => 'unresolved',
  };

  /// Parses a database token; unknown tokens become [unresolved].
  static OwnerJournalMappingMethod fromStorageKey(String? value) {
    return switch (value) {
      'canonical_id' => OwnerJournalMappingMethod.canonicalId,
      'normalized_name' => OwnerJournalMappingMethod.normalizedName,
      'similarity' => OwnerJournalMappingMethod.similarity,
      'manual' => OwnerJournalMappingMethod.manual,
      _ => OwnerJournalMappingMethod.unresolved,
    };
  }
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
    final regionGroups = <String, Set<String>>{};
    for (final group in _catalog.taxonomy.groups) {
      for (final regionId in group.memberRegionIds) {
        regionGroups.putIfAbsent(regionId, () => <String>{}).add(group.id);
      }
    }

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
      _candidateNames[record.id] = List.unmodifiable([
        for (final alias in aliases)
          if (_scoringTokens(alias) case final tokens when tokens.isNotEmpty)
            _CandidateName(tokens: tokens, compact: tokens.join()),
      ]);

      final groups = <String>{};
      for (final contribution in record.muscleContributions) {
        groups.addAll(regionGroups[contribution.regionId] ?? const <String>[]);
      }
      _groupsByExerciseId[record.id] = Set.unmodifiable(groups);
    }

    for (final entry in _curatedSourceAliases.entries) {
      if (!_byId.containsKey(entry.value)) continue;
      for (final key in _aliasKeys(entry.key)) {
        _curatedIndex.putIfAbsent(key, () => entry.value);
      }
      final tokens = _scoringTokens(entry.key);
      if (tokens.length > 1) {
        _curatedTokenAliases.add(
          _CuratedTokenAlias(tokens: tokens, exerciseId: entry.value),
        );
      }
    }
    _curatedTokenAliases.sort(
      (a, b) => b.tokens.length.compareTo(a.tokens.length),
    );
  }

  final ApprovedExerciseCatalogData _catalog;
  final Map<String, ApprovedExerciseRecord> _byId;
  final Map<String, Set<String>> _aliasIndex = {};
  final Map<String, String> _curatedIndex = {};
  final List<_CuratedTokenAlias> _curatedTokenAliases = [];
  final Map<String, Set<String>> _groupsByExerciseId = {};
  final Map<String, List<_CandidateName>> _candidateNames = {};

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
  ///
  /// Unknown names return [OwnerJournalMappingMethod.unresolved]; callers that
  /// need the owner-import fallback use [matchBySimilarity] after this.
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
      for (final key in _aliasKeys(candidate)) {
        final curated = _curatedIndex[key];
        if (curated != null) {
          return OwnerJournalExerciseMatch(
            curated,
            OwnerJournalMappingMethod.normalizedName,
          );
        }
      }
      final sourceTokens = _scoringTokens(candidate);
      for (final alias in _curatedTokenAliases) {
        if (_containsSubsequence(sourceTokens, alias.tokens)) {
          return OwnerJournalExerciseMatch(
            alias.exerciseId,
            OwnerJournalMappingMethod.normalizedName,
          );
        }
      }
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

  /// Deterministic best-effort mapping for a name not in the catalog.
  ///
  /// Scores every approved exercise by name-token similarity and by the
  /// overlap between the journal's muscle-group tags and the approved
  /// exercise's groups. This is deliberately labelled
  /// [OwnerJournalMappingMethod.similarity]: the UI shows it as an automatic
  /// match and lets the owner remap it.
  OwnerJournalExerciseMatch matchBySimilarity(OwnerJournalEntry entry) {
    if (_catalog.exercises.isEmpty) {
      return const OwnerJournalExerciseMatch.unresolved();
    }
    final candidates = <String>[entry.name, entry.canonicalName ?? ''];
    List<String> sourceTokens = const [];
    for (final candidate in candidates) {
      final tokens = _scoringTokens(candidate);
      if (tokens.isNotEmpty) {
        sourceTokens = tokens;
        break;
      }
    }
    final sourceGroups = entry.groups.toSet();
    if (sourceTokens.isEmpty && sourceGroups.isEmpty) {
      return const OwnerJournalExerciseMatch.unresolved();
    }

    String? bestId;
    var bestScore = -1.0;
    var bestExtraTokens = 1 << 30;
    var bestNameTokens = 1 << 30;
    for (final record in _catalog.exercises) {
      final groups = _groupsByExerciseId[record.id] ?? const <String>{};
      final groupScore = sourceGroups.isEmpty || groups.isEmpty
          ? 0.0
          : _jaccard(sourceGroups, groups);

      var nameScore = 0.0;
      var chosenName = const <String>[];
      for (final candidate
          in _candidateNames[record.id] ?? const <_CandidateName>[]) {
        final score = _nameSimilarity(
          sourceTokens,
          candidate.tokens,
          candidate.compact,
        );
        if (score > nameScore) {
          nameScore = score;
          chosenName = candidate.tokens.toList();
        }
      }

      final double score;
      if (sourceTokens.isNotEmpty && sourceGroups.isNotEmpty) {
        score = groupScore * 0.65 + nameScore * 0.35;
      } else if (sourceTokens.isNotEmpty) {
        score = nameScore;
      } else {
        score = groupScore;
      }
      final extraTokens = chosenName
          .where((token) => !sourceTokens.contains(token))
          .length;
      final better =
          score > bestScore + 0.000001 ||
          ((score - bestScore).abs() <= 0.000001 &&
              (extraTokens < bestExtraTokens ||
                  (extraTokens == bestExtraTokens &&
                      chosenName.length < bestNameTokens)));
      if (better) {
        bestId = record.id;
        bestScore = score;
        bestExtraTokens = extraTokens;
        bestNameTokens = chosenName.length;
      }
    }
    if (bestId == null || bestScore <= 0) {
      return const OwnerJournalExerciseMatch.unresolved();
    }
    return OwnerJournalExerciseMatch(
      bestId,
      OwnerJournalMappingMethod.similarity,
    );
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

final class _CuratedTokenAlias {
  const _CuratedTokenAlias({required this.tokens, required this.exerciseId});

  final List<String> tokens;
  final String exerciseId;
}

/// Candidate normalized names and compact forms for one approved exercise.
final class _CandidateName {
  const _CandidateName({required this.tokens, required this.compact});

  final List<String> tokens;
  final String compact;
}

bool _containsSubsequence(List<String> source, List<String> alias) {
  if (alias.isEmpty || alias.length > source.length) return false;
  var sourceIndex = 0;
  for (final token in alias) {
    while (sourceIndex < source.length && source[sourceIndex] != token) {
      sourceIndex++;
    }
    if (sourceIndex >= source.length) return false;
    sourceIndex++;
  }
  return true;
}

double _jaccard(Set<String> a, Set<String> b) {
  if (a.isEmpty || b.isEmpty) return 0;
  final intersection = a.intersection(b).length;
  final union = a.length + b.length - intersection;
  return union == 0 ? 0 : intersection / union;
}

List<String> _scoringTokens(String value) {
  final tokens = _normalizedTokens(value);
  if (tokens.isEmpty) return const [];
  return [for (final token in tokens) _singularize(token)];
}

double _nameSimilarity(
  List<String> sourceTokens,
  List<String> candidateTokens,
  String candidateCompact,
) {
  if (sourceTokens.isEmpty || candidateTokens.isEmpty) return 0;
  final sourceSet = sourceTokens.toSet();
  final candidateSet = candidateTokens.toSet();
  final intersection = sourceSet.intersection(candidateSet).length;
  final union = sourceSet.length + candidateSet.length - intersection;
  final jaccard = union == 0 ? 0.0 : intersection / union;
  final coverage = intersection / sourceSet.length;
  var score = jaccard * 0.6 + coverage * 0.4;
  final sourceCompact = sourceTokens.join();
  if (sourceCompact.length >= 4 && candidateCompact.contains(sourceCompact)) {
    score = math.max(score, 0.9);
  }
  return score;
}

/// Normalized display/search form of an exercise label for the owner import.
///
/// Exposed for tests and documentation of the matcher.
String normalizeOwnerJournalExerciseName(String value) =>
    _normalizedTokens(value).join(' ');

/// Stable key for grouping source labels across imported sessions.
String ownerJournalSourceNameKey(String value) {
  final tokens = _normalizedTokens(value);
  if (tokens.isEmpty) return '';
  return [for (final token in tokens) _singularize(token)].join(' ');
}

const Map<String, String> _curatedSourceAliases = {
  'roman chair': 'Hyperextensions_Back_Extensions',
  'standing crunch': 'Standing_Rope_Crunch',
  'deadlift': 'Barbell_Deadlift',
  'dead lift': 'Barbell_Deadlift',
  'leg raise': 'Hanging_Leg_Raise',
  'leg raise bench': 'Flat_Bench_Lying_Leg_Raise',
  'hanging leg raise': 'Hanging_Leg_Raise',
  'hip abduction': 'Thigh_Abductor',
  'hip abduction outer': 'Thigh_Abductor',
  'hip abduction inner': 'Thigh_Adductor',
  'chest press': 'Machine_Bench_Press',
  'calf raise': 'Standing_Calf_Raises',
  'calf extension': 'Standing_Calf_Raises',
  'lateral raise': 'Side_Lateral_Raise',
  'deltoid raise': 'Side_Lateral_Raise',
  'pull down': 'Wide-Grip_Lat_Pulldown',
  'pulldown': 'Wide-Grip_Lat_Pulldown',
  'back extension': 'Hyperextensions_Back_Extensions',
  'cable ab': 'Cable_Crunch',
  'cable crunch': 'Cable_Crunch',
  'plank': 'Plank',
  'leg extension': 'Leg_Extensions',
  'russian twist': 'Russian_Twist',
  'seated row': 'Seated_Cable_Rows',
  'seated cable row': 'Seated_Cable_Rows',
  'cable row': 'Seated_Cable_Rows',
  'row': 'Seated_Cable_Rows',
  'standing row': 'Bent_Over_Two-Dumbbell_Row',
  'bent row': 'Bent_Over_Two-Dumbbell_Row',
  'bent dumbbell row': 'Bent_Over_Two-Dumbbell_Row',
  'bend dumbbell row': 'Bent_Over_Two-Dumbbell_Row',
  'single arm row': 'One-Arm_Dumbbell_Row',
  'arm curl': 'Barbell_Curl',
  'standing arm curl': 'Barbell_Curl',
  'standing bar curl': 'Barbell_Curl',
  'bench press': 'Barbell_Bench_Press_-_Medium_Grip',
  'seated squat': 'Chair_Squat',
  'pull up': 'Pullups',
  'dip': 'Dips_-_Chest_Version',
  'tricep dip': 'Dips_-_Triceps_Version',
  'declined chest press': 'Leverage_Decline_Chest_Press',
  'chest press declined': 'Leverage_Decline_Chest_Press',
  'shoulder press': 'Dumbbell_Shoulder_Press',
  'sholder press': 'Dumbbell_Shoulder_Press',
  'overhead press': 'Barbell_Shoulder_Press',
  'over head press': 'Barbell_Shoulder_Press',
  'shoulder shrug': 'Barbell_Shrug',
  'sholder shrug': 'Barbell_Shrug',
  'shrug': 'Barbell_Shrug',
  'hip thrust': 'Barbell_Hip_Thrust',
  'farmers carry': 'Farmers_Walk',
  'farmers walk': 'Farmers_Walk',
  'wood chop': 'Standing_Cable_Wood_Chop',
  'lunge': 'Dumbbell_Lunges',
  'lundge': 'Dumbbell_Lunges',
  'reverse lunge': 'Dumbbell_Lunges',
  'reverse lundge': 'Dumbbell_Lunges',
  'tricep extension': 'Cable_Rope_Overhead_Triceps_Extension',
  'tricep press': 'Triceps_Pushdown',
  'chest fly': 'Dumbbell_Flyes',
  'cable fly': 'Cable_Crossover',
  'hip extension': 'Glute_Kickback',
  'reverse row': 'Inverted_Row',
  'seated leg press': 'Leg_Press',
  'front raise': 'Front_Dumbbell_Raise',
  'calf press': 'Calf_Press',
  'dumbbell chest press': 'Dumbbell_Bench_Press',
  'seated chest press': 'Leverage_Chest_Press',
  'machine chest press': 'Leverage_Chest_Press',
  'standing chest press': 'Standing_Cable_Chest_Press',
  'decline chest press': 'Leverage_Decline_Chest_Press',
  'incline chest press': 'Incline_Cable_Chest_Press',
  'chest extension': 'Cable_Crossover',
  'machine row': 'Smith_Machine_Bent_Over_Row',
  'overhead pull': 'Wide-Grip_Lat_Pulldown',
  'bird dog': 'Dead_Bug',
  'ab roll': 'Ab_Roller',
  'bouncing plank': 'Plank',
  'standing tricep': 'Cable_Rope_Overhead_Triceps_Extension',
  'standing cable chest press': 'Standing_Cable_Chest_Press',
  'reverse crunch': 'Reverse_Crunch',
};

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
  if (token.length > 2) {
    if (token.endsWith('ies')) {
      return '${token.substring(0, token.length - 3)}y';
    }
    if (token.endsWith('ches') ||
        token.endsWith('shes') ||
        token.endsWith('xes') ||
        token.endsWith('zes') ||
        token.endsWith('sses')) {
      return token.substring(0, token.length - 2);
    }
    if (token.endsWith('s') && !token.endsWith('ss')) {
      return token.substring(0, token.length - 1);
    }
  }
  return token;
}
