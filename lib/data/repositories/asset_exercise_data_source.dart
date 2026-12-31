/// Asset-backed approved exercise library and taxonomy read adapters.
///
/// Only accepted local P1.12 assets are read. No network, database seeding of
/// wiki claims, or fabricated content is involved. Entries whose review state
/// is not `reviewed`/`approved` are withheld, and prose whose wiki row is not
/// displayable is omitted rather than substituted.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import 'enum_tokens.dart';
import 'exercise_library_repository.dart';
import 'exercise_reference_catalog.dart';
import 'exercise_taxonomy_repository.dart';
import 'exercise_types.dart';
import 'local_day.dart';
import 'localization_repository.dart';
import 'localized_labels.dart';

/// Design-owned body-area labels from DESIGN.md §5.3.
///
/// These are display labels for canonical IDs supplied by the P1.12 taxonomy;
/// they are not new taxonomy IDs or evidence content.
const _bodyAreaLabels = <String, Map<String, String>>{
  'upper_body': {'en': 'Upper body', 'es': 'Tren superior'},
  'lower_body': {'en': 'Lower body', 'es': 'Tren inferior'},
  'core': {'en': 'Core', 'es': 'Core'},
  'full_body': {'en': 'Full body', 'es': 'Cuerpo completo'},
};

const _bodyAreaOrder = ['upper_body', 'lower_body', 'core', 'full_body'];

