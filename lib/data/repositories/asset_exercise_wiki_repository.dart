/// Asset-backed production implementation of [ExerciseWikiRepository].
///
/// Reads only the accepted local P1.12 assets (`exercise_wiki.json`,
/// `muscle_wiki.json`, and `wiki_terms.json`) plus the approved exercise library
/// for exercise detail/search. No network, database seeding, or fabricated
/// content is involved:
///
/// - only `reviewed`/`approved` claims, citations, terms, and taxonomy rows are
///   exposed; draft rows are withheld;
/// - E1–E3 claims are withheld unless their direct citations include at least
///   one journal and one institutional-education source (D-23);
/// - hotlinks include only single-target `hotlink_enabled` aliases, never
///   multi-target/search-only aliases;
/// - localized text resolves requested locale → `en` and marks fallback;
/// - citations remain in their source language; takeaways follow the locale.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import 'asset_exercise_data_source.dart';
import 'exercise_library_repository.dart';
import 'exercise_types.dart';
import 'exercise_wiki_repository.dart';
import 'local_day.dart';
import 'localization_repository.dart';
import 'localized_labels.dart';

/// Production [ExerciseWikiRepository] over approved local JSON assets.
final class AssetExerciseWikiRepository implements ExerciseWikiRepository {
  /// Creates the repository.
  ///
  /// [library] supplies exercise detail/search. When omitted, an
  /// [AssetExerciseLibrary] over the same [bundle] is created.
  AssetExerciseWikiRepository({
    AssetBundle? bundle,
    ExerciseLibraryRepository? library,
  }) : _bundle = bundle ?? rootBundle,
       _library =
           library ?? AssetExerciseDataSource(bundle: bundle ?? rootBundle);

  final AssetBundle _bundle;
  final ExerciseLibraryRepository _library;
  Future<_WikiData>? _future;

  Future<_WikiData> _load() => _future ??= _loadAssets();

  Future<_WikiData> _loadAssets() async {
    final raw = await Future.wait([
      _bundle.loadString('assets/data/exercise_wiki.json'),
      _bundle.loadString('assets/data/muscle_wiki.json'),
      _bundle.loadString('assets/data/wiki_terms.json'),
    ]);
    final exerciseJson = _decodeMap('exercise_wiki.json', raw[0]);
    final muscleJson = _decodeMap('muscle_wiki.json', raw[1]);
    final termsJson = _decodeMap('wiki_terms.json', raw[2]);

    var claimOrder = 0;
    var citationOrder = 0;
    final claimsById = <String, _ParsedClaim>{};
    final claimsBySubject = <String, List<_ParsedClaim>>{};
    final citationsById = <String, _ParsedCitation>{};
    final terms = <_ParsedTerm>[];
    final termsById = <String, _ParsedTerm>{};
    final aliases = <_ParsedAliasRow>[];
    final groups = <_ParsedGroup>[];
    final groupsById = <String, _ParsedGroup>{};
    final regions = <_ParsedRegion>[];
    final regionsById = <String, _ParsedRegion>{};
    final exerciseWikiRows = <String, _ParsedExerciseWikiRow>{};

    final exerciseAllowed = _isDisplayable(exerciseJson['review_state']);
    final muscleAllowed = _isDisplayable(muscleJson['review_state']);
    final termsAllowed = _isDisplayable(termsJson['review_state']);

    void addCitation(Map<String, dynamic> map, {required String label}) {
      final id = map['citation_id'];
      if (id is! String || id.isEmpty) return;
      if (citationsById.containsKey(id)) return;
      if (!_isDisplayable(map['review_state'])) return;
      final lastVerified = LocalDate.tryParse(_stringOr(map['last_verified']));
      if (lastVerified == null) return;
      final sourceKind = _sourceKind(_stringOr(map['source_kind']));
      if (sourceKind == null) return;
      final year = map['year'];
      if (year is! num) return;
      final takeaway = _localizedMap(map['takeaway']);
      if (takeaway.isEmpty) return;
      citationsById[id] = _ParsedCitation(
        id: id,
        order: citationOrder++,
        title: _stringOr(map['title']),
        authorsOrOrg: _stringOr(map['authors_or_org']),
        year: year.toInt(),
        venue: _stringOr(map['venue']),
        doiOrPmid: _optionalString(map['doi_or_pmid']),
        url: _optionalString(map['url']),
        sourceKind: sourceKind,
        language: _stringOr(map['language']),
        takeaway: takeaway,
        lastVerified: lastVerified,
      );
      // `label` is kept for symmetry with parsers that add citations inline.
      assert(label.isNotEmpty);
    }

    void addClaim(Map<String, dynamic> map) {
      final id = map['claim_id'];
      if (id is! String || id.isEmpty) return;
      if (claimsById.containsKey(id)) return;
      if (!_isDisplayable(map['review_state'])) return;
      final subjectKind = _subjectKind(_stringOr(map['subject_kind']));
      final claimType = _claimType(_stringOr(map['claim_type']));
      final grade = _grade(_stringOr(map['evidence_grade']));
      final subjectId = map['subject_id'];
      if (subjectKind == null ||
          claimType == null ||
          grade == null ||
          subjectId is! String ||
          subjectId.isEmpty) {
        return;
      }
      final text = _localizedMap(map['claim_text']);
      if (text.isEmpty) return;
      final claim = _ParsedClaim(
        id: id,
        order: claimOrder++,
        subjectKind: subjectKind,
        subjectId: subjectId,
        claimType: claimType,
        text: text,
        textKey: _optionalString(map['claim_text_key']),
        grade: grade,
        caveat: _localizedMap(map['caveat']),
        caveatKey: _optionalString(map['caveat_key']),
        reviewState: map['review_state'] as String,
        lastReviewed: LocalDate.tryParse(_stringOr(map['last_reviewed'])),
        citationIds: _stringList(map['citation_ids']),
        indirectCitationIds: _stringList(map['indirect_citation_ids']),
        indirectNote: _localizedMap(map['indirect_citation_note']),
      );
      claimsById[id] = claim;
      claimsBySubject
          .putIfAbsent(
            '${claim.subjectKind.name}\u0000${claim.subjectId}',
            () => <_ParsedClaim>[],
          )
          .add(claim);
    }

    if (exerciseAllowed) {
      for (final raw in _list(exerciseJson['citations'])) {
        final map = _asMap(raw);
        if (map != null) addCitation(map, label: 'exercise_wiki');
      }
      for (final raw in _list(exerciseJson['claims'])) {
        final map = _asMap(raw);
        if (map != null) addClaim(map);
      }
      for (final raw in _list(exerciseJson['exercises'])) {
        final map = _asMap(raw);
        if (map == null) continue;
        final id = map['exercise_id'];
        if (id is! String || id.isEmpty) continue;
        if (!_isDisplayable(map['review_state'])) continue;
        exerciseWikiRows[id] = _ParsedExerciseWikiRow(
          sourceName: _optionalString(map['source_name']),
          sourceRef: _optionalString(map['source_ref']),
          reviewState: map['review_state'] as String,
        );
      }
    }

    if (muscleAllowed) {
      for (final raw in _list(muscleJson['citations'])) {
        final map = _asMap(raw);
        if (map != null) addCitation(map, label: 'muscle_wiki');
      }
      for (final raw in _list(muscleJson['claims'])) {
        final map = _asMap(raw);
        if (map != null) addClaim(map);
      }
      for (final raw in _list(muscleJson['groups'])) {
        final map = _asMap(raw);
        if (map == null) continue;
        final group = _parseGroup(map);
        if (group == null) continue;
        if (!_isDisplayable(group.reviewState)) continue;
        groups.add(group);
        groupsById[group.id] = group;
      }
      for (final raw in _list(muscleJson['regions'])) {
        final map = _asMap(raw);
        if (map == null) continue;
        final region = _parseRegion(map);
        if (region == null) continue;
        if (!_isDisplayable(region.reviewState)) continue;
        regions.add(region);
        regionsById[region.id] = region;
      }
    }

    if (termsAllowed) {
      for (final raw in _list(termsJson['citations'])) {
        final map = _asMap(raw);
        if (map != null) addCitation(map, label: 'wiki_terms');
      }
      for (final raw in _list(termsJson['claims'])) {
        final map = _asMap(raw);
        if (map != null) addClaim(map);
      }
      for (final raw in _list(termsJson['terms'])) {
        final map = _asMap(raw);
        if (map == null) continue;
        final term = _parseTerm(map);
        if (term == null) continue;
        if (!_isDisplayable(term.reviewState)) continue;
        terms.add(term);
        termsById[term.id] = term;
      }
      for (final raw in _list(termsJson['aliases'])) {
        final map = _asMap(raw);
        if (map == null) continue;
        final alias = _parseAliasRow(map);
        if (alias != null) aliases.add(alias);
      }
      terms.sort((a, b) {
        final order = a.sortOrder.compareTo(b.sortOrder);
        return order != 0 ? order : a.id.compareTo(b.id);
      });
    }

    return _WikiData(
      exerciseWikiRows: exerciseWikiRows,
      claimsById: claimsById,
      claimsBySubject: claimsBySubject,
      citationsById: citationsById,
      terms: terms,
      termsById: termsById,
      aliases: aliases,
      groups: groups,
      groupsById: groupsById,
      regions: regions,
      regionsById: regionsById,
    );
  }

