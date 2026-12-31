/// Production seeding of the accepted P1.12 wiki reference tables.
///
/// Reads only the approved local assets (`exercise_wiki.json`,
/// `muscle_wiki.json`, and `wiki_terms.json`) and idempotently replaces the
/// accepted wiki tables: claims, citations, direct claim-citation links,
/// glossary terms, single-target term aliases, and their localized text.
///
/// This seeder does not create or modify profile, starter, owner-import,
/// workout, economy, or taxonomy rows. It does not fabricate evidence or
/// rewrite accepted prose: every stored value is copied from the validated
/// asset, except deterministic identity keys for claims/citations and the
/// exercise-name localized keys required by the existing exercise table.
/// The DB schema has no direct/indirect citation flag, so only direct
/// `citation_ids` links are seeded; indirect context citations remain in the
/// asset-backed wiki UI.
library;

import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../app_database.dart' as db;

/// Result of one wiki seeding pass.
final class WikiSeedReport {
  /// Creates a seed report.
  const WikiSeedReport({
    required this.skipped,
    required this.claims,
    required this.citations,
    required this.claimCitations,
    required this.terms,
    required this.aliases,
    required this.localizedText,
  });

  /// True when the accepted counts were already present and no write ran.
  final bool skipped;

  /// Seeded claim count.
  final int claims;

  /// Seeded citation count.
  final int citations;

  /// Seeded direct claim-citation links.
  final int claimCitations;

  /// Seeded glossary term count.
  final int terms;

  /// Seeded single-target term alias count.
  final int aliases;

  /// Seeded localized-text rows.
  final int localizedText;
}

/// Raised when an installed asset is not the accepted wiki seed data.
final class WikiSeedValidationException implements Exception {
  /// Creates a validation exception.
  const WikiSeedValidationException(this.message);

  /// Human-readable reason.
  final String message;

  @override
  String toString() => 'WikiSeedValidationException: $message';
}

/// Seeds accepted wiki tables into the local database.
final class DriftWikiSeeder {
  /// Creates the seeder over [database] and an optional [bundle].
  DriftWikiSeeder({required db.AppDatabase database, AssetBundle? bundle})
    : _database = database,
      _bundle = bundle ?? rootBundle;

  final db.AppDatabase _database;
  final AssetBundle _bundle;

  /// Counts expected for the accepted P1.12 dataset.
  static const expectedClaims = 2985;
  static const expectedCitations = 106;
  static const expectedClaimCitations = 4115;
  static const expectedTerms = 120;
  static const expectedAliases = 748;
  static const expectedLocalizedText = 12402;

  /// Seeds or refreshes the accepted wiki tables.
  ///
  /// The fast path runs six indexed counts and skips parsing the large assets
  /// when the exact accepted counts are already present. Otherwise the whole
  /// asset set is validated before the transaction starts, then the accepted
  /// wiki tables are atomically replaced. Existing state in other tables and
  /// taxonomy localized text is preserved.
  Future<WikiSeedReport> seedApprovedWiki() async {
    final existing = await _counts();
    if (_isAcceptedCountShape(existing)) {
      return WikiSeedReport(
        skipped: true,
        claims: existing.claims,
        citations: existing.citations,
        claimCitations: existing.claimCitations,
        terms: existing.terms,
        aliases: existing.aliases,
        localizedText: existing.localizedText,
      );
    }

    final plan = await _loadPlan();
    await _database.transaction(() async {
      await _database.delete(_database.wikiClaimCitations).go();
      await _database.delete(_database.wikiClaims).go();
      await _database.delete(_database.wikiCitations).go();
      await _database.delete(_database.wikiTermAliases).go();
      await _database.delete(_database.wikiTerms).go();
      await (_database.delete(
        _database.localizedText,
      )..where((table) => table.key.like('wiki.%'))).go();

      await _database.batch((batch) {
        batch.insertAll(_database.wikiTerms, plan.terms);
        batch.insertAll(_database.wikiTermAliases, plan.aliases);
      });
      await _database.batch((batch) {
        batch.insertAll(_database.wikiCitations, plan.citations);
      });
      await _database.batch((batch) {
        batch.insertAll(_database.wikiClaims, plan.claims);
      });
      await _database.batch((batch) {
        batch.insertAll(_database.localizedText, plan.localizedText);
      });
      await _database.batch((batch) {
        batch.insertAll(_database.wikiClaimCitations, plan.claimCitations);
      });
    });

    final counts = await _counts();
    if (!_isAcceptedCountShape(counts)) {
      throw const WikiSeedValidationException(
        'Seeded wiki tables do not match the accepted dataset counts.',
      );
    }
    return WikiSeedReport(
      skipped: false,
      claims: counts.claims,
      citations: counts.citations,
      claimCitations: counts.claimCitations,
      terms: counts.terms,
      aliases: counts.aliases,
      localizedText: counts.localizedText,
    );
  }