/// Implements the exercise library, taxonomy, and reference-catalog contracts
/// over the approved P1.12 JSON assets.
final class AssetExerciseDataSource
    implements
        ExerciseLibraryRepository,
        ExerciseTaxonomyRepository,
        ExerciseReferenceCatalog {
  /// Creates the adapter with an optional [bundle] or preloaded data for tests.
  AssetExerciseDataSource({
    AssetBundle? bundle,
    ApprovedExerciseCatalogData? preloadedData,
  }) : _bundle = bundle ?? rootBundle,
       _preloadedData = preloadedData;

  final AssetBundle _bundle;
  final ApprovedExerciseCatalogData? _preloadedData;
  Future<ApprovedExerciseCatalogData>? _loadFuture;

  @override
  Future<ApprovedExerciseCatalogData> load() {
    return _loadFuture ??= _preloadedData != null
        ? Future.value(_preloadedData)
        : _load();
  }

  Future<ApprovedExerciseCatalogData> _load() async {
    final raw = await Future.wait([
      _bundle.loadString('assets/data/exercise_catalog.json'),
      _bundle.loadString('assets/data/exercise_wiki.json'),
      _bundle.loadString('assets/data/muscle_wiki.json'),
      _bundle.loadString('assets/data/wiki_terms.json'),
    ]);
    final catalogJson = _decodeMap('exercise_catalog.json', raw[0]);
    final wikiJson = _decodeMap('exercise_wiki.json', raw[1]);
    final muscleJson = _decodeMap('muscle_wiki.json', raw[2]);
    final termsJson = _decodeMap('wiki_terms.json', raw[3]);

    final terms = _parseTerms(termsJson);
    final termsById = {for (final term in terms) term.id: term};
    final catalogAllowed = _isDisplayable(catalogJson['review_state']);
    final muscleAllowed = _isDisplayable(muscleJson['review_state']);
    final wikiAllowed = _isDisplayable(wikiJson['review_state']);

    final taxonomy = catalogAllowed
        ? _parseTaxonomy(
            catalogJson,
            muscleAllowed ? muscleJson : null,
            termsById,
          )
        : const ApprovedExerciseTaxonomy(
            groups: [],
            regions: [],
            bodyAreas: [],
            equipmentFamilies: [],
            equipmentSubtypes: [],
          );
    final exercises = catalogAllowed
        ? _parseExercises(catalogJson)
        : const <ApprovedExerciseRecord>[];
    final exerciseIds = {for (final exercise in exercises) exercise.id};
    final prose = wikiAllowed
        ? _parseProse(wikiJson, exerciseIds)
        : const <String, ApprovedExerciseProse>{};

    return ApprovedExerciseCatalogData(
      exercises: exercises,
      proseByExerciseId: prose,
      taxonomy: taxonomy,
      terms: terms,
    );
  }

  // ---------------------------------------------------------------------------
  // ExerciseLibraryRepository
  // ---------------------------------------------------------------------------

  @override
  Stream<List<ExerciseSummary>> watchExercises(ExerciseLibraryQuery query) {
    return Stream.fromFuture(_queryExercises(query));
  }

  Future<List<ExerciseSummary>> _queryExercises(
    ExerciseLibraryQuery query,
  ) async {
    final limit = query.limit;
    if (limit != null && limit <= 0) return const [];
    final data = await load();
    final tokens = _searchTokens(query.searchText);
    final results = <ExerciseSummary>[];
    for (final record in data.exercises) {
      if (!_matchesFilters(data, record, query)) continue;
      if (!_matchesSearch(record, tokens)) continue;
      final summary = _summaryFor(data, record, query.locale);
      if (summary == null) continue;
      results.add(summary);
      if (limit != null && results.length >= limit) break;
    }
    return results;
  }

  bool _matchesFilters(
    ApprovedExerciseCatalogData data,
    ApprovedExerciseRecord record,
    ExerciseLibraryQuery query,
  ) {
    if (query.classes.isNotEmpty) {
      final exerciseClass = _exerciseClass(record);
      if (!query.classes.contains(exerciseClass)) return false;
    }
    if (query.trainingCategories.isNotEmpty) {
      final category = _trainingCategory(record);
      if (!query.trainingCategories.contains(category)) return false;
    }
    if (query.bodyAreaIds.isNotEmpty) {
      final bodyAreas = record.bodyAreaIds.toSet();
      if (bodyAreas.intersection(query.bodyAreaIds).isEmpty) return false;
    }
    if (query.equipmentFamilyIds.isNotEmpty) {
      final families = {
        for (final variant in record.equipmentVariants) variant.familyId,
      };
      if (families.intersection(query.equipmentFamilyIds).isEmpty) return false;
    }
    if (query.equipmentSubtypeIds.isNotEmpty) {
      final subtypes = record.equipmentVariantSubtypeIds;
      if (subtypes.intersection(query.equipmentSubtypeIds).isEmpty) {
        return false;
      }
    }
    if (query.muscleGroupIds.isNotEmpty) {
      final targets = data.targetGroupIdsFor(record);
      final matches = switch (query.muscleGroupMatch) {
        MuscleGroupMatch.targetsOnly =>
          targets.intersection(query.muscleGroupIds).isNotEmpty,
        MuscleGroupMatch.targetsAndSupporting =>
          targets
              .union(data.supportingGroupIdsFor(record))
              .intersection(query.muscleGroupIds)
              .isNotEmpty,
      };
      if (!matches) return false;
    }
    return true;
  }

  List<String> _searchTokens(String? searchText) {
    if (searchText == null) return const [];
    final normalized = LocalizedLabels.normalizeSearch(searchText);
    if (normalized.isEmpty) return const [];
    return normalized.split(' ');
  }

  bool _matchesSearch(ApprovedExerciseRecord record, List<String> tokens) {
    if (tokens.isEmpty) return true;
    final haystack = LocalizedLabels.normalizeSearch(
      [
        ...record.localizedNames.values,
        record.sourceName,
        record.sourceId,
      ].join(' '),
    );
    return tokens.every(haystack.contains);
  }

  ExerciseSummary? _summaryFor(
    ApprovedExerciseCatalogData data,
    ApprovedExerciseRecord record,
    String locale,
  ) {
    final name = LocalizedLabels.resolve(
      key: _exerciseNameKey(record.id),
      labels: record.localizedNames,
      locale: locale,
    );
    if (name == null) return null;
    final prose = data.proseByExerciseId[record.id];
    LocalizedValue? summary;
    if (prose != null) {
      summary = LocalizedLabels.resolve(
        key: record.summaryKey,
        labels: prose.summaryLabels,
        locale: locale,
      );
    }
    return ExerciseSummary(
      id: record.id,
      name: name,
      summary: summary,
      exerciseClass: _exerciseClass(record),
      trainingCategory: _trainingCategory(record),
      movementPattern: _movementPattern(record),
      jointAction: _jointAction(record),
      primaryEquipmentSubtypeId: record.primaryEquipmentSubtypeId,
      primaryEquipmentFamilyId: record.primaryEquipmentFamilyId,
      equipmentSubtypeIds: List.unmodifiable(
        record.equipmentVariants.map((variant) => variant.subtypeId),
      ),
      bodyAreaIds: List.unmodifiable(record.bodyAreaIds),
      targetMuscleGroupIds: Set.unmodifiable(data.targetGroupIdsFor(record)),
      supportingMuscleGroupIds: Set.unmodifiable(
        data.supportingGroupIdsFor(record),
      ),
      lastReviewed: LocalDate.tryParse(record.lastReviewed ?? ''),
    );
  }

  @override
  Future<ExerciseDetail?> readExercise(
    String exerciseId, {
    required String locale,
  }) async {
    final data = await load();
    final record = data.exercisesById[exerciseId];
    if (record == null) return null;
    final summary = _summaryFor(data, record, locale);
    if (summary == null) return null;
    final prose = data.proseByExerciseId[exerciseId];
    LocalizedValue? technique;
    if (prose != null) {
      technique = LocalizedLabels.resolve(
        key: record.techniqueSummaryKey,
        labels: prose.techniqueLabels,
        locale: locale,
      );
    }
    final techniqueSummary =
        technique ??
        LocalizedValue(
          key: record.techniqueSummaryKey,
          text: '',
          locale: summary.name.locale,
          usedFallback: false,
        );
    return ExerciseDetail(
      summary: summary,
      techniqueSummary: techniqueSummary,
      muscleContributions: List.unmodifiable([
        for (final contribution in record.muscleContributions)
          ExerciseMuscleContribution(
            regionId: contribution.regionId,
            contribution: contribution.contribution,
          ),
      ]),
      equipmentVariants: List.unmodifiable([
        for (final variant in record.equipmentVariants)
          ExerciseEquipmentVariant(
            equipmentSubtypeId: variant.subtypeId,
            isPrimary: variant.isPrimary,
            sourceLabel: variant.sourceLabel,
          ),
      ]),
      sourceTokens: List.unmodifiable([
        for (final token in record.sourceTokens)
          ExerciseSourceToken(
            sourceToken: token.token,
            sourceTokenWeight: token.weight,
            ordinal: token.ordinal,
          ),
      ]),
    );
  }

  // ---------------------------------------------------------------------------
  // ExerciseTaxonomyRepository
  // ---------------------------------------------------------------------------

  @override
  Future<TaxonomyCatalog> readCatalog({required String locale}) async {
    final data = await load();
    final taxonomy = data.taxonomy;
    final groups = [...taxonomy.groups]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final regions = [...taxonomy.regions]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final bodyAreas = [...taxonomy.bodyAreas]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final families = [...taxonomy.equipmentFamilies]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final subtypes = [...taxonomy.equipmentSubtypes]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

    return TaxonomyCatalog(
      muscleGroups: [
        for (final group in groups)
          MuscleGroup(
            id: group.id,
            displayName: _requiredLabel(
              key: 'taxonomy.group.${group.id}.display_name',
              labels: group.labels,
              fallbackText: group.id,
              locale: locale,
            ),
            sortOrder: group.sortOrder,
          ),
      ],
      muscleRegions: [
        for (final region in regions)
          MuscleRegion(
            id: region.id,
            tissueType: region.tissueType == 'tendon'
                ? MuscleTissueType.tendon
                : MuscleTissueType.muscle,
            canonicalName: _requiredLabel(
              key: 'taxonomy.region.${region.id}.canonical_name',
              labels: region.canonicalLabels,
              fallbackText: region.id,
              locale: locale,
            ),
            shortName: _requiredLabel(
              key: 'taxonomy.region.${region.id}.short_name',
              labels: region.shortLabels,
              fallbackText: region.id,
              locale: locale,
            ),
            primaryGroupId: region.primaryGroupId,
            sortOrder: region.sortOrder,
          ),
      ],
      regionIdsByGroupId: {
        for (final group in groups)
          group.id: List.unmodifiable(group.memberRegionIds),
      },
      bodyAreas: [
        for (final area in bodyAreas)
          BodyArea(
            id: area.id,
            displayName: _requiredLabel(
              key: 'taxonomy.body_area.${area.id}.display_name',
              labels: area.labels,
              fallbackText: area.id,
              locale: locale,
            ),
            sortOrder: area.sortOrder,
          ),
      ],
      bodyAreaIdsByGroupId: {
        for (final group in groups)
          group.id: Set.unmodifiable(group.bodyAreaIds),
      },
      equipmentFamilies: [
        for (final family in families)
          EquipmentFamily(
            id: family.id,
            displayName: _requiredLabel(
              key: 'taxonomy.equipment.family.${family.id}.display_name',
              labels: family.labels,
              fallbackText: family.id,
              locale: locale,
            ),
            sortOrder: family.sortOrder,
          ),
      ],
      equipmentSubtypes: [
        for (final subtype in subtypes)
          EquipmentSubtype(
            id: subtype.id,
            familyId: subtype.familyId,
            displayName: _requiredLabel(
              key: 'taxonomy.equipment.subtype.${subtype.id}.display_name',
              labels: subtype.labels,
              fallbackText: subtype.id,
              locale: locale,
            ),
            iconKey: null,
            sortOrder: subtype.sortOrder,
          ),
      ],
    );
  }

  @override
  Future<ExerciseTaxonomyMapping?> readExerciseMapping(
    String exerciseId,
  ) async {
    final data = await load();
    final record = data.exercisesById[exerciseId];
    if (record == null) return null;
    return ExerciseTaxonomyMapping(
      exerciseId: exerciseId,
      regionContributions: List.unmodifiable([
        for (final contribution in record.muscleContributions)
          ExerciseMuscleContribution(
            regionId: contribution.regionId,
            contribution: contribution.contribution,
          ),
      ]),
      targetGroupIds: Set.unmodifiable(data.targetGroupIdsFor(record)),
      supportingGroupIds: Set.unmodifiable(data.supportingGroupIdsFor(record)),
      bodyAreaIds: Set.unmodifiable(record.bodyAreaIds),
    );
  }

  // ---------------------------------------------------------------------------
  // Parsing
  // ---------------------------------------------------------------------------

  List<ApprovedTerm> _parseTerms(Map<String, dynamic> json) {
    if (!_isDisplayable(json['review_state'])) return const [];
    final rawTerms = json['terms'];
    if (rawTerms is! List) return const [];
    final terms = <ApprovedTerm>[];
    for (final raw in rawTerms) {
      final map = _map(raw, 'wiki_terms.json term');
      if (!_isDisplayable(map['review_state'])) continue;
      terms.add(
        ApprovedTerm(
          id: _string(map['term_id'], 'term_id'),
          termType: _string(map['term_type'], 'term_type'),
          labelKey: _string(map['label_key'], 'label_key'),
          summaryKey: _string(map['summary_key'], 'summary_key'),
          labels: _localizedMap(map['label'], 'term label'),
          summaryLabels: _localizedMap(map['summary'], 'term summary'),
          reviewState: map['review_state'] as String,
        ),
      );
    }
    return terms;
  }

  ApprovedExerciseTaxonomy _parseTaxonomy(
    Map<String, dynamic> catalogJson,
    Map<String, dynamic>? muscleJson,
    Map<String, ApprovedTerm> termsById,
  ) {
    final taxonomy = _map(catalogJson['taxonomy'], 'catalog taxonomy');
    final groupRows = _list(taxonomy['groups'], 'catalog taxonomy groups');
    final regionRows = _list(taxonomy['regions'], 'catalog taxonomy regions');
    final equipment = _map(catalogJson['equipment'], 'catalog equipment');
    final familyRows = _list(equipment['families'], 'equipment families');
    final subtypeRows = _list(equipment['subtypes'], 'equipment subtypes');
    final bodyAreaGroups =
        _optionalMap(taxonomy['body_area_groups']) ?? const <String, dynamic>{};

    final muscleGroupsById = <String, Map<String, dynamic>>{};
    final muscleRegionsById = <String, Map<String, dynamic>>{};
    if (muscleJson != null) {
      for (final raw in _list(muscleJson['groups'], 'muscle groups')) {
        final map = _map(raw, 'muscle group');
        final id = map['id'];
        if (id is String) muscleGroupsById[id] = map;
      }
      for (final raw in _list(muscleJson['regions'], 'muscle regions')) {
        final map = _map(raw, 'muscle region');
        final id = map['id'];
        if (id is String) muscleRegionsById[id] = map;
      }
    }

    final groups = <ApprovedTaxonomyGroup>[];
    for (var index = 0; index < groupRows.length; index++) {
      final map = _map(groupRows[index], 'taxonomy group');
      final id = _string(map['group_id'], 'group_id');
      final muscleGroup = muscleGroupsById[id];
      final labels = <String, String>{
        ..._localizedMap(muscleGroup?['display_name'], 'muscle group name'),
        if (map['display_name_en'] is String)
          'en': (map['display_name_en'] as String),
        if (map['display_name_es'] is String)
          'es': (map['display_name_es'] as String),
      };
      final sortRaw = muscleGroup?['sort_order'];
      groups.add(
        ApprovedTaxonomyGroup(
          id: id,
          labels: labels,
          sortOrder: sortRaw is num ? sortRaw.toInt() : index + 1,
          memberRegionIds: _stringList(
            map['member_region_ids'],
            'member_region_ids',
          ),
          bodyAreaIds: _stringList(map['body_areas'], 'group body_areas'),
        ),
      );
    }

    final regions = <ApprovedTaxonomyRegion>[];
    for (var index = 0; index < regionRows.length; index++) {
      final map = _map(regionRows[index], 'taxonomy region');
      final id = _string(map['region_id'], 'region_id');
      final muscleRegion = muscleRegionsById[id];
      final canonicalLabels = <String, String>{
        ..._localizedMap(muscleRegion?['canonical_name'], 'region name'),
        if (map['canonical_name_en'] is String)
          'en': (map['canonical_name_en'] as String),
      };
      final shortLabels = <String, String>{
        ..._localizedMap(muscleRegion?['short_name'], 'region short name'),
        if (map['short_name_en'] is String)
          'en': (map['short_name_en'] as String),
      };
      final sortRaw = muscleRegion?['sort_order'];
      regions.add(
        ApprovedTaxonomyRegion(
          id: id,
          tissueType: _string(map['tissue_type'], 'tissue_type'),
          canonicalLabels: canonicalLabels,
          shortLabels: shortLabels,
          primaryGroupId: _string(map['primary_group_id'], 'primary_group_id'),
          groupIds: _stringList(map['group_ids'], 'region group_ids'),
          bodyAreaIds: _stringList(map['body_areas'], 'region body_areas'),
          sortOrder: sortRaw is num ? sortRaw.toInt() : index + 1,
        ),
      );
    }

    final bodyAreaIds = <String>[..._bodyAreaOrder];
    for (final id in bodyAreaGroups.keys) {
      if (!bodyAreaIds.contains(id)) bodyAreaIds.add(id);
    }
    final bodyAreas = <ApprovedBodyArea>[];
    for (var index = 0; index < bodyAreaIds.length; index++) {
      final id = bodyAreaIds[index];
      bodyAreas.add(
        ApprovedBodyArea(
          id: id,
          labels: _bodyAreaLabels[id] ?? {'en': id, 'es': id},
          sortOrder: index,
        ),
      );
    }

    final families = <ApprovedEquipmentFamily>[];
    for (var index = 0; index < familyRows.length; index++) {
      final map = _map(familyRows[index], 'equipment family');
      final id = _string(map['family_id'], 'family_id');
      final term = termsById['term.equipment.$id'];
      final labels = <String, String>{
        ...?term?.labels,
        if (map['display_name_en'] is String)
          'en': (map['display_name_en'] as String),
      };
      families.add(
        ApprovedEquipmentFamily(id: id, labels: labels, sortOrder: index),
      );
    }

    final subtypes = <ApprovedEquipmentSubtype>[];
    for (var index = 0; index < subtypeRows.length; index++) {
      final map = _map(subtypeRows[index], 'equipment subtype');
      final id = _string(map['equipment_subtype_id'], 'equipment_subtype_id');
      final familyId = _string(
        map['equipment_family_id'],
        'equipment_family_id',
      );
      final term = termsById['term.equipment.$id'];
      subtypes.add(
        ApprovedEquipmentSubtype(
          id: id,
          familyId: familyId,
          labels: term?.labels ?? const {},
          sortOrder: index,
        ),
      );
    }

    return ApprovedExerciseTaxonomy(
      groups: groups,
      regions: regions,
      bodyAreas: bodyAreas,
      equipmentFamilies: families,
      equipmentSubtypes: subtypes,
    );
  }

  List<ApprovedExerciseRecord> _parseExercises(Map<String, dynamic> json) {
    final rawRecords = json['records'];
    if (rawRecords is! List) {
      throw const FormatException('exercise_catalog.json has no records list.');
    }
    final records = <ApprovedExerciseRecord>[];
    for (final raw in rawRecords) {
      final map = _map(raw, 'exercise record');
      if (!_isDisplayable(map['review_state'])) continue;
      final id = _string(map['exercise_id'], 'exercise_id');
      final localizedNames = _localizedMap(
        map['localized_names'],
        'localized_names',
      );
      if ((localizedNames['en'] ?? '').isEmpty) {
        throw FormatException('Exercise $id has no approved English name.');
      }
      final source = _map(map['source'], 'exercise source');
      final contributions = <ApprovedMuscleContribution>[];
      for (final rawContribution in _list(
        map['muscle_contributions'],
        'muscle_contributions',
      )) {
        final contribution = _map(rawContribution, 'muscle contribution');
        final value = _number(contribution['contribution'], 'contribution');
        if (value != 1.0 && value != 0.6 && value != 0.3) {
          throw FormatException(
            'Exercise $id has non-canonical contribution $value.',
          );
        }
        contributions.add(
          ApprovedMuscleContribution(
            regionId: _string(contribution['region_id'], 'region_id'),
            contribution: value,
          ),
        );
      }
      final variants = <ApprovedEquipmentVariant>[];
      for (final rawVariant in _list(
        map['equipment_variants'],
        'equipment_variants',
      )) {
        final variant = _map(rawVariant, 'equipment variant');
        variants.add(
          ApprovedEquipmentVariant(
            subtypeId: _string(
              variant['equipment_subtype_id'],
              'equipment_subtype_id',
            ),
            familyId: _string(
              variant['equipment_family_id'],
              'equipment_family_id',
            ),
            isPrimary: variant['is_primary'] == true,
            sourceLabel: variant['source_label'] is String
                ? variant['source_label'] as String
                : null,
          ),
        );
      }
      if (variants.where((variant) => variant.isPrimary).length != 1) {
        throw FormatException(
          'Exercise $id must have exactly one primary equipment variant.',
        );
      }
      final tokens = <ApprovedSourceToken>[];
      for (final rawToken in _list(map['source_tokens'], 'source_tokens')) {
        final token = _map(rawToken, 'source token');
        final weightRaw = token['weight'];
        tokens.add(
          ApprovedSourceToken(
            ordinal: _int(token['ordinal'], 'source token ordinal'),
            token: _string(token['token'], 'source token'),
            weight: weightRaw is num ? weightRaw.toDouble() : null,
          ),
        );
      }
      final lastReviewedRaw = map['last_reviewed'];
      final lastReviewed = lastReviewedRaw is String ? lastReviewedRaw : null;
      if (lastReviewed == null || lastReviewed.length != 10) {
        throw FormatException(
          'Displayable exercise $id must carry a last_reviewed date.',
        );
      }
      final jointActionRaw = map['joint_action'];
      records.add(
        ApprovedExerciseRecord(
          id: id,
          sourceId: _string(source['source_id'] ?? id, 'source_id'),
          sourceName: _string(source['source_name'] ?? id, 'source_name'),
          sourceRef: _string(source['source_ref'] ?? '', 'source_ref'),
          localizedNames: localizedNames,
          exerciseClassToken: _string(map['exercise_class'], 'exercise_class'),
          trainingCategoryToken: _string(
            map['training_category'],
            'training_category',
          ),
          movementPatternToken: _string(
            map['movement_pattern'],
            'movement_pattern',
          ),
          jointActionToken: jointActionRaw is String ? jointActionRaw : null,
          primaryEquipmentSubtypeId: _string(
            map['primary_equipment_subtype_id'],
            'primary_equipment_subtype_id',
          ),
          primaryEquipmentFamilyId: _string(
            map['primary_equipment_family_id'],
            'primary_equipment_family_id',
          ),
          equipmentVariants: variants,
          muscleContributions: contributions,
          sourceTokens: tokens,
          bodyAreaIds: _stringList(map['body_areas'], 'exercise body_areas'),
          summaryKey: _string(map['summary_key'], 'summary_key'),
          techniqueSummaryKey: _string(
            map['technique_summary_key'],
            'technique_summary_key',
          ),
          reviewState: map['review_state'] as String,
          lastReviewed: lastReviewed,
        ),
      );
      // Validate canonical tokens eagerly so a malformed approved record is
      // never silently misclassified in the library UI.
      final record = records.last;
      final exerciseClass = _exerciseClass(record);
      final movementPattern = _movementPattern(record);
      _trainingCategory(record);
      final jointAction = _jointAction(record);
      if (record.jointActionToken != null && jointAction == null) {
        throw FormatException(
          'Exercise ${record.id} has an unknown joint_action token.',
        );
      }
      if ((movementPattern == MovementPattern.jointAction) !=
          (jointAction != null)) {
        throw FormatException(
          'Exercise ${record.id} must carry joint_action exactly when its '
          'movement pattern is joint_action.',
        );
      }
      if (exerciseClass == ExerciseClass.isolation &&
          movementPattern != MovementPattern.jointAction) {
        throw FormatException(
          'Isolation exercise ${record.id} must use the joint_action pattern.',
        );
      }
    }
    return records;
  }

  Map<String, ApprovedExerciseProse> _parseProse(
    Map<String, dynamic> json,
    Set<String> exerciseIds,
  ) {
    final rawExercises = json['exercises'];
    if (rawExercises is! List) return const {};
    final result = <String, ApprovedExerciseProse>{};
    for (final raw in rawExercises) {
      final map = _map(raw, 'wiki exercise');
      if (!_isDisplayable(map['review_state'])) continue;
      final id = map['exercise_id'];
      if (id is! String || !exerciseIds.contains(id)) continue;
      final summaryLabels = _localizedMap(
        map['summary'],
        'wiki exercise summary',
      );
      final techniqueLabels = _localizedMap(
        map['technique_summary'],
        'wiki exercise technique summary',
      );
      if (summaryLabels.isEmpty && techniqueLabels.isEmpty) continue;
      final lastReviewedRaw = map['last_reviewed'];
      result[id] = ApprovedExerciseProse(
        summaryLabels: summaryLabels,
        techniqueLabels: techniqueLabels,
        reviewState: map['review_state'] as String,
        lastReviewed: lastReviewedRaw is String ? lastReviewedRaw : null,
      );
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Small helpers
  // ---------------------------------------------------------------------------

  ExerciseClass _exerciseClass(ApprovedExerciseRecord record) {
    final value = parseEnumValueToken(
      ExerciseClass.values,
      record.exerciseClassToken,
    );
    if (value == null) {
      throw FormatException(
        'Exercise ${record.id} has unknown exercise_class token '
        '${record.exerciseClassToken}.',
      );
    }
    return value;
  }

  TrainingCategory _trainingCategory(ApprovedExerciseRecord record) {
    final value = parseEnumValueToken(
      TrainingCategory.values,
      record.trainingCategoryToken,
    );
    if (value == null) {
      throw FormatException(
        'Exercise ${record.id} has unknown training_category token '
        '${record.trainingCategoryToken}.',
      );
    }
    return value;
  }

  MovementPattern _movementPattern(ApprovedExerciseRecord record) {
    final value = parseEnumValueToken(
      MovementPattern.values,
      record.movementPatternToken,
    );
    if (value == null) {
      throw FormatException(
        'Exercise ${record.id} has unknown movement_pattern token '
        '${record.movementPatternToken}.',
      );
    }
    return value;
  }

  JointAction? _jointAction(ApprovedExerciseRecord record) {
    final token = record.jointActionToken;
    if (token == null) return null;
    return parseEnumValueToken(JointAction.values, token);
  }

  LocalizedValue _requiredLabel({
    required String key,
    required Map<String, String> labels,
    required String fallbackText,
    required String locale,
  }) {
    return LocalizedLabels.resolve(key: key, labels: labels, locale: locale) ??
        LocalizedValue(
          key: key,
          text: fallbackText,
          locale: locale,
          usedFallback: false,
        );
  }

  static String _exerciseNameKey(String exerciseId) =>
      'wiki.exercise.${exerciseId.toLowerCase()}.name';

  static bool _isDisplayable(Object? state) =>
      state == 'reviewed' || state == 'approved';

  static Map<String, dynamic> _decodeMap(String assetName, String text) {
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('$assetName is not a JSON object.');
    }
    return decoded;
  }

  static Map<String, dynamic> _map(Object? value, String label) {
    if (value is Map<String, dynamic>) return value;
    throw FormatException('Expected JSON object for $label.');
  }

  static Map<String, dynamic>? _optionalMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    return null;
  }

  static List<dynamic> _list(Object? value, String label) {
    if (value is List) return value;
    throw FormatException('Expected JSON list for $label.');
  }

  static String _string(Object? value, String label) {
    if (value is String) return value;
    if (value is num) return value.toString();
    throw FormatException('Expected string for $label.');
  }

  static double _number(Object? value, String label) {
    if (value is num) return value.toDouble();
    throw FormatException('Expected number for $label.');
  }

  static int _int(Object? value, String label) {
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value);
      if (parsed != null) return parsed;
    }
    throw FormatException('Expected integer for $label.');
  }

  static List<String> _stringList(Object? value, String label) {
    if (value == null) return const [];
    if (value is! List) {
      throw FormatException('Expected list for $label.');
    }
    return [
      for (final entry in value)
        if (entry is String) entry,
    ];
  }

  static Map<String, String> _localizedMap(Object? value, String label) {
    if (value == null) return const {};
    if (value is! Map) {
      throw FormatException('Expected localized map for $label.');
    }
    final result = <String, String>{};
    for (final entry in value.entries) {
      if (entry.key is String && entry.value is String) {
        final text = (entry.value as String).trim();
        if (text.isNotEmpty) result[entry.key as String] = text;
      }
    }
    return result;
  }
}
