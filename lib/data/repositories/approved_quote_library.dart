/// Approved P1.8 quote library data for Zen Awakening cards.
///
/// This parser is the production boundary over the accepted local quote asset
/// (`assets/data/quotes.json`). It validates the accepted library metadata,
/// all 62 entries, source families, themes, license/provenance fields, and the
/// milestone crosswalk before any row can be seeded into the local `quotes`
/// table. Review UI code is not imported or reused here.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

/// Accepted P1.8 library schema version.
const String kApprovedQuoteSchemaVersion = '1.0';

/// Accepted P1.8 library identifier.
const String kApprovedQuoteLibraryId = 'zen-monkey-quote-library';

/// Accepted P1.8 quote count (D-49).
const int kApprovedQuoteCount = 62;

/// Accepted P1.8 quote asset path.
const String kApprovedQuoteAssetPath = 'assets/data/quotes.json';

/// Stable milestone crosswalk keys carried by the accepted P1.8 asset.
///
/// These match the SPEC §9 milestone triggers and the `milestones.key` values
/// used by P2.6. The domain catalogue must stay in sync with this list.
const List<String> kApprovedMilestoneCrosswalkKeys = [
  'seven_consecutive_four_dimension_targets',
  'first_full_muscle_coverage',
  'hundred_cumulative_workouts',
  'fourteen_consecutive_sleep_targets',
  'thirty_consecutive_days_with_four_or_more_colors',
];

/// Stable source-family keys recorded by P1.8.
const List<String> kApprovedQuoteSourceFamilyKeys = [
  'sutta-central',
  'chinese-wikisource',
  'perseus',
  'latin-library',
];

/// Raised when the quote asset does not satisfy the accepted P1.8 contract.
final class QuoteLibraryValidationException implements Exception {
  /// Creates a validation failure with a stable [code].
  const QuoteLibraryValidationException(this.code, [this.message]);

  /// Stable machine-readable failure code.
  final String code;

  /// Optional human-readable detail.
  final String? message;

  @override
  String toString() =>
      'QuoteLibraryValidationException($code)'
      '${message == null ? '' : ': $message'}';
}

/// One accepted quote entry with its full P1.8 provenance.
final class ApprovedQuoteEntry {
  /// Creates a validated quote entry.
  const ApprovedQuoteEntry({
    required this.id,
    required this.tradition,
    required this.traditionKey,
    required this.author,
    required this.work,
    required this.locator,
    required this.originalLanguage,
    required this.originalLanguageCode,
    required this.originalText,
    required this.textEn,
    required this.textEs,
    required this.textEsTranslationStatus,
    required this.translationStatus,
    required this.sourceFamily,
    required this.sourceEdition,
    required this.provenanceUrl,
    required this.license,
    required this.themes,
    required this.commentaryEn,
    required this.commentaryEs,
    required this.toneReview,
    required this.reviewState,
  });

  /// Stable quote ID (`Q-001` … `Q-062`).
  final String id;

  /// Tradition display label.
  final String tradition;

  /// Tradition token.
  final String traditionKey;

  /// Author or attributed source.
  final String author;

  /// Work title.
  final String work;

  /// Passage locator.
  final String locator;

  /// Source language display name.
  final String originalLanguage;

  /// Source language code.
  final String originalLanguageCode;

  /// Original-language excerpt.
  final String originalText;

  /// English rendering.
  final String textEn;

  /// Spanish rendering.
  final String textEs;

  /// Spanish rendering status note.
  final String textEsTranslationStatus;

  /// English rendering status note.
  final String translationStatus;

  /// Source-family key (`sutta-central`, `chinese-wikisource`, `perseus`,
  /// `latin-library`).
  final String sourceFamily;

  /// Source edition and transcription details.
  final String sourceEdition;

  /// Provenance URL shown as text only; no network request is made.
  final String provenanceUrl;

  /// License and attribution text.
  final String license;

  /// Controlled-vocabulary themes.
  final List<String> themes;

  /// English commentary (1–2 sentences).
  final String commentaryEn;

  /// Spanish commentary (1–2 sentences).
  final String commentaryEs;

  /// Editorial tone review note (kept in the asset; never rendered as a
  /// medical claim).
  final String toneReview;

  /// Review state; only `approved` entries can be seeded.
  final String reviewState;