  Future<_WikiCounts> _counts() async {
    Future<int> count(String sql) async {
      final row = await _database.customSelect(sql).getSingle();
      return row.read<int>('c');
    }

    return _WikiCounts(
      claims: await count('SELECT COUNT(*) AS c FROM wiki_claims'),
      citations: await count('SELECT COUNT(*) AS c FROM wiki_citations'),
      claimCitations: await count(
        'SELECT COUNT(*) AS c FROM wiki_claim_citations',
      ),
      terms: await count('SELECT COUNT(*) AS c FROM wiki_terms'),
      aliases: await count('SELECT COUNT(*) AS c FROM wiki_term_aliases'),
      localizedText: await count(
        "SELECT COUNT(*) AS c FROM localized_text WHERE \"key\" LIKE 'wiki.%'",
      ),
    );
  }

  bool _isAcceptedCountShape(_WikiCounts value) {
    return value.claims == expectedClaims &&
        value.citations == expectedCitations &&
        value.claimCitations == expectedClaimCitations &&
        value.terms == expectedTerms &&
        value.aliases == expectedAliases &&
        value.localizedText == expectedLocalizedText;
  }

  Future<_WikiSeedPlan> _loadPlan() async {
    final raw = await Future.wait([
      _bundle.loadString('assets/data/exercise_wiki.json'),
      _bundle.loadString('assets/data/muscle_wiki.json'),
      _bundle.loadString('assets/data/wiki_terms.json'),
    ]);
    final exerciseJson = _decodeMap('exercise_wiki.json', raw[0]);
    final muscleJson = _decodeMap('muscle_wiki.json', raw[1]);
    final termsJson = _decodeMap('wiki_terms.json', raw[2]);
    _requireDataset(
      exerciseJson,
      'exercise_wiki.json',
      'zen-monkey-exercise-wiki',
    );
    _requireDataset(muscleJson, 'muscle_wiki.json', 'zen-monkey-muscle-wiki');
    _requireDataset(termsJson, 'wiki_terms.json', 'zen-monkey-wiki-terms');

    final terms = <_SeedTerm>[];
    final termIds = <String>{};
    for (final rawTerm
        in _list(exerciseJson, 'exercises').isEmpty
            ? const <dynamic>[]
            : _list(termsJson, 'terms')) {
      terms.add(_parseTerm(rawTerm));
    }
    for (final term in terms) {
      if (!termIds.add(term.id)) {
        throw WikiSeedValidationException('Duplicate term id ${term.id}.');
      }
    }
    if (terms.length != expectedTerms) {
      throw WikiSeedValidationException(
        'Expected $expectedTerms terms, found ${terms.length}.',
      );
    }

    final aliases = <_SeedAlias>[];
    final aliasKeys = <String>{};
    final normalizedAliases = <String>{};
    for (final rawAlias in _list(termsJson, 'aliases')) {
      final parsed = _parseAlias(rawAlias, termIds);
      if (parsed == null) continue;
      if (!aliasKeys.add(
        '${parsed.termId}\u0000${parsed.locale}\u0000${parsed.alias}',
      )) {
        throw WikiSeedValidationException(
          'Duplicate term alias ${parsed.alias}.',
        );
      }
      if (!normalizedAliases.add(
        '${parsed.locale}\u0000${parsed.normalizedAlias}',
      )) {
        throw WikiSeedValidationException(
          'Duplicate normalized alias ${parsed.locale}/${parsed.normalizedAlias}.',
        );
      }
      aliases.add(parsed);
    }
    if (aliases.length != expectedAliases) {
      throw WikiSeedValidationException(
        'Expected $expectedAliases single-target term aliases, found '
        '${aliases.length}.',
      );
    }

    final citationMaps = <String, Map<String, dynamic>>{};
    void collectCitations(Map<String, dynamic> source, String label) {
      for (final item in _list(source, 'citations')) {
        final map = _asMap(item, '$label citation');
        final id = _requiredString(map, 'citation_id', '$label citation');
        final existing = citationMaps[id];
        if (existing != null) {
          _sameCitation(existing, map, id);
        } else {
          citationMaps[id] = map;
        }
      }
    }

    collectCitations(muscleJson, 'muscle_wiki');
    collectCitations(exerciseJson, 'exercise_wiki');
    collectCitations(termsJson, 'wiki_terms');
    final citationIds = citationMaps.keys.toList()..sort();
    if (citationIds.length != expectedCitations) {
      throw WikiSeedValidationException(
        'Expected $expectedCitations unique citations, found '
        '${citationIds.length}.',
      );
    }

    final claims = <_SeedClaim>[];
    final claimIds = <String>{};
    final claimTextKeys = <String>{};
    void collectClaims(Map<String, dynamic> source, String label) {
      for (final item in _list(source, 'claims')) {
        final claim = _parseClaim(item, label);
        if (!claimIds.add(claim.assetId)) {
          throw WikiSeedValidationException(
            'Duplicate claim id ${claim.assetId}.',
          );
        }
        if (!claimTextKeys.add(claim.claimTextKey)) {
          throw WikiSeedValidationException(
            'Duplicate claim text key ${claim.claimTextKey}.',
          );
        }
        claims.add(claim);
      }
    }

    collectClaims(muscleJson, 'muscle_wiki');
    collectClaims(exerciseJson, 'exercise_wiki');
    collectClaims(termsJson, 'wiki_terms');
    if (claims.length != expectedClaims) {
      throw WikiSeedValidationException(
        'Expected $expectedClaims claims, found ${claims.length}.',
      );
    }

    final citationKinds = <String, String>{};
    for (final id in citationIds) {
      final map = citationMaps[id]!;
      citationKinds[id] = _requiredString(map, 'source_kind', 'citation $id');
    }
    for (final claim in claims) {
      for (final id in claim.citationIds) {
        if (!citationIds.contains(id)) {
          throw WikiSeedValidationException(
            'Claim ${claim.assetId} references unknown citation $id.',
          );
        }
      }
      if (claim.evidenceGrade != 'E4') {
        final kinds = {for (final id in claim.citationIds) citationKinds[id]};
        if (!kinds.contains('journal') ||
            !kinds.contains('institutional_education')) {
          throw WikiSeedValidationException(
            '${claim.evidenceGrade} claim ${claim.assetId} lacks direct journal '
            'and institutional citations.',
          );
        }
      }
    }

    final exerciseRows = _list(exerciseJson, 'exercises');
    if (exerciseRows.length != 897) {
      throw WikiSeedValidationException(
        'Expected 897 exercise wiki rows, found ${exerciseRows.length}.',
      );
    }

    final citationIdByAsset = <String, int>{
      for (var i = 0; i < citationIds.length; i++) citationIds[i]: i + 1,
    };
    final sortedClaims = claims.toList()
      ..sort((a, b) => a.assetId.compareTo(b.assetId));
    final claimIdByAsset = <String, int>{
      for (var i = 0; i < sortedClaims.length; i++)
        sortedClaims[i].assetId: i + 1,
    };

    final localized = <String, _SeedLocalizedText>{};
    void addLocalized(
      String key,
      String locale,
      String value,
      String reviewState,
      String lastReviewed,
    ) {
      final mapKey = '$key\u0000$locale';
      final existing = localized[mapKey];
      if (existing != null) {
        if (existing.value != value ||
            existing.reviewState != reviewState ||
            existing.lastReviewed != lastReviewed) {
          throw WikiSeedValidationException(
            'Conflicting localized text for $key/$locale.',
          );
        }
        return;
      }
      localized[mapKey] = _SeedLocalizedText(
        key: key,
        locale: locale,
        value: value,
        reviewState: reviewState,
        lastReviewed: lastReviewed,
      );
    }

    void addTextMap(
      String key,
      Map<String, dynamic> rawText,
      String what,
      String reviewState,
      String lastReviewed,
    ) {
      for (final locale in const ['en', 'es']) {
        final value = rawText[locale];
        if (value is! String || value.trim().isEmpty) {
          throw WikiSeedValidationException(
            'Missing $locale text for $what ($key).',
          );
        }
        addLocalized(key, locale, value, reviewState, lastReviewed);
      }
    }

    for (final term in terms) {
      addTextMap(
        term.labelKey,
        term.label,
        'term ${term.id} label',
        term.reviewState,
        term.lastReviewed,
      );
      addTextMap(
        term.summaryKey,
        term.summary,
        'term ${term.id} summary',
        term.reviewState,
        term.lastReviewed,
      );
    }
    for (final citationId in citationIds) {
      final map = citationMaps[citationId]!;
      final key = 'wiki.citation.$citationId.takeaway';
      addTextMap(
        key,
        _asMap(map['takeaway'], 'citation $citationId takeaway'),
        'citation $citationId takeaway',
        _requiredString(map, 'review_state', 'citation $citationId'),
        _requiredDate(map, 'last_verified', 'citation $citationId'),
      );
    }
    for (final claim in sortedClaims) {
      addTextMap(
        claim.claimTextKey,
        claim.text,
        'claim ${claim.assetId}',
        claim.reviewState,
        claim.lastReviewed,
      );
      if (claim.caveat != null && claim.caveatKey != null) {
        addTextMap(
          claim.caveatKey!,
          claim.caveat!,
          'claim ${claim.assetId} caveat',
          claim.reviewState,
          claim.lastReviewed,
        );
      }
    }
    for (final rawExercise in exerciseRows) {
      final map = _asMap(rawExercise, 'exercise');
      final id = _requiredString(map, 'exercise_id', 'exercise');
      final reviewState = _requiredString(map, 'review_state', 'exercise $id');
      if (reviewState != 'approved' && reviewState != 'reviewed') {
        throw WikiSeedValidationException(
          'Exercise $id is not displayable ($reviewState).',
        );
      }
      final lastReviewed = _requiredDate(map, 'last_reviewed', 'exercise $id');
      addTextMap(
        _requiredString(map, 'summary_key', 'exercise $id'),
        _asMap(map['summary'], 'exercise $id summary'),
        'exercise $id summary',
        reviewState,
        lastReviewed,
      );
      addTextMap(
        _requiredString(map, 'technique_summary_key', 'exercise $id'),
        _asMap(map['technique_summary'], 'exercise $id technique'),
        'exercise $id technique',
        reviewState,
        lastReviewed,
      );
      addTextMap(
        'wiki.exercise.${id.toLowerCase()}.name',
        _asMap(map['localized_names'], 'exercise $id names'),
        'exercise $id names',
        reviewState,
        lastReviewed,
      );
    }

    if (claims.length != expectedClaims) {
      throw WikiSeedValidationException('Claim count changed during parsing.');
    }

    final citationCompanions = <db.WikiCitationsCompanion>[];
    for (final citationId in citationIds) {
      final map = citationMaps[citationId]!;
      citationCompanions.add(
        db.WikiCitationsCompanion.insert(
          id: Value(citationIdByAsset[citationId]!),
          title: _requiredString(map, 'title', 'citation $citationId'),
          authorsOrOrg: _requiredString(
            map,
            'authors_or_org',
            'citation $citationId',
          ),
          year: _requiredInt(map, 'year', 'citation $citationId'),
          venue: _requiredString(map, 'venue', 'citation $citationId'),
          doiOrPmid: Value(_optionalString(map['doi_or_pmid'])),
          url: Value(_optionalString(map['url'])),
          sourceKind: _requiredString(
            map,
            'source_kind',
            'citation $citationId',
          ),
          language: _requiredString(map, 'language', 'citation $citationId'),
          takeawayKey: 'wiki.citation.$citationId.takeaway',
          lastVerified: _requiredDate(
            map,
            'last_verified',
            'citation $citationId',
          ),
          reviewState: _requiredString(
            map,
            'review_state',
            'citation $citationId',
          ),
        ),
      );
    }

    final claimCompanions = <db.WikiClaimsCompanion>[];
    final claimCitationCompanions = <db.WikiClaimCitationsCompanion>[];
    for (final claim in sortedClaims) {
      claimCompanions.add(
        db.WikiClaimsCompanion.insert(
          id: Value(claimIdByAsset[claim.assetId]!),
          subjectKind: claim.subjectKind,
          subjectId: claim.subjectId,
          claimType: claim.claimType,
          claimTextKey: claim.claimTextKey,
          evidenceGrade: claim.evidenceGrade,
          caveatKey: Value(claim.caveatKey),
          reviewState: claim.reviewState,
          lastReviewed: Value(claim.lastReviewed),
        ),
      );
      for (final citationId in claim.citationIds) {
        claimCitationCompanions.add(
          db.WikiClaimCitationsCompanion.insert(
            claimId: claimIdByAsset[claim.assetId]!,
            citationId: citationIdByAsset[citationId]!,
          ),
        );
      }
    }

    final termCompanions = <db.WikiTermsCompanion>[];
    for (final term in terms) {
      termCompanions.add(
        db.WikiTermsCompanion.insert(
          id: term.id,
          termType: term.termType,
          labelKey: term.labelKey,
          summaryKey: term.summaryKey,
          reviewState: term.reviewState,
          lastReviewed: Value(term.lastReviewed),
        ),
      );
    }
    final aliasCompanions = <db.WikiTermAliasesCompanion>[];
    for (final alias in aliases) {
      aliasCompanions.add(
        db.WikiTermAliasesCompanion.insert(
          termId: alias.termId,
          locale: alias.locale,
          alias: alias.alias,
          normalizedAlias: alias.normalizedAlias,
          hotlinkEnabled: Value(alias.hotlinkEnabled),
          sortOrder: Value(alias.sortOrder),
        ),
      );
    }
    final localizedCompanions = <db.LocalizedTextCompanion>[];
    for (final row in localized.values) {
      localizedCompanions.add(
        db.LocalizedTextCompanion.insert(
          key: row.key,
          locale: row.locale,
          valueText: row.value,
          reviewState: row.reviewState,
          lastReviewed: Value(row.lastReviewed),
        ),
      );
    }

    if (citationCompanions.length != expectedCitations ||
        claimCompanions.length != expectedClaims ||
        termCompanions.length != expectedTerms ||
        aliasCompanions.length != expectedAliases ||
        localizedCompanions.length != expectedLocalizedText ||
        claimCitationCompanions.length != expectedClaimCitations) {
      throw WikiSeedValidationException(
        'Parsed wiki plan does not match the accepted counts.',
      );
    }

    return _WikiSeedPlan(
      terms: termCompanions,
      aliases: aliasCompanions,
      citations: citationCompanions,
      claims: claimCompanions,
      localizedText: localizedCompanions,
      claimCitations: claimCitationCompanions,
    );
  }