  // ---------------------------------------------------------------------------
  // ExerciseWikiRepository
  // ---------------------------------------------------------------------------

  @override
  Future<ExerciseWikiEntry?> readExerciseWiki(
    String exerciseId, {
    required String locale,
  }) async {
    final detail = await _library.readExercise(exerciseId, locale: locale);
    if (detail == null) return null;
    final data = await _load();
    final row = data.exerciseWikiRows[exerciseId];
    return ExerciseWikiEntry(
      exercise: detail,
      claims: _claimsFor(data, WikiSubjectKind.exercise, exerciseId, locale),
      sourceName: row?.sourceName,
      sourceRef: row?.sourceRef,
      reviewState: row?.reviewState,
    );
  }

  @override
  Future<List<WikiEvidenceClaim>> readClaims({
    required WikiSubjectKind subjectKind,
    required String subjectId,
    required String locale,
  }) async {
    final data = await _load();
    var resolvedId = subjectId;
    if ((subjectKind == WikiSubjectKind.equipmentFamily ||
            subjectKind == WikiSubjectKind.equipmentSubtype) &&
        resolvedId.startsWith('term.equipment.')) {
      resolvedId = resolvedId.substring('term.equipment.'.length);
    }
    return _claimsFor(data, subjectKind, resolvedId, locale);
  }

  @override
  Future<List<WikiTerm>> readTerms({
    required String locale,
    String? termType,
  }) async {
    final data = await _load();
    final result = <WikiTerm>[];
    for (final raw in data.terms) {
      if (termType != null && raw.termType != termType) continue;
      final term = _termFor(data, raw, locale);
      if (term != null) result.add(term);
    }
    return List.unmodifiable(result);
  }

  @override
  Future<WikiTerm?> readTerm(String termId, {required String locale}) async {
    final data = await _load();
    final raw = data.termsById[termId];
    if (raw == null) return null;
    return _termFor(data, raw, locale);
  }

  @override
  Future<List<HotlinkAlias>> readHotlinkAliases({
    required String locale,
  }) async {
    final data = await _load();
    if (data.aliases.isEmpty) return const [];
    final requested = locale.trim().toLowerCase();
    final language = _languageSubtag(requested);
    var rows = data.aliases
        .where((row) => row.locale.trim().toLowerCase() == requested)
        .toList();
    var sourceLocale = requested;
    var usedFallback = false;
    if (rows.isEmpty) {
      rows = data.aliases
          .where((row) => row.locale.trim().toLowerCase() == language)
          .toList();
      sourceLocale = language;
    }
    if (rows.isEmpty) {
      rows = data.aliases
          .where((row) => row.locale.trim().toLowerCase() == kDefaultLocale)
          .toList();
      sourceLocale = kDefaultLocale;
      usedFallback = language != kDefaultLocale;
    }
    if (rows.isEmpty) return const [];
    final effectiveSourceLocale = rows.first.locale.trim().toLowerCase();
    final result = <HotlinkAlias>[];
    for (final row in rows) {
      if (!row.hotlinkEnabled || row.searchOnly) continue;
      if (row.targets.length != 1) continue;
      final target = row.targets.first;
      LocalizedValue? label;
      var targetKind = HotlinkTargetKind.wikiTerm;
      var targetId = target.id;
      switch (target.kind) {
        case 'wiki_term':
          final term = data.termsById[target.id];
          if (term == null) continue;
          label = _resolve(
            key: term.labelKey.isEmpty
                ? 'wiki.term.${term.id}.label'
                : term.labelKey,
            labels: term.label,
            locale: locale,
          );
          targetKind = HotlinkTargetKind.wikiTerm;
          targetId = term.id;
        case 'muscle_group':
          final group = data.groupsById[target.id];
          if (group == null) continue;
          label = _resolve(
            key: 'wiki.muscle_group.${group.id}.name',
            labels: group.displayName,
            locale: locale,
          );
          targetKind = HotlinkTargetKind.muscleGroup;
          targetId = group.id;
        case 'muscle_region':
          final region = data.regionsById[target.id];
          if (region == null) continue;
          label =
              _resolve(
                key: 'wiki.muscle_region.${region.id}.short_name',
                labels: region.shortName,
                locale: locale,
              ) ??
              _resolve(
                key: 'wiki.muscle_region.${region.id}.canonical_name',
                labels: region.canonicalName,
                locale: locale,
              );
          targetKind = HotlinkTargetKind.muscleRegion;
          targetId = region.id;
        default:
          continue;
      }
      if (label == null) continue;
      final normalized = LocalizedLabels.normalizeSearchPhrase(row.alias);
      if (normalized.isEmpty) continue;
      result.add(
        HotlinkAlias(
          termId: targetId,
          label: label,
          alias: row.alias,
          normalizedAlias: normalized,
          requestedLocale: locale,
          sourceLocale: effectiveSourceLocale,
          usedFallback: usedFallback || sourceLocale != effectiveSourceLocale,
          sortOrder: row.sortOrder,
          targetKind: targetKind,
          targetId: targetId,
        ),
      );
    }
    return List.unmodifiable(result);
  }