  /// Combined display string for the schema's `source` column.
  ///
  /// The accepted schema has no separate author/work/locator/source-edition
  /// columns, so all three are preserved in `source` and the author is stored
  /// separately in `attribution`.
  String get sourceDisplay {
    final parts = <String>[];
    if (work.trim().isNotEmpty) parts.add(work.trim());
    if (locator.trim().isNotEmpty) parts.add(locator.trim());
    if (sourceEdition.trim().isNotEmpty) parts.add(sourceEdition.trim());
    return parts.join(' · ');
  }

  /// Combined display string for the schema's `original_language` column,
  /// preserving both the language name and ISO code.
  String get originalLanguageDisplay {
    final name = originalLanguage.trim();
    final code = originalLanguageCode.trim();
    if (name.isEmpty) return code;
    if (code.isEmpty) return name;
    return '$name ($code)';
  }

  /// Combined translation-status note preserving both language statements.
  String get translationStatusDisplay =>
      'EN: ${translationStatus.trim()} ES: ${textEsTranslationStatus.trim()}';
}

/// One milestone→quote crosswalk row from the approved asset.
final class ApprovedQuoteCrosswalk {
  /// Creates a crosswalk row.
  const ApprovedQuoteCrosswalk({
    required this.specDirection,
    required this.recommendedQuoteIds,
    required this.note,
  });

  /// SPEC §9 direction text.
  final String specDirection;

  /// Recommended quote IDs, primary first.
  final List<String> recommendedQuoteIds;

  /// Editorial note.
  final String note;
}

/// One accepted source family.
final class ApprovedQuoteSourceFamily {
  /// Creates a source-family record.
  const ApprovedQuoteSourceFamily({
    required this.key,
    required this.name,
    required this.usedFor,
    required this.textLicense,
    required this.licenseEvidenceUrls,
    required this.note,
  });

  /// Stable source-family key.
  final String key;

  /// Provider display name used in attribution/credits.
  final String name;

  /// What the family supplied.
  final String usedFor;

  /// License statement for the source text.
  final String textLicense;

  /// Evidence URLs (stored as data; never fetched at runtime).
  final List<String> licenseEvidenceUrls;

  /// Provenance note.
  final String note;
}

/// Validated approved quote library.
final class ApprovedQuoteLibrary {
  ApprovedQuoteLibrary._({
    required this.schemaVersion,
    required this.libraryId,
    required this.title,
    required this.feature,
    required this.task,
    required this.reviewState,
    required this.prepared,
    required this.count,
    required this.traditionCounts,
    required this.sourceFamilyCounts,
    required this.summary,
    required this.translationMethod,
    required this.licenseMethod,
    required this.toneMethod,
    required this.reviewNotes,
    required this.recommendedSpecAndCopyChanges,
    required this.milestoneCrosswalk,
    required this.sourceFamilies,
    required this.themeVocabulary,
    required this.quotes,
  }) : quotesById = {for (final quote in quotes) quote.id: quote};