  Map<String, dynamic> _decodeMap(String label, String text) {
    final decoded = jsonDecode(text);
    return _asMap(decoded, label);
  }

  void _requireDataset(
    Map<String, dynamic> json,
    String label,
    String expectedId,
  ) {
    if (json['dataset_id'] != expectedId) {
      throw WikiSeedValidationException('$label has an unexpected dataset id.');
    }
    if (json['status'] != 'accepted' || json['review_state'] != 'approved') {
      throw WikiSeedValidationException(
        '$label is not the accepted approved dataset.',
      );
    }
    final claims = _list(json, 'claims');
    for (final raw in claims) {
      final claim = _asMap(raw, '$label claim');
      final reviewState = _requiredString(
        claim,
        'review_state',
        '$label claim',
      );
      if (reviewState != 'approved') {
        throw WikiSeedValidationException(
          '$label contains a non-approved claim.',
        );
      }
    }
    for (final raw in _list(json, 'citations')) {
      final citation = _asMap(raw, '$label citation');
      final reviewState = _requiredString(
        citation,
        'review_state',
        '$label citation',
      );
      if (reviewState != 'reviewed' && reviewState != 'approved') {
        throw WikiSeedValidationException(
          '$label contains a non-reviewed citation.',
        );
      }
    }
  }