  @override
  Future<MuscleGroupWikiEntry?> readMuscleGroup(
    String groupId, {
    required String locale,
  }) async {
    final data = await _load();
    final raw = data.groupsById[groupId];
    if (raw == null) return null;
    return _groupFor(data, raw, locale);
  }

  @override
  Future<MuscleRegionWikiEntry?> readMuscleRegion(
    String regionId, {
    required String locale,
  }) async {
    final data = await _load();
    final raw = data.regionsById[regionId];
    if (raw == null) return null;
    return _regionFor(data, raw, locale);
  }

  @override
  Future<List<WikiSearchResult>> search(WikiSearchQuery query) async {
    final data = await _load();
    final limit = query.limit;
    if (limit != null && limit <= 0) return const [];
    final searchText = query.searchText.trim();
    final queryTokens = _searchTokens(searchText);
    final types = query.types;
    final includeAllTypes = types.isEmpty;

    final candidates = <_SearchCandidate>[];
    final wantsExercise =
        includeAllTypes || types.contains(WikiSearchResultType.exercise);
    if (wantsExercise) {
      final exercises = await _library
          .watchExercises(
            ExerciseLibraryQuery(
              locale: query.locale,
              searchText: searchText.isEmpty ? null : searchText,
              classes: {...query.classes},
              trainingCategories: {...query.trainingCategories},
              bodyAreaIds: {...query.bodyAreaIds},
              equipmentFamilyIds: {...query.equipmentFamilyIds},
              equipmentSubtypeIds: {...query.equipmentSubtypeIds},
            ),
          )
          .first;
      for (final summary in exercises) {
        final label = summary.name;
        final key = LocalizedLabels.normalizeSearchPhrase(label.text);
        final score = _scoreKey(key, searchText, queryTokens);
        candidates.add(
          _SearchCandidate(
            type: WikiSearchResultType.exercise,
            id: summary.id,
            label: label,
            shortDescription: summary.summary,
            matchedAlias: _matchedExerciseKey(summary, searchText, queryTokens),
            score: score,
            sortOrder: 0,
          ),
        );
      }
    }

    if (includeAllTypes || types.contains(WikiSearchResultType.muscleGroup)) {
      for (final group in data.groups) {
        if (!_isDisplayable(group.reviewState)) continue;
        final label = _resolve(
          key: 'wiki.muscle_group.${group.id}.name',
          labels: group.displayName,
          locale: query.locale,
        );
        if (label == null) continue;
        final keys = _groupSearchKeys(data, group);
        final match = _matchKeys(keys, searchText, queryTokens);
        if (match == null) continue;
        candidates.add(
          _SearchCandidate(
            type: WikiSearchResultType.muscleGroup,
            id: group.id,
            label: label,
            shortDescription: _resolve(
              key: 'wiki.muscle_group.${group.id}.summary',
              labels: group.summary,
              locale: query.locale,
            ),
            matchedAlias: match.matched,
            score: match.score,
            sortOrder: group.sortOrder,
          ),
        );
      }
    }

    if (includeAllTypes || types.contains(WikiSearchResultType.muscleRegion)) {
      for (final region in data.regions) {
        if (!_isDisplayable(region.reviewState)) continue;
        final label =
            _resolve(
              key: 'wiki.muscle_region.${region.id}.short_name',
              labels: region.shortName,
              locale: query.locale,
            ) ??
            _resolve(
              key: 'wiki.muscle_region.${region.id}.canonical_name',
              labels: region.canonicalName,
              locale: query.locale,
            );
        if (label == null) continue;
        final keys = _regionSearchKeys(data, region);
        final match = _matchKeys(keys, searchText, queryTokens);
        if (match == null) continue;
        candidates.add(
          _SearchCandidate(
            type: WikiSearchResultType.muscleRegion,
            id: region.id,
            label: label,
            shortDescription: _resolve(
              key: 'wiki.muscle_region.${region.id}.summary',
              labels: region.summary,
              locale: query.locale,
            ),
            matchedAlias: match.matched,
            score: match.score,
            sortOrder: region.sortOrder,
          ),
        );
      }
    }

    if (includeAllTypes ||
        types.contains(WikiSearchResultType.equipmentFamily) ||
        types.contains(WikiSearchResultType.equipmentSubtype) ||
        types.contains(WikiSearchResultType.term)) {
      for (final term in data.terms) {
        if (!_isDisplayable(term.reviewState)) continue;
        final type = _termSearchType(term.termType);
        if (!includeAllTypes && !types.contains(type)) continue;
        final label = _resolve(
          key: term.labelKey.isEmpty
              ? 'wiki.term.${term.id}.label'
              : term.labelKey,
          labels: term.label,
          locale: query.locale,
        );
        if (label == null) continue;
        final keys = _termSearchKeys(data, term);
        final match = _matchKeys(keys, searchText, queryTokens);
        if (match == null) continue;
        final resultId = switch (type) {
          WikiSearchResultType.equipmentFamily =>
            term.equipmentFamilyId ?? term.id,
          WikiSearchResultType.equipmentSubtype =>
            term.equipmentSubtypeId ?? term.id,
          _ => term.id,
        };
        candidates.add(
          _SearchCandidate(
            type: type,
            id: resultId,
            label: label,
            shortDescription: _resolve(
              key: term.summaryKey.isEmpty
                  ? 'wiki.term.${term.id}.summary'
                  : term.summaryKey,
              labels: term.summary,
              locale: query.locale,
            ),
            matchedAlias: match.matched,
            score: match.score,
            sortOrder: term.sortOrder,
          ),
        );
      }
    }

    final seen = <String>{};
    final unique = <_SearchCandidate>[];
    for (final candidate in candidates) {
      if (seen.add('${candidate.type.name}:${candidate.id}')) {
        unique.add(candidate);
      }
    }
    unique.sort((a, b) {
      final score = a.score.compareTo(b.score);
      if (score != 0) return score;
      final type = _typeRank(a.type).compareTo(_typeRank(b.type));
      if (type != 0) return type;
      final order = a.sortOrder.compareTo(b.sortOrder);
      if (order != 0) return order;
      final label = a.label.text.compareTo(b.label.text);
      if (label != 0) return label;
      return a.id.compareTo(b.id);
    });
    final bounded = limit == null ? unique : unique.take(limit);
    return List.unmodifiable([
      for (final candidate in bounded)
        WikiSearchResult(
          type: candidate.type,
          id: candidate.id,
          label: candidate.label,
          shortDescription: candidate.shortDescription,
          matchedAlias: candidate.matchedAlias,
        ),
    ]);
  }