  /// Parses and strictly validates the accepted P1.8 asset JSON.
  ///
  /// Throws [QuoteLibraryValidationException] rather than returning a partial
  /// library. Nothing unapproved, uncredited, or malformed is accepted.
  factory ApprovedQuoteLibrary.fromJson(Map<String, dynamic> json) {
    final path = r'$';
    final schemaVersion = _requireString(json, 'schema_version', path);
    final libraryId = _requireString(json, 'library_id', path);
    final title = _requireString(json, 'title', path);
    final feature = _requireString(json, 'feature', path);
    final task = _requireString(json, 'task', path);
    final reviewState = _requireString(json, 'review_state', path);
    final prepared = _requireString(json, 'prepared', path);
    final count = _requireInt(json, 'count', path);
    final summary = _requireString(json, 'summary', path);
    final translationMethod = _requireString(json, 'translation_method', path);
    final licenseMethod = _requireString(json, 'license_method', path);
    final toneMethod = _requireString(json, 'tone_method', path);

    if (schemaVersion != kApprovedQuoteSchemaVersion) {
      throw QuoteLibraryValidationException(
        'schema_version_unsupported',
        'Expected schema_version $kApprovedQuoteSchemaVersion, got $schemaVersion.',
      );
    }
    if (libraryId != kApprovedQuoteLibraryId) {
      throw QuoteLibraryValidationException(
        'library_id_unsupported',
        'Expected library_id $kApprovedQuoteLibraryId, got $libraryId.',
      );
    }
    if (feature != 'F-006') {
      throw QuoteLibraryValidationException(
        'feature_mismatch',
        'Quote library must belong to F-006.',
      );
    }
    if (reviewState != 'approved') {
      throw QuoteLibraryValidationException(
        'library_not_approved',
        'Only the approved P1.8 library can be seeded.',
      );
    }
    if (count != kApprovedQuoteCount) {
      throw QuoteLibraryValidationException(
        'count_mismatch',
        'Expected $kApprovedQuoteCount accepted quotes, got $count.',
      );
    }
    final preparedDate = DateTime.tryParse(prepared);
    if (preparedDate == null) {
      throw const QuoteLibraryValidationException(
        'prepared_invalid',
        'prepared must be an ISO date.',
      );
    }

    final themeVocabulary = _requireStringList(json, 'theme_vocabulary', path);
    if (themeVocabulary.isEmpty ||
        themeVocabulary.toSet().length != themeVocabulary.length) {
      throw const QuoteLibraryValidationException(
        'theme_vocabulary_invalid',
        'theme_vocabulary must be a non-empty list of unique themes.',
      );
    }
    final themeVocabularySet = themeVocabulary.toSet();

    final sourceFamiliesMap = _requireMap(json, 'source_families', path);
    final sourceFamilies = <String, ApprovedQuoteSourceFamily>{};
    for (final entry in sourceFamiliesMap.entries) {
      final familyPath = '$path.source_families.${entry.key}';
      final sourceFamily = _parseSourceFamily(
        entry.key,
        entry.value,
        familyPath,
      );
      sourceFamilies[sourceFamily.key] = sourceFamily;
    }
    for (final expected in kApprovedQuoteSourceFamilyKeys) {
      if (!sourceFamilies.containsKey(expected)) {
        throw QuoteLibraryValidationException(
          'source_family_missing',
          'Missing accepted source family $expected.',
        );
      }
    }

    final rawQuotes = _requireList(json, 'quotes', path);
    final quotes = <ApprovedQuoteEntry>[];
    final seenIds = <String>{};
    for (var index = 0; index < rawQuotes.length; index++) {
      final quotePath = '$path.quotes[$index]';
      final rawQuote = rawQuotes[index];
      if (rawQuote is! Map) {
        throw QuoteLibraryValidationException(
          'quote_not_object',
          '$quotePath must be an object.',
        );
      }
      final quote = _parseQuote(
        Map<String, dynamic>.from(rawQuote),
        quotePath,
        themeVocabularySet: themeVocabularySet,
        sourceFamilyKeys: sourceFamilies.keys.toSet(),
      );
      if (!seenIds.add(quote.id)) {
        throw QuoteLibraryValidationException(
          'quote_duplicate_id',
          'Duplicate quote id ${quote.id}.',
        );
      }
      quotes.add(quote);
    }
    if (quotes.length != kApprovedQuoteCount) {
      throw QuoteLibraryValidationException(
        'quotes_count_mismatch',
        'Expected $kApprovedQuoteCount quote entries, got ${quotes.length}.',
      );
    }

    final rawTraditionCounts = _requireMap(json, 'tradition_counts', path);
    final traditionCounts = _parseCountMap(
      rawTraditionCounts,
      '$path.tradition_counts',
    );
    final computedTraditionCounts = <String, int>{};
    for (final quote in quotes) {
      computedTraditionCounts[quote.tradition] =
          (computedTraditionCounts[quote.tradition] ?? 0) + 1;
    }
    _requireEqualCounts(
      'tradition_counts_mismatch',
      'tradition_counts',
      traditionCounts,
      computedTraditionCounts,
    );

    final rawSourceFamilyCounts = _requireMap(
      json,
      'source_family_counts',
      path,
    );
    final sourceFamilyCounts = _parseCountMap(
      rawSourceFamilyCounts,
      '$path.source_family_counts',
    );
    final computedFamilyCounts = <String, int>{};
    for (final quote in quotes) {
      computedFamilyCounts[quote.sourceFamily] =
          (computedFamilyCounts[quote.sourceFamily] ?? 0) + 1;
    }
    _requireEqualCounts(
      'source_family_counts_mismatch',
      'source_family_counts',
      sourceFamilyCounts,
      computedFamilyCounts,
    );

    final rawCrosswalk = _requireMap(json, 'milestone_crosswalk', path);
    final crosswalk = <String, ApprovedQuoteCrosswalk>{};
    for (final entry in rawCrosswalk.entries) {
      final crosswalkPath = '$path.milestone_crosswalk.${entry.key}';
      if (entry.value is! Map) {
        throw QuoteLibraryValidationException(
          'crosswalk_not_object',
          '$crosswalkPath must be an object.',
        );
      }
      final value = Map<String, dynamic>.from(entry.value as Map);
      final recommended = _requireStringList(
        value,
        'recommended',
        crosswalkPath,
      );
      if (recommended.isEmpty) {
        throw QuoteLibraryValidationException(
          'crosswalk_recommended_empty',
          '$crosswalkPath has no recommended quote.',
        );
      }
      for (final quoteId in recommended) {
        if (!seenIds.contains(quoteId)) {
          throw QuoteLibraryValidationException(
            'crosswalk_unknown_quote',
            '$crosswalkPath references unknown quote $quoteId.',
          );
        }
      }
      crosswalk[entry.key] = ApprovedQuoteCrosswalk(
        specDirection: _requireString(value, 'spec_direction', crosswalkPath),
        recommendedQuoteIds: recommended,
        note: _requireString(value, 'note', crosswalkPath),
      );
    }
    for (final expected in kApprovedMilestoneCrosswalkKeys) {
      if (!crosswalk.containsKey(expected)) {
        throw QuoteLibraryValidationException(
          'crosswalk_missing',
          'Missing milestone crosswalk key $expected.',
        );
      }
    }

    final reviewNotes = _requireStringList(json, 'review_notes', path);
    final recommendedChanges = _requireStringList(
      json,
      'recommended_spec_and_copy_changes',
      path,
    );
    final omitted = _requireList(json, 'omitted_attributions', path);
    for (var index = 0; index < omitted.length; index++) {
      if (omitted[index] is! Map) {
        throw QuoteLibraryValidationException(
          'omitted_not_object',
          '$path.omitted_attributions[$index] must be an object.',
        );
      }
      final value = Map<String, dynamic>.from(omitted[index] as Map);
      for (final key in [
        'saying',
        'common_attribution',
        'reason',
        'decision',
      ]) {
        _requireString(value, key, '$path.omitted_attributions[$index]');
      }
    }

    return ApprovedQuoteLibrary._(
      schemaVersion: schemaVersion,
      libraryId: libraryId,
      title: title,
      feature: feature,
      task: task,
      reviewState: reviewState,
      prepared: prepared,
      count: count,
      traditionCounts: traditionCounts,
      sourceFamilyCounts: sourceFamilyCounts,
      summary: summary,
      translationMethod: translationMethod,
      licenseMethod: licenseMethod,
      toneMethod: toneMethod,
      reviewNotes: reviewNotes,
      recommendedSpecAndCopyChanges: recommendedChanges,
      milestoneCrosswalk: crosswalk,
      sourceFamilies: sourceFamilies,
      themeVocabulary: themeVocabulary,
      quotes: quotes,
    );
  }