  _SeedTerm _parseTerm(Object? raw) {
    final map = _asMap(raw, 'term');
    final id = _requiredString(map, 'term_id', 'term');
    final termType = _requiredString(map, 'term_type', 'term $id');
    final labelKey = _requiredString(map, 'label_key', 'term $id');
    final summaryKey = _requiredString(map, 'summary_key', 'term $id');
    final reviewState = _requiredString(map, 'review_state', 'term $id');
    if (reviewState != 'approved' && reviewState != 'reviewed') {
      throw WikiSeedValidationException('Term $id is not displayable.');
    }
    return _SeedTerm(
      id: id,
      termType: termType,
      labelKey: labelKey,
      summaryKey: summaryKey,
      label: _asMap(map['label'], 'term $id label'),
      summary: _asMap(map['summary'], 'term $id summary'),
      reviewState: reviewState,
      lastReviewed: _requiredDate(map, 'last_reviewed', 'term $id'),
    );
  }

  _SeedAlias? _parseAlias(Object? raw, Set<String> termIds) {
    final map = _asMap(raw, 'alias');
    final targets = _list(map, 'targets');
    if (targets.length != 1) return null;
    final target = _asMap(targets.single, 'alias target');
    if (target['target_kind'] != 'wiki_term') return null;
    final termId = _requiredString(target, 'target_id', 'alias target');
    if (!termIds.contains(termId)) {
      throw WikiSeedValidationException(
        'Alias references unknown term $termId.',
      );
    }
    return _SeedAlias(
      termId: termId,
      locale: _requiredString(map, 'locale', 'alias'),
      alias: _requiredString(map, 'alias', 'alias'),
      normalizedAlias: _requiredString(map, 'normalized_alias', 'alias'),
      hotlinkEnabled: map['hotlink_enabled'] == true,
      sortOrder: map['sort_order'] is num
          ? (map['sort_order'] as num).toInt()
          : 0,
    );
  }