  // ---------------------------------------------------------------------------
  // Resolution helpers
  // ---------------------------------------------------------------------------

  List<WikiEvidenceClaim> _claimsFor(
    _WikiData data,
    WikiSubjectKind subjectKind,
    String subjectId,
    String locale,
  ) {
    final claims =
        data.claimsBySubject['${subjectKind.name}\u0000$subjectId'] ??
        const <_ParsedClaim>[];
    final result = <WikiEvidenceClaim>[];
    for (final claim in claims) {
      final resolved = _evidenceFor(data, claim, locale);
      if (resolved != null) result.add(resolved);
    }
    return List.unmodifiable(result);
  }

  List<WikiEvidenceClaim> _claimsByIds(
    _WikiData data,
    Iterable<String> ids,
    String locale,
  ) {
    final result = <WikiEvidenceClaim>[];
    for (final id in ids) {
      final claim = data.claimsById[id];
      if (claim == null) continue;
      final resolved = _evidenceFor(data, claim, locale);
      if (resolved != null) result.add(resolved);
    }
    return List.unmodifiable(result);
  }

  WikiEvidenceClaim? _evidenceFor(
    _WikiData data,
    _ParsedClaim raw,
    String locale,
  ) {
    if (!_isDisplayable(raw.reviewState)) return null;
    final textKey = raw.textKey ?? 'wiki.claim.${raw.id}';
    final text = _resolve(key: textKey, labels: raw.text, locale: locale);
    if (text == null) return null;
    final direct = _citationsFor(data, raw.citationIds, locale);
    if (raw.grade != EvidenceGrade.e4) {
      final hasJournal = direct.any(
        (citation) => citation.sourceKind == CitationSourceKind.journal,
      );
      final hasInstitutional = direct.any(
        (citation) =>
            citation.sourceKind == CitationSourceKind.institutionalEducation,
      );
      if (!hasJournal || !hasInstitutional) return null;
    }
    final caveat = raw.caveat.isEmpty
        ? null
        : _resolve(
            key: raw.caveatKey ?? 'wiki.claim.${raw.id}.caveat',
            labels: raw.caveat,
            locale: locale,
          );
    final indirect = _citationsFor(data, raw.indirectCitationIds, locale);
    final indirectNote = raw.indirectNote.isEmpty
        ? null
        : _resolve(
            key: 'wiki.claim.${raw.id}.indirect_note',
            labels: raw.indirectNote,
            locale: locale,
          );
    return WikiEvidenceClaim(
      claim: WikiClaim(
        id: raw.order,
        stableId: raw.id,
        subjectKind: raw.subjectKind,
        subjectId: raw.subjectId,
        claimType: raw.claimType,
        text: text,
        evidenceGrade: raw.grade,
        caveat: caveat,
        lastReviewed: raw.lastReviewed,
        reviewState: raw.reviewState,
      ),
      citations: direct,
      indirectCitations: indirect,
      indirectCitationNote: indirectNote,
    );
  }

  List<WikiCitation> _citationsFor(
    _WikiData data,
    Iterable<String> ids,
    String locale,
  ) {
    final result = <WikiCitation>[];
    final seen = <String>{};
    for (final id in ids) {
      if (!seen.add(id)) continue;
      final raw = data.citationsById[id];
      if (raw == null) continue;
      final takeaway = _resolve(
        key: 'wiki.citation.${raw.id}.takeaway',
        labels: raw.takeaway,
        locale: locale,
      );
      if (takeaway == null) continue;
      result.add(
        WikiCitation(
          id: raw.order,
          stableId: raw.id,
          title: raw.title,
          authorsOrOrg: raw.authorsOrOrg,
          year: raw.year,
          venue: raw.venue,
          doiOrPmid: raw.doiOrPmid,
          url: raw.url,
          sourceKind: raw.sourceKind,
          language: raw.language,
          takeaway: takeaway,
          lastVerified: raw.lastVerified,
        ),
      );
    }
    return List.unmodifiable(result);
  }

  WikiTerm? _termFor(_WikiData data, _ParsedTerm raw, String locale) {
    if (!_isDisplayable(raw.reviewState)) return null;
    final label = _resolve(
      key: raw.labelKey.isEmpty ? 'wiki.term.${raw.id}.label' : raw.labelKey,
      labels: raw.label,
      locale: locale,
    );
    if (label == null) return null;
    final summary =
        _resolve(
          key: raw.summaryKey.isEmpty
              ? 'wiki.term.${raw.id}.summary'
              : raw.summaryKey,
          labels: raw.summary,
          locale: locale,
        ) ??
        LocalizedValue(
          key: raw.summaryKey.isEmpty
              ? 'wiki.term.${raw.id}.summary'
              : raw.summaryKey,
          text: '',
          locale: label.locale,
          usedFallback: false,
        );
    return WikiTerm(
      id: raw.id,
      termType: raw.termType,
      label: label,
      summary: summary,
      aliases: _termAliases(data, raw.id, locale),
      lastReviewed: raw.lastReviewed,
      relatedTermIds: raw.relatedTermIds,
      claimIds: raw.claimIds,
      claims: _claimsByIds(data, raw.claimIds, locale),
      equipmentFamilyId: raw.equipmentFamilyId,
      equipmentSubtypeId: raw.equipmentSubtypeId,
      reviewState: raw.reviewState,
    );
  }