  /// Asset schema version (`1.0`).
  final String schemaVersion;

  /// Library identifier.
  final String libraryId;

  /// Human-readable title.
  final String title;

  /// Feature ID (`F-006`).
  final String feature;

  /// Source task (`P1.8`).
  final String task;

  /// Review state (`approved`).
  final String reviewState;

  /// Preparation date (`YYYY-MM-DD`).
  final String prepared;

  /// Accepted quote count.
  final int count;

  /// Declared tradition counts.
  final Map<String, int> traditionCounts;

  /// Declared source-family counts.
  final Map<String, int> sourceFamilyCounts;

  /// Library summary.
  final String summary;

  /// Translation method statement.
  final String translationMethod;

  /// License method statement.
  final String licenseMethod;

  /// Tone method statement.
  final String toneMethod;

  /// Review notes.
  final List<String> reviewNotes;

  /// Recommended spec/copy changes recorded by P1.8.
  final List<String> recommendedSpecAndCopyChanges;

  /// Milestone crosswalk keyed by stable milestone key.
  final Map<String, ApprovedQuoteCrosswalk> milestoneCrosswalk;

  /// Source families keyed by family key.
  final Map<String, ApprovedQuoteSourceFamily> sourceFamilies;

  /// Controlled theme vocabulary.
  final List<String> themeVocabulary;

  /// Accepted quotes in asset order.
  final List<ApprovedQuoteEntry> quotes;

  /// Accepted quotes keyed by stable ID.
  final Map<String, ApprovedQuoteEntry> quotesById;