  _SeedClaim _parseClaim(Object? raw, String label) {
    final map = _asMap(raw, '$label claim');
    final id = _requiredString(map, 'claim_id', '$label claim');
    final subjectKind = _requiredString(map, 'subject_kind', 'claim $id');
    const allowedSubjects = {
      'exercise',
      'muscle_region',
      'muscle_group',
      'equipment_family',
      'equipment_subtype',
      'glossary_term',
      'workout_structure',
    };
    if (!allowedSubjects.contains(subjectKind)) {
      throw WikiSeedValidationException(
        'Unsupported subject kind $subjectKind on claim $id.',
      );
    }
    final claimType = _requiredString(map, 'claim_type', 'claim $id');
    const allowedTypes = {
      'definition',
      'anatomy_function',
      'classification',
      'muscle_target',
      'technique',
      'equipment',
      'training_effect',
      'safety_consideration',
    };
    if (!allowedTypes.contains(claimType)) {
      throw WikiSeedValidationException(
        'Unsupported claim type $claimType on claim $id.',
      );
    }
    final grade = _requiredString(map, 'evidence_grade', 'claim $id');
    if (!const {'E1', 'E2', 'E3', 'E4'}.contains(grade)) {
      throw WikiSeedValidationException(
        'Unsupported grade $grade on claim $id.',
      );
    }
    final reviewState = _requiredString(map, 'review_state', 'claim $id');
    if (reviewState != 'approved' && reviewState != 'reviewed') {
      throw WikiSeedValidationException('Claim $id is not displayable.');
    }
    final text = _asMap(map['claim_text'], 'claim $id text');
    final caveatRaw = map['caveat'];
    final caveat = caveatRaw == null
        ? null
        : _asMap(caveatRaw, 'claim $id caveat');
    final providedTextKey = _optionalString(map['claim_text_key']);
    final providedCaveatKey = _optionalString(map['caveat_key']);
    final claimTextKey = providedTextKey ?? 'wiki.claim.$id.claim';
    final caveatKey = caveat == null
        ? null
        : providedCaveatKey ?? 'wiki.claim.$id.caveat';
    return _SeedClaim(
      assetId: id,
      subjectKind: subjectKind,
      subjectId: _requiredString(map, 'subject_id', 'claim $id'),
      claimType: claimType,
      claimTextKey: claimTextKey,
      evidenceGrade: grade,
      caveatKey: caveatKey,
      text: text,
      caveat: caveat,
      reviewState: reviewState,
      lastReviewed: _requiredDate(map, 'last_reviewed', 'claim $id'),
      citationIds: _stringList(map, 'citation_ids'),
    );
  }