  List<WikiTermAlias> _termAliases(
    _WikiData data,
    String termId,
    String locale,
  ) {
    final requested = locale.trim().toLowerCase();
    final language = _languageSubtag(requested);
    var rows = <_ParsedAliasRow>[];
    for (final row in data.aliases) {
      if (!row.targets.any(
        (target) => target.kind == 'wiki_term' && target.id == termId,
      )) {
        continue;
      }
      final rowLocale = row.locale.trim().toLowerCase();
      if (rowLocale == requested || rowLocale == language) rows.add(row);
    }
    if (rows.isEmpty) {
      for (final row in data.aliases) {
        if (!row.targets.any(
          (target) => target.kind == 'wiki_term' && target.id == termId,
        )) {
          continue;
        }
        if (row.locale.trim().toLowerCase() == kDefaultLocale) rows.add(row);
      }
    }
    rows.sort((a, b) {
      final order = a.sortOrder.compareTo(b.sortOrder);
      return order != 0 ? order : a.alias.compareTo(b.alias);
    });
    return List.unmodifiable([
      for (final row in rows)
        WikiTermAlias(
          termId: termId,
          locale: row.locale,
          alias: row.alias,
          normalizedAlias: LocalizedLabels.normalizeSearchPhrase(row.alias),
          hotlinkEnabled: row.hotlinkEnabled && !row.searchOnly,
          sortOrder: row.sortOrder,
        ),
    ]);
  }

  MuscleGroupWikiEntry? _groupFor(
    _WikiData data,
    _ParsedGroup raw,
    String locale,
  ) {
    if (!_isDisplayable(raw.reviewState)) return null;
    final name = _resolve(
      key: 'wiki.muscle_group.${raw.id}.name',
      labels: raw.displayName,
      locale: locale,
    );
    if (name == null) return null;
    final members = <WikiMuscleRegionRef>[];
    for (final regionId in raw.memberRegionIds) {
      final region = data.regionsById[regionId];
      LocalizedValue label;
      var tissue = MuscleTissueType.muscle;
      if (region != null) {
        tissue = region.tissueType;
        label =
            _resolve(
              key: 'wiki.muscle_region.$regionId.short_name',
              labels: region.shortName,
              locale: locale,
            ) ??
            _resolve(
              key: 'wiki.muscle_region.$regionId.canonical_name',
              labels: region.canonicalName,
              locale: locale,
            ) ??
            LocalizedValue(
              key: 'wiki.muscle_region.$regionId.short_name',
              text: regionId,
              locale: locale,
              usedFallback: false,
            );
      } else {
        label = LocalizedValue(
          key: 'wiki.muscle_region.$regionId.short_name',
          text: regionId,
          locale: locale,
          usedFallback: false,
        );
      }
      members.add(
        WikiMuscleRegionRef(id: regionId, name: label, tissueType: tissue),
      );
    }
    return MuscleGroupWikiEntry(
      id: raw.id,
      name: name,
      anatomicalName: _resolveOrNull(
        key: 'wiki.muscle_group.${raw.id}.anatomical_name',
        labels: raw.anatomicalName,
        locale: locale,
      ),
      commonNames: _resolvedStringList(raw.commonNames, locale: locale),
      summary: _resolveOrNull(
        key: 'wiki.muscle_group.${raw.id}.summary',
        labels: raw.summary,
        locale: locale,
      ),
      members: List.unmodifiable(members),
      bodyAreaIds: List.unmodifiable(raw.bodyAreas),
      claims: _claimsFor(data, WikiSubjectKind.muscleGroup, raw.id, locale),
      lastReviewed: raw.lastReviewed,
      reviewState: raw.reviewState,
    );
  }

  MuscleRegionWikiEntry? _regionFor(
    _WikiData data,
    _ParsedRegion raw,
    String locale,
  ) {
    if (!_isDisplayable(raw.reviewState)) return null;
    final canonical =
        _resolve(
          key: 'wiki.muscle_region.${raw.id}.canonical_name',
          labels: raw.canonicalName,
          locale: locale,
        ) ??
        _resolve(
          key: 'wiki.muscle_region.${raw.id}.short_name',
          labels: raw.shortName,
          locale: locale,
        );
    if (canonical == null) return null;
    final short =
        _resolve(
          key: 'wiki.muscle_region.${raw.id}.short_name',
          labels: raw.shortName,
          locale: locale,
        ) ??
        canonical;
    final groups = <WikiMuscleGroupRef>[];
    for (final groupId in raw.groupIds) {
      final group = data.groupsById[groupId];
      final label = group == null
          ? null
          : _resolve(
              key: 'wiki.muscle_group.$groupId.name',
              labels: group.displayName,
              locale: locale,
            );
      groups.add(
        WikiMuscleGroupRef(
          id: groupId,
          name:
              label ??
              LocalizedValue(
                key: 'wiki.muscle_group.$groupId.name',
                text: groupId,
                locale: locale,
                usedFallback: false,
              ),
        ),
      );
    }
    return MuscleRegionWikiEntry(
      id: raw.id,
      tissueType: raw.tissueType,
      canonicalName: canonical,
      shortName: short,
      anatomicalName: _resolveOrNull(
        key: 'wiki.muscle_region.${raw.id}.anatomical_name',
        labels: raw.anatomicalName,
        locale: locale,
      ),
      commonNames: _resolvedStringList(raw.commonNames, locale: locale),
      summary: _resolveOrNull(
        key: 'wiki.muscle_region.${raw.id}.summary',
        labels: raw.summary,
        locale: locale,
      ),
      primaryGroupId: raw.primaryGroupId,
      groups: List.unmodifiable(groups),
      bodyAreaIds: List.unmodifiable(raw.bodyAreas),
      claims: _claimsFor(data, WikiSubjectKind.muscleRegion, raw.id, locale),
      lastReviewed: raw.lastReviewed,
      reviewState: raw.reviewState,
    );
  }

  // ---------------------------------------------------------------------------
  // Search helpers
  // ---------------------------------------------------------------------------

  List<_SearchKey> _groupSearchKeys(_WikiData data, _ParsedGroup group) {
    final keys = <_SearchKey>[];
    void add(Map<String, String> labels, {required bool alias}) {
      for (final entry in labels.entries) {
        final text = entry.value.trim();
        if (text.isEmpty) continue;
        keys.add(
          _SearchKey(
            normalized: LocalizedLabels.normalizeSearchPhrase(text),
            text: text,
            alias: alias,
          ),
        );
      }
    }

    add(group.displayName, alias: false);
    add(group.anatomicalName, alias: true);
    for (final values in group.commonNames.values) {
      for (final value in values) {
        keys.add(
          _SearchKey(
            normalized: LocalizedLabels.normalizeSearchPhrase(value),
            text: value,
            alias: true,
          ),
        );
      }
    }
    for (final values in group.aliases.values) {
      for (final value in values) {
        keys.add(
          _SearchKey(
            normalized: LocalizedLabels.normalizeSearchPhrase(value),
            text: value,
            alias: true,
          ),
        );
      }
    }
    for (final row in data.aliases) {
      if (row.targets.any(
        (target) => target.kind == 'muscle_group' && target.id == group.id,
      )) {
        keys.add(
          _SearchKey(
            normalized: LocalizedLabels.normalizeSearchPhrase(row.alias),
            text: row.alias,
            alias: true,
          ),
        );
      }
    }
    return keys;
  }