  /// Re-checks the invariants required before writing local `quotes` rows.
  ///
  /// This is intentionally explicit: seeding must never admit draft,
  /// deprecated, uncredited, or incomplete content.
  void requireSeedingEligible() {
    if (reviewState != 'approved' || count != kApprovedQuoteCount) {
      throw const QuoteLibraryValidationException(
        'library_not_eligible',
        'Only the approved 62-quote library may be seeded.',
      );
    }
    if (quotes.length != kApprovedQuoteCount ||
        quotesById.length != kApprovedQuoteCount) {
      throw const QuoteLibraryValidationException(
        'quotes_not_eligible',
        'The approved quote library is incomplete or has duplicate IDs.',
      );
    }
    for (final quote in quotes) {
      if (quote.reviewState != 'approved') {
        throw QuoteLibraryValidationException(
          'quote_not_approved',
          'Quote ${quote.id} is not approved.',
        );
      }
      if (quote.author.trim().isEmpty ||
          quote.work.trim().isEmpty ||
          quote.locator.trim().isEmpty ||
          quote.sourceEdition.trim().isEmpty ||
          quote.license.trim().isEmpty ||
          quote.provenanceUrl.trim().isEmpty ||
          quote.textEn.trim().isEmpty ||
          quote.textEs.trim().isEmpty ||
          quote.commentaryEn.trim().isEmpty ||
          quote.commentaryEs.trim().isEmpty) {
        throw QuoteLibraryValidationException(
          'quote_provenance_incomplete',
          'Quote ${quote.id} is missing required attribution or content.',
        );
      }
    }
  }
}

/// Loads the approved quote library from an injected local asset source.
abstract interface class QuoteLibrarySource {
  /// Loads and validates the approved P1.8 library.
  Future<ApprovedQuoteLibrary> load();
}

/// Local asset-backed [QuoteLibrarySource] (no network).
final class AssetQuoteLibrarySource implements QuoteLibrarySource {
  /// Creates the source over [bundle] (defaults to the root bundle).
  AssetQuoteLibrarySource({
    AssetBundle? bundle,
    this.assetPath = kApprovedQuoteAssetPath,
  }) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;

  /// Local asset path.
  final String assetPath;

  @override
  Future<ApprovedQuoteLibrary> load() async {
    final raw = await _bundle.loadString(assetPath);
    final dynamic decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (error) {
      throw QuoteLibraryValidationException(
        'asset_json_invalid',
        error.message,
      );
    }
    if (decoded is! Map) {
      throw const QuoteLibraryValidationException(
        'asset_not_object',
        'Quote library JSON root must be an object.',
      );
    }
    return ApprovedQuoteLibrary.fromJson(Map<String, dynamic>.from(decoded));
  }
}

ApprovedQuoteEntry _parseQuote(
  Map<String, dynamic> json,
  String path, {
  required Set<String> themeVocabularySet,
  required Set<String> sourceFamilyKeys,
}) {
  String required(String key) => _requireString(json, key, path);

  final id = required('id');
  if (!RegExp(r'^Q-\d{3}$').hasMatch(id)) {
    throw QuoteLibraryValidationException(
      'quote_id_invalid',
      '$path has an invalid quote id $id.',
    );
  }
  final reviewState = required('review_state');
  if (reviewState != 'approved') {
    throw QuoteLibraryValidationException(
      'quote_not_approved',
      'Quote $id is not approved (state: $reviewState).',
    );
  }
  final sourceFamily = required('source_family');
  if (!sourceFamilyKeys.contains(sourceFamily)) {
    throw QuoteLibraryValidationException(
      'quote_source_family_unknown',
      'Quote $id has unknown source family $sourceFamily.',
    );
  }
  final themes = _requireStringList(json, 'themes', path);
  if (themes.isEmpty) {
    throw QuoteLibraryValidationException(
      'quote_themes_empty',
      'Quote $id has no themes.',
    );
  }
  if (themes.toSet().length != themes.length) {
    throw QuoteLibraryValidationException(
      'quote_themes_duplicate',
      'Quote $id has duplicate themes.',
    );
  }
  for (final theme in themes) {
    if (!themeVocabularySet.contains(theme)) {
      throw QuoteLibraryValidationException(
        'quote_theme_unknown',
        'Quote $id uses unknown theme $theme.',
      );
    }
  }
  final provenanceUrl = required('provenance_url');
  final uri = Uri.tryParse(provenanceUrl);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    throw QuoteLibraryValidationException(
      'quote_provenance_url_invalid',
      'Quote $id must carry an https provenance URL.',
    );
  }

  return ApprovedQuoteEntry(
    id: id,
    tradition: required('tradition'),
    traditionKey: required('tradition_key'),
    author: required('author'),
    work: required('work'),
    locator: required('locator'),
    originalLanguage: required('original_language'),
    originalLanguageCode: required('original_language_code'),
    originalText: required('original_text'),
    textEn: required('text_en'),
    textEs: required('text_es'),
    textEsTranslationStatus: required('text_es_translation_status'),
    translationStatus: required('translation_status'),
    sourceFamily: sourceFamily,
    sourceEdition: required('source_edition'),
    provenanceUrl: provenanceUrl,
    license: required('license'),
    themes: themes,
    commentaryEn: required('commentary_en'),
    commentaryEs: required('commentary_es'),
    toneReview: required('tone_review'),
    reviewState: reviewState,
  );
}