  void _sameCitation(
    Map<String, dynamic> first,
    Map<String, dynamic> second,
    String id,
  ) {
    const fields = [
      'title',
      'authors_or_org',
      'year',
      'venue',
      'doi_or_pmid',
      'url',
      'source_kind',
      'language',
      'takeaway',
      'last_verified',
      'review_state',
    ];
    for (final field in fields) {
      if (jsonEncode(first[field]) != jsonEncode(second[field])) {
        throw WikiSeedValidationException(
          'Citation $id differs between accepted assets at $field.',
        );
      }
    }
  }

  Map<String, dynamic> _asMap(Object? raw, String what) {
    if (raw is! Map) {
      throw WikiSeedValidationException('$what is not a JSON object.');
    }
    return Map<String, dynamic>.from(raw);
  }

  List<dynamic> _list(Map<String, dynamic> map, String key) {
    final value = map[key];
    return value is List ? value : const [];
  }

  String _requiredString(Map<String, dynamic> map, String key, String what) {
    final value = map[key];
    if (value is! String || value.trim().isEmpty) {
      throw WikiSeedValidationException('$what is missing $key.');
    }
    return value;
  }

  String _requiredDate(Map<String, dynamic> map, String key, String what) {
    final value = _requiredString(map, key, what);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) {
      throw WikiSeedValidationException('$what has an invalid $key date.');
    }
    return value;
  }

  int _requiredInt(Map<String, dynamic> map, String key, String what) {
    final value = map[key];
    if (value is! num) {
      throw WikiSeedValidationException('$what is missing integer $key.');
    }
    return value.toInt();
  }

  String? _optionalString(Object? value) {
    if (value is! String || value.trim().isEmpty) return null;
    return value;
  }

  List<String> _stringList(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! List) return const [];
    return [
      for (final item in value)
        if (item is String) item,
    ];
  }
}