  List<_SearchKey> _regionSearchKeys(_WikiData data, _ParsedRegion region) {
    final keys = <_SearchKey>[];
    void add(Map<String, String> labels, {required bool alias}) {
      for (final entry in labels.entries) {
        final text = entry.value.trim();
        if (text.isEmpty) continue;
        keys.add(
          _SearchKey(
            normalized: LocalizedLabels.normalizeSearchPhrase(text),
            text: text,
            alias: alias,
          ),
        );
      }
    }

    add(region.canonicalName, alias: false);
    add(region.shortName, alias: false);
    add(region.anatomicalName, alias: true);
    for (final values in region.commonNames.values) {
      for (final value in values) {
        keys.add(
          _SearchKey(
            normalized: LocalizedLabels.normalizeSearchPhrase(value),
            text: value,
            alias: true,
          ),
        );
      }
    }
    for (final values in region.aliases.values) {
      for (final value in values) {
        keys.add(
          _SearchKey(
            normalized: LocalizedLabels.normalizeSearchPhrase(value),
            text: value,
            alias: true,
          ),
        );
      }
    }
    for (final row in data.aliases) {
      if (row.targets.any(
        (target) => target.kind == 'muscle_region' && target.id == region.id,
      )) {
        keys.add(
          _SearchKey(
            normalized: LocalizedLabels.normalizeSearchPhrase(row.alias),
            text: row.alias,
            alias: true,
          ),
        );
      }
    }
    return keys;
  }

  List<_SearchKey> _termSearchKeys(_WikiData data, _ParsedTerm term) {
    final keys = <_SearchKey>[];
    for (final entry in term.label.entries) {
      final text = entry.value.trim();
      if (text.isEmpty) continue;
      keys.add(
        _SearchKey(
          normalized: LocalizedLabels.normalizeSearchPhrase(text),
          text: text,
          alias: false,
        ),
      );
    }
    for (final row in data.aliases) {
      if (row.targets.any(
        (target) => target.kind == 'wiki_term' && target.id == term.id,
      )) {
        keys.add(
          _SearchKey(
            normalized: LocalizedLabels.normalizeSearchPhrase(row.alias),
            text: row.alias,
            alias: true,
          ),
        );
      }
    }
    return keys;
  }

  _KeyMatch? _matchKeys(
    List<_SearchKey> keys,
    String searchText,
    List<String> queryTokens,
  ) {
    if (searchText.isEmpty) {
      return const _KeyMatch(score: 3, matched: null);
    }
    _KeyMatch? best;
    for (final key in keys) {
      if (key.normalized.isEmpty) continue;
      if (queryTokens.any((token) => !key.normalized.contains(token))) {
        continue;
      }
      final score = _scoreKey(key.normalized, searchText, queryTokens);
      final candidate = _KeyMatch(
        score: score,
        matched: key.text,
        alias: key.alias,
      );
      final candidateLength = candidate.matched?.length ?? 0;
      final bestLength = best?.matched?.length ?? 0;
      if (best == null ||
          candidate.score < best.score ||
          (candidate.score == best.score &&
              (candidateLength < bestLength ||
                  (candidateLength == bestLength &&
                      candidate.alias &&
                      !best.alias)))) {
        best = candidate;
      }
    }
    return best;
  }

  int _scoreKey(String normalizedKey, String searchText, List<String> tokens) {
    if (searchText.isEmpty) return 3;
    final normalizedQuery = LocalizedLabels.normalizeSearchPhrase(searchText);
    if (normalizedKey == normalizedQuery) return 0;
    if (normalizedKey.startsWith(normalizedQuery)) return 1;
    if (tokens.every(normalizedKey.contains)) return 2;
    return 99;
  }

  List<String> _searchTokens(String searchText) {
    final normalized = LocalizedLabels.normalizeSearchPhrase(searchText);
    if (normalized.isEmpty) return const [];
    return normalized.split(' ');
  }

  String? _matchedExerciseKey(
    ExerciseSummary summary,
    String searchText,
    List<String> queryTokens,
  ) {
    if (searchText.isEmpty) return null;
    final keys = <_SearchKey>[
      _SearchKey(
        normalized: LocalizedLabels.normalizeSearchPhrase(summary.name.text),
        text: summary.name.text,
        alias: false,
      ),
      _SearchKey(
        normalized: LocalizedLabels.normalizeSearchPhrase(summary.id),
        text: summary.id,
        alias: true,
      ),
    ];
    return _matchKeys(keys, searchText, queryTokens)?.matched;
  }

  static int _typeRank(WikiSearchResultType type) {
    return switch (type) {
      WikiSearchResultType.exercise => 0,
      WikiSearchResultType.muscleGroup => 1,
      WikiSearchResultType.muscleRegion => 2,
      WikiSearchResultType.equipmentFamily => 3,
      WikiSearchResultType.equipmentSubtype => 4,
      WikiSearchResultType.term => 5,
    };
  }

  static WikiSearchResultType _termSearchType(String termType) {
    return switch (termType) {
      'equipment_family' => WikiSearchResultType.equipmentFamily,
      'equipment_subtype' => WikiSearchResultType.equipmentSubtype,
      _ => WikiSearchResultType.term,
    };
  }

  // ---------------------------------------------------------------------------
  // Parsing helpers
  // ---------------------------------------------------------------------------

  _ParsedGroup? _parseGroup(Map<String, dynamic> map) {
    final id = map['id'];
    if (id is! String || id.isEmpty) return null;
    return _ParsedGroup(
      id: id,
      sortOrder: _intOr(map['sort_order'], 0),
      displayName: _localizedMap(map['display_name']),
      anatomicalName: _localizedMap(map['anatomical_name']),
      commonNames: _localizedStringListMap(map['common_names']),
      aliases: _localizedStringListMap(map['aliases']),
      summary: _localizedMap(map['summary']),
      memberRegionIds: _stringList(map['member_region_ids']),
      bodyAreas: _stringList(map['body_areas']),
      reviewState: _stringOr(map['review_state']),
      lastReviewed: LocalDate.tryParse(_stringOr(map['last_reviewed'])),
    );
  }