ApprovedQuoteSourceFamily _parseSourceFamily(
  String key,
  Object? raw,
  String path,
) {
  if (raw is! Map) {
    throw QuoteLibraryValidationException(
      'source_family_not_object',
      '$path must be an object.',
    );
  }
  final json = Map<String, dynamic>.from(raw);
  final evidenceUrls = _requireStringList(json, 'license_evidence_urls', path);
  if (evidenceUrls.isEmpty) {
    throw QuoteLibraryValidationException(
      'source_family_evidence_missing',
      '$path has no license evidence URLs.',
    );
  }
  for (final url in evidenceUrls) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw QuoteLibraryValidationException(
        'source_family_evidence_invalid',
        '$path has an invalid license evidence URL.',
      );
    }
  }
  return ApprovedQuoteSourceFamily(
    key: key,
    name: _requireString(json, 'name', path),
    usedFor: _requireString(json, 'used_for', path),
    textLicense: _requireString(json, 'text_license', path),
    licenseEvidenceUrls: evidenceUrls,
    note: _requireString(json, 'note', path),
  );
}

void _requireEqualCounts(
  String code,
  String label,
  Map<String, int> declared,
  Map<String, int> computed,
) {
  if (declared.length != computed.length) {
    throw QuoteLibraryValidationException(
      code,
      '$label does not match the quote entries.',
    );
  }
  for (final entry in computed.entries) {
    if (declared[entry.key] != entry.value) {
      throw QuoteLibraryValidationException(
        code,
        '$label.${entry.key} does not match the quote entries.',
      );
    }
  }
}

Map<String, int> _parseCountMap(Map<String, dynamic> json, String path) {
  final result = <String, int>{};
  for (final entry in json.entries) {
    final value = entry.value;
    if (value is! int || value < 0) {
      throw QuoteLibraryValidationException(
        'count_invalid',
        '$path.${entry.key} must be a non-negative integer.',
      );
    }
    result[entry.key] = value;
  }
  return result;
}

Map<String, dynamic> _requireMap(
  Map<String, dynamic> json,
  String key,
  String path,
) {
  final value = json[key];
  if (value is! Map) {
    throw QuoteLibraryValidationException(
      'field_not_object',
      '$path.$key must be an object.',
    );
  }
  return Map<String, dynamic>.from(value);
}

List<dynamic> _requireList(Map<String, dynamic> json, String key, String path) {
  final value = json[key];
  if (value is! List) {
    throw QuoteLibraryValidationException(
      'field_not_list',
      '$path.$key must be a list.',
    );
  }
  return value;
}

List<String> _requireStringList(
  Map<String, dynamic> json,
  String key,
  String path,
) {
  final value = json[key];
  if (value is! List) {
    throw QuoteLibraryValidationException(
      'field_not_list',
      '$path.$key must be a list of strings.',
    );
  }
  final result = <String>[];
  for (final item in value) {
    if (item is! String || item.trim().isEmpty) {
      throw QuoteLibraryValidationException(
        'field_list_item_invalid',
        '$path.$key must contain only non-empty strings.',
      );
    }
    result.add(item);
  }
  return result;
}

String _requireString(Map<String, dynamic> json, String key, String path) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw QuoteLibraryValidationException(
      'field_required',
      '$path.$key must be a non-empty string.',
    );
  }
  return value;
}

int _requireInt(Map<String, dynamic> json, String key, String path) {
  final value = json[key];
  if (value is! int) {
    throw QuoteLibraryValidationException(
      'field_invalid',
      '$path.$key must be an integer.',
    );
  }
  return value;
}