final class _WikiCounts {
  const _WikiCounts({
    required this.claims,
    required this.citations,
    required this.claimCitations,
    required this.terms,
    required this.aliases,
    required this.localizedText,
  });

  final int claims;
  final int citations;
  final int claimCitations;
  final int terms;
  final int aliases;
  final int localizedText;
}

final class _WikiSeedPlan {
  const _WikiSeedPlan({
    required this.terms,
    required this.aliases,
    required this.citations,
    required this.claims,
    required this.localizedText,
    required this.claimCitations,
  });

  final List<db.WikiTermsCompanion> terms;
  final List<db.WikiTermAliasesCompanion> aliases;
  final List<db.WikiCitationsCompanion> citations;
  final List<db.WikiClaimsCompanion> claims;
  final List<db.LocalizedTextCompanion> localizedText;
  final List<db.WikiClaimCitationsCompanion> claimCitations;
}

final class _SeedTerm {
  const _SeedTerm({
    required this.id,
    required this.termType,
    required this.labelKey,
    required this.summaryKey,
    required this.label,
    required this.summary,
    required this.reviewState,
    required this.lastReviewed,
  });

  final String id;
  final String termType;
  final String labelKey;
  final String summaryKey;
  final Map<String, dynamic> label;
  final Map<String, dynamic> summary;
  final String reviewState;
  final String lastReviewed;
}

final class _SeedAlias {
  const _SeedAlias({
    required this.termId,
    required this.locale,
    required this.alias,
    required this.normalizedAlias,
    required this.hotlinkEnabled,
    required this.sortOrder,
  });

  final String termId;
  final String locale;
  final String alias;
  final String normalizedAlias;
  final bool hotlinkEnabled;
  final int sortOrder;
}

final class _SeedClaim {
  const _SeedClaim({
    required this.assetId,
    required this.subjectKind,
    required this.subjectId,
    required this.claimType,
    required this.claimTextKey,
    required this.evidenceGrade,
    required this.caveatKey,
    required this.text,
    required this.caveat,
    required this.reviewState,
    required this.lastReviewed,
    required this.citationIds,
  });

  final String assetId;
  final String subjectKind;
  final String subjectId;
  final String claimType;
  final String claimTextKey;
  final String evidenceGrade;
  final String? caveatKey;
  final Map<String, dynamic> text;
  final Map<String, dynamic>? caveat;
  final String reviewState;
  final String lastReviewed;
  final List<String> citationIds;
}

final class _SeedLocalizedText {
  const _SeedLocalizedText({
    required this.key,
    required this.locale,
    required this.value,
    required this.reviewState,
    required this.lastReviewed,
  });

  final String key;
  final String locale;
  final String value;
  final String reviewState;
  final String lastReviewed;
}