  _ParsedRegion? _parseRegion(Map<String, dynamic> map) {
    final id = map['id'];
    if (id is! String || id.isEmpty) return null;
    return _ParsedRegion(
      id: id,
      sortOrder: _intOr(map['sort_order'], 0),
      tissueType: _stringOr(map['tissue_type']) == 'tendon'
          ? MuscleTissueType.tendon
          : MuscleTissueType.muscle,
      canonicalName: _localizedMap(map['canonical_name']),
      shortName: _localizedMap(map['short_name']),
      anatomicalName: _localizedMap(map['anatomical_name']),
      commonNames: _localizedStringListMap(map['common_names']),
      aliases: _localizedStringListMap(map['aliases']),
      summary: _localizedMap(map['summary']),
      primaryGroupId: _stringOr(map['primary_group_id']),
      groupIds: _stringList(map['group_ids']),
      bodyAreas: _stringList(map['body_areas']),
      reviewState: _stringOr(map['review_state']),
      lastReviewed: LocalDate.tryParse(_stringOr(map['last_reviewed'])),
    );
  }

  _ParsedTerm? _parseTerm(Map<String, dynamic> map) {
    final id = map['term_id'];
    if (id is! String || id.isEmpty) return null;
    return _ParsedTerm(
      id: id,
      termType: _stringOr(map['term_type']),
      labelKey: _stringOr(map['label_key']),
      summaryKey: _stringOr(map['summary_key']),
      label: _localizedMap(map['label']),
      summary: _localizedMap(map['summary']),
      relatedTermIds: _stringList(map['related_term_ids']),
      claimIds: _stringList(map['claim_ids']),
      reviewState: _stringOr(map['review_state']),
      lastReviewed: LocalDate.tryParse(_stringOr(map['last_reviewed'])),
      sortOrder: _intOr(map['sort_order'], 0),
      equipmentFamilyId: _optionalString(map['equipment_family_id']),
      equipmentSubtypeId: _optionalString(map['equipment_subtype_id']),
    );
  }

  _ParsedAliasRow? _parseAliasRow(Map<String, dynamic> map) {
    final alias = map['alias'];
    final locale = map['locale'];
    if (alias is! String || alias.trim().isEmpty || locale is! String) {
      return null;
    }
    final targets = <_AliasTarget>[];
    for (final raw in _list(map['targets'])) {
      final target = _asMap(raw);
      if (target == null) continue;
      final kind = target['target_kind'];
      final id = target['target_id'];
      if (kind is String && id is String && kind.isNotEmpty && id.isNotEmpty) {
        targets.add(_AliasTarget(kind: kind, id: id));
      }
    }
    if (targets.isEmpty) return null;
    return _ParsedAliasRow(
      alias: alias.trim(),
      normalizedAlias: LocalizedLabels.normalizeSearchPhrase(alias),
      locale: locale,
      hotlinkEnabled: map['hotlink_enabled'] == true,
      searchOnly: map['search_only'] == true,
      targets: List.unmodifiable(targets),
      sortOrder: _intOr(map['sort_order'], 0),
    );
  }

  LocalizedValue? _resolve({
    required String key,
    required Map<String, String> labels,
    required String locale,
  }) {
    return LocalizedLabels.resolve(key: key, labels: labels, locale: locale);
  }

  LocalizedValue? _resolveOrNull({
    required String key,
    required Map<String, String> labels,
    required String locale,
  }) {
    if (labels.isEmpty) return null;
    return LocalizedLabels.resolve(key: key, labels: labels, locale: locale);
  }

  List<String> _resolvedStringList(
    Map<String, List<String>> values, {
    required String locale,
  }) {
    if (values.isEmpty) return const [];
    final requested = locale.trim().toLowerCase();
    final language = _languageSubtag(requested);
    final selected =
        values[requested] ?? values[language] ?? values[kDefaultLocale];
    if (selected == null) return const [];
    return List.unmodifiable(
      selected.where((value) => value.trim().isNotEmpty),
    );
  }

  static EvidenceGrade? _grade(String value) {
    return switch (value) {
      'E1' => EvidenceGrade.e1,
      'E2' => EvidenceGrade.e2,
      'E3' => EvidenceGrade.e3,
      'E4' => EvidenceGrade.e4,
      _ => null,
    };
  }

  static WikiSubjectKind? _subjectKind(String value) {
    return switch (value) {
      'exercise' => WikiSubjectKind.exercise,
      'muscle_region' => WikiSubjectKind.muscleRegion,
      'muscle_group' => WikiSubjectKind.muscleGroup,
      'equipment_family' => WikiSubjectKind.equipmentFamily,
      'equipment_subtype' => WikiSubjectKind.equipmentSubtype,
      'glossary_term' => WikiSubjectKind.glossaryTerm,
      'workout_structure' => WikiSubjectKind.workoutStructure,
      _ => null,
    };
  }

  static WikiClaimType? _claimType(String value) {
    return switch (value) {
      'definition' => WikiClaimType.definition,
      'anatomy_function' => WikiClaimType.anatomyFunction,
      'classification' => WikiClaimType.classification,
      'muscle_target' => WikiClaimType.muscleTarget,
      'technique' => WikiClaimType.technique,
      'equipment' => WikiClaimType.equipment,
      'training_effect' => WikiClaimType.trainingEffect,
      'safety_consideration' => WikiClaimType.safetyConsideration,
      _ => null,
    };
  }

  static CitationSourceKind? _sourceKind(String value) {
    return switch (value) {
      'journal' => CitationSourceKind.journal,
      'institutional_education' => CitationSourceKind.institutionalEducation,
      'reference_work' => CitationSourceKind.referenceWork,
      _ => null,
    };
  }

  static bool _isDisplayable(Object? state) =>
      state == 'reviewed' || state == 'approved';

  static String _languageSubtag(String locale) {
    final separator = locale.indexOf(RegExp(r'[-_]'));
    return separator < 0 ? locale : locale.substring(0, separator);
  }

  static Map<String, dynamic> _decodeMap(String name, String text) {
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('$name is not a JSON object.');
    }
    return decoded;
  }

  static Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    return null;
  }

  static List<dynamic> _list(Object? value) {
    if (value is List) return value;
    return const [];
  }

  static String _stringOr(Object? value) {
    if (value is String) return value;
    if (value is num) return value.toString();
    return '';
  }

  static String? _optionalString(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value;
    return null;
  }

  static int _intOr(Object? value, int fallback) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static List<String> _stringList(Object? value) {
    if (value is! List) return const [];
    return [
      for (final entry in value)
        if (entry is String && entry.trim().isNotEmpty) entry,
    ];
  }

  static Map<String, String> _localizedMap(Object? value) {
    if (value is! Map) return const {};
    final result = <String, String>{};
    for (final entry in value.entries) {
      if (entry.key is String && entry.value is String) {
        final text = (entry.value as String).trim();
        if (text.isNotEmpty) result[entry.key as String] = text;
      }
    }
    return result;
  }

  static Map<String, List<String>> _localizedStringListMap(Object? value) {
    if (value is! Map) return const {};
    final result = <String, List<String>>{};
    for (final entry in value.entries) {
      if (entry.key is String && entry.value is List) {
        result[entry.key as String] = [
          for (final item in entry.value as List)
            if (item is String && item.trim().isNotEmpty) item,
        ];
      }
    }
    return result;
  }
}

// -----------------------------------------------------------------------------
// Internal data
// -----------------------------------------------------------------------------

final class _WikiData {
  _WikiData({
    required this.exerciseWikiRows,
    required this.claimsById,
    required this.claimsBySubject,
    required this.citationsById,
    required this.terms,
    required this.termsById,
    required this.aliases,
    required this.groups,
    required this.groupsById,
    required this.regions,
    required this.regionsById,
  });

  final Map<String, _ParsedExerciseWikiRow> exerciseWikiRows;
  final Map<String, _ParsedClaim> claimsById;
  final Map<String, List<_ParsedClaim>> claimsBySubject;
  final Map<String, _ParsedCitation> citationsById;
  final List<_ParsedTerm> terms;
  final Map<String, _ParsedTerm> termsById;
  final List<_ParsedAliasRow> aliases;
  final List<_ParsedGroup> groups;
  final Map<String, _ParsedGroup> groupsById;
  final List<_ParsedRegion> regions;
  final Map<String, _ParsedRegion> regionsById;
}

final class _ParsedExerciseWikiRow {
  const _ParsedExerciseWikiRow({
    required this.sourceName,
    required this.sourceRef,
    required this.reviewState,
  });

  final String? sourceName;
  final String? sourceRef;
  final String reviewState;
}

final class _ParsedClaim {
  const _ParsedClaim({
    required this.id,
    required this.order,
    required this.subjectKind,
    required this.subjectId,
    required this.claimType,
    required this.text,
    required this.textKey,
    required this.grade,
    required this.caveat,
    required this.caveatKey,
    required this.reviewState,
    required this.lastReviewed,
    required this.citationIds,
    required this.indirectCitationIds,
    required this.indirectNote,
  });

  final String id;
  final int order;
  final WikiSubjectKind subjectKind;
  final String subjectId;
  final WikiClaimType claimType;
  final Map<String, String> text;
  final String? textKey;
  final EvidenceGrade grade;
  final Map<String, String> caveat;
  final String? caveatKey;
  final String reviewState;
  final LocalDate? lastReviewed;
  final List<String> citationIds;
  final List<String> indirectCitationIds;
  final Map<String, String> indirectNote;
}

final class _ParsedCitation {
  const _ParsedCitation({
    required this.id,
    required this.order,
    required this.title,
    required this.authorsOrOrg,
    required this.year,
    required this.venue,
    required this.doiOrPmid,
    required this.url,
    required this.sourceKind,
    required this.language,
    required this.takeaway,
    required this.lastVerified,
  });

  final String id;
  final int order;
  final String title;
  final String authorsOrOrg;
  final int year;
  final String venue;
  final String? doiOrPmid;
  final String? url;
  final CitationSourceKind sourceKind;
  final String language;
  final Map<String, String> takeaway;
  final LocalDate lastVerified;
}

final class _ParsedTerm {
  const _ParsedTerm({
    required this.id,
    required this.termType,
    required this.labelKey,
    required this.summaryKey,
    required this.label,
    required this.summary,
    required this.relatedTermIds,
    required this.claimIds,
    required this.reviewState,
    required this.lastReviewed,
    required this.sortOrder,
    required this.equipmentFamilyId,
    required this.equipmentSubtypeId,
  });

  final String id;
  final String termType;
  final String labelKey;
  final String summaryKey;
  final Map<String, String> label;
  final Map<String, String> summary;
  final List<String> relatedTermIds;
  final List<String> claimIds;
  final String reviewState;
  final LocalDate? lastReviewed;
  final int sortOrder;
  final String? equipmentFamilyId;
  final String? equipmentSubtypeId;
}

final class _ParsedAliasRow {
  const _ParsedAliasRow({
    required this.alias,
    required this.normalizedAlias,
    required this.locale,
    required this.hotlinkEnabled,
    required this.searchOnly,
    required this.targets,
    required this.sortOrder,
  });

  final String alias;
  final String normalizedAlias;
  final String locale;
  final bool hotlinkEnabled;
  final bool searchOnly;
  final List<_AliasTarget> targets;
  final int sortOrder;
}

final class _AliasTarget {
  const _AliasTarget({required this.kind, required this.id});

  final String kind;
  final String id;
}

final class _ParsedGroup {
  const _ParsedGroup({
    required this.id,
    required this.sortOrder,
    required this.displayName,
    required this.anatomicalName,
    required this.commonNames,
    required this.aliases,
    required this.summary,
    required this.memberRegionIds,
    required this.bodyAreas,
    required this.reviewState,
    required this.lastReviewed,
  });

  final String id;
  final int sortOrder;
  final Map<String, String> displayName;
  final Map<String, String> anatomicalName;
  final Map<String, List<String>> commonNames;
  final Map<String, List<String>> aliases;
  final Map<String, String> summary;
  final List<String> memberRegionIds;
  final List<String> bodyAreas;
  final String reviewState;
  final LocalDate? lastReviewed;
}

final class _ParsedRegion {
  const _ParsedRegion({
    required this.id,
    required this.sortOrder,
    required this.tissueType,
    required this.canonicalName,
    required this.shortName,
    required this.anatomicalName,
    required this.commonNames,
    required this.aliases,
    required this.summary,
    required this.primaryGroupId,
    required this.groupIds,
    required this.bodyAreas,
    required this.reviewState,
    required this.lastReviewed,
  });

  final String id;
  final int sortOrder;
  final MuscleTissueType tissueType;
  final Map<String, String> canonicalName;
  final Map<String, String> shortName;
  final Map<String, String> anatomicalName;
  final Map<String, List<String>> commonNames;
  final Map<String, List<String>> aliases;
  final Map<String, String> summary;
  final String primaryGroupId;
  final List<String> groupIds;
  final List<String> bodyAreas;
  final String reviewState;
  final LocalDate? lastReviewed;
}

final class _SearchKey {
  const _SearchKey({
    required this.normalized,
    required this.text,
    required this.alias,
  });

  final String normalized;
  final String text;
  final bool alias;
}

final class _KeyMatch {
  const _KeyMatch({
    required this.score,
    required this.matched,
    this.alias = false,
  });

  final int score;
  final String? matched;
  final bool alias;
}

final class _SearchCandidate {
  const _SearchCandidate({
    required this.type,
    required this.id,
    required this.label,
    required this.shortDescription,
    required this.matchedAlias,
    required this.score,
    required this.sortOrder,
  });

  final WikiSearchResultType type;
  final String id;
  final LocalizedValue label;
  final LocalizedValue? shortDescription;
  final String? matchedAlias;
  final int score;
  final int sortOrder;
}
