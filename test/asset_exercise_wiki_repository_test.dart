import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_wiki_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_types.dart';
import 'package:zen_monkey/data/repositories/exercise_wiki_repository.dart';

final class _MemoryAssetBundle extends AssetBundle {
  _MemoryAssetBundle(this.assets);

  final Map<String, String> assets;

  @override
  Future<ByteData> load(String key) async {
    final value = assets[key];
    if (value == null) throw StateError('Missing asset $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(value)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final value = assets[key];
    if (value == null) throw StateError('Missing asset $key');
    return value;
  }
}

Map<String, dynamic> _catalogRecord({
  required String id,
  required String name,
  required String esName,
  String reviewState = 'approved',
}) {
  return {
    'exercise_id': id,
    'source': {
      'source_id': id,
      'source_name': name,
      'source_ref': 'synthetic-ref@$id',
    },
    'localized_names': {'en': name, 'es': esName},
    'training_category': 'strength',
    'exercise_class': 'compound',
    'movement_pattern': 'horizontal_push',
    'joint_action': null,
    'muscle_contributions': [
      {'region_id': 'pectoralis-major', 'contribution': 1.0},
    ],
    'source_tokens': [
      {'ordinal': 1, 'token': 'chest', 'weight': 1.0},
    ],
    'body_areas': ['upper_body'],
    'primary_equipment_subtype_id': 'bodyweight',
    'primary_equipment_family_id': 'bodyweight_calisthenics',
    'equipment_variants': [
      {
        'equipment_subtype_id': 'bodyweight',
        'equipment_family_id': 'bodyweight_calisthenics',
        'is_primary': true,
        'source_label': 'body only',
      },
    ],
    'summary_key': 'wiki.exercise.${id.toLowerCase()}.summary',
    'technique_summary_key': 'wiki.exercise.${id.toLowerCase()}.technique',
    'review_state': reviewState,
    'last_reviewed': '2026-12-30',
  };
}

Map<String, dynamic> _claim({
  required String id,
  required String subjectKind,
  required String subjectId,
  required String claimType,
  required String grade,
  Map<String, String>? text,
  Map<String, String>? caveat,
  String reviewState = 'approved',
  List<String> citations = const [],
  List<String> indirectCitations = const [],
  Map<String, String>? indirectNote,
}) {
  return {
    'claim_id': id,
    'subject_kind': subjectKind,
    'subject_id': subjectId,
    'claim_type': claimType,
    'claim_text':
        text ?? {'en': 'Synthetic claim $id', 'es': 'Afirmación sintética $id'},
    'evidence_grade': grade,
    'caveat':
        caveat ??
        {'en': 'Synthetic caveat $id', 'es': 'Salvedad sintética $id'},
    'review_state': reviewState,
    'last_reviewed': '2026-12-30',
    'citation_ids': citations,
    'indirect_citation_ids': indirectCitations,
    'indirect_citation_note': ?indirectNote,
    'claim_text_key': 'wiki.claim.$id',
    'caveat_key': 'wiki.claim.$id.caveat',
  };
}

Map<String, dynamic> _citation({
  required String id,
  required String kind,
  String reviewState = 'reviewed',
  Map<String, String>? takeaway,
}) {
  return {
    'citation_id': id,
    'title': 'Synthetic title $id',
    'authors_or_org': 'Synthetic authors $id',
    'year': 2026,
    'venue': 'Synthetic venue $id',
    'doi_or_pmid': 'PMID: 00000001',
    'url': 'https://example.test/$id',
    'source_kind': kind,
    'language': 'en',
    'takeaway':
        takeaway ??
        {'en': 'Synthetic takeaway $id', 'es': 'Idea sintética $id'},
    'last_verified': '2026-12-30',
    'review_state': reviewState,
  };
}

_MemoryAssetBundle _syntheticBundle() {
  final journal = _citation(id: 'cite.journal', kind: 'journal');
  final institutional = _citation(
    id: 'cite.institutional',
    kind: 'institutional_education',
  );
  final reference = _citation(
    id: 'cite.reference',
    kind: 'reference_work',
    takeaway: {'en': 'Synthetic reference takeaway'},
  );
  final draftCitation = _citation(
    id: 'cite.draft',
    kind: 'journal',
    reviewState: 'draft',
  );

  final catalog = {
    'review_state': 'approved',
    'taxonomy': {
      'groups': [
        {
          'group_id': 'chest',
          'display_name_en': 'Chest',
          'display_name_es': 'Pecho',
          'member_region_ids': ['pectoralis-major'],
          'body_areas': ['upper_body'],
          'sort_order': 1,
        },
      ],
      'regions': [
        {
          'region_id': 'pectoralis-major',
          'canonical_name_en': 'Pectoralis major',
          'short_name_en': 'Chest',
          'tissue_type': 'muscle',
          'primary_group_id': 'chest',
          'group_ids': ['chest'],
          'body_areas': ['upper_body'],
        },
      ],
      'body_area_groups': {
        'upper_body': ['chest'],
        'lower_body': <String>[],
        'core': <String>[],
      },
    },
    'equipment': {
      'families': [
        {
          'family_id': 'bodyweight_calisthenics',
          'display_name_en': 'Bodyweight / calisthenics',
          'subtype_ids': ['bodyweight'],
        },
      ],
      'subtypes': [
        {
          'equipment_subtype_id': 'bodyweight',
          'equipment_family_id': 'bodyweight_calisthenics',
        },
      ],
    },
    'records': [
      _catalogRecord(
        id: 'Push_Up',
        name: 'Push-Up',
        esName: 'Flexión de pecho',
      ),
      _catalogRecord(id: 'Pull_Up', name: 'Pull-Up', esName: 'Dominada'),
      _catalogRecord(
        id: 'Draft_Exercise',
        name: 'Draft Exercise',
        esName: 'Borrador',
        reviewState: 'draft',
      ),
    ],
  };

  final wiki = {
    'review_state': 'approved',
    'exercises': [
      {
        'exercise_id': 'Push_Up',
        'source_name': 'Push-Up',
        'source_ref': 'synthetic-ref@Push_Up',
        'review_state': 'approved',
        'summary': {'en': 'Approved push summary'},
        'technique_summary': {'en': 'Approved push technique'},
        'last_reviewed': '2026-12-30',
      },
      {
        'exercise_id': 'Pull_Up',
        'source_name': 'Pull-Up',
        'source_ref': 'synthetic-ref@Pull_Up',
        'review_state': 'approved',
        'summary': {'en': 'Approved pull summary'},
        'technique_summary': {'en': 'Approved pull technique'},
        'last_reviewed': '2026-12-30',
      },
      {
        'exercise_id': 'Draft_Exercise',
        'review_state': 'draft',
        'summary': {'en': 'Draft summary'},
        'technique_summary': {'en': 'Draft technique'},
      },
    ],
    'citations': [journal, institutional, reference, draftCitation],
    'claims': [
      _claim(
        id: 'claim.exercise.Push_Up.classification',
        subjectKind: 'exercise',
        subjectId: 'Push_Up',
        claimType: 'classification',
        grade: 'E4',
        citations: ['cite.reference', 'cite.draft'],
      ),
      _claim(
        id: 'claim.exercise.Push_Up.muscle_target',
        subjectKind: 'exercise',
        subjectId: 'Push_Up',
        claimType: 'muscle_target',
        grade: 'E2',
        citations: ['cite.journal', 'cite.institutional'],
        indirectCitations: ['cite.journal'],
        indirectNote: {
          'en': 'Indirect synthetic note',
          'es': 'Nota sintética indirecta',
        },
      ),
      // E3 without an institutional citation must be withheld by D-23 guard.
      _claim(
        id: 'claim.exercise.Push_Up.technique',
        subjectKind: 'exercise',
        subjectId: 'Push_Up',
        claimType: 'technique',
        grade: 'E3',
        citations: ['cite.journal'],
      ),
      _claim(
        id: 'claim.exercise.Pull_Up.classification',
        subjectKind: 'exercise',
        subjectId: 'Pull_Up',
        claimType: 'classification',
        grade: 'E4',
        reviewState: 'draft',
      ),
      _claim(
        id: 'claim.exercise.Pull_Up.technique',
        subjectKind: 'exercise',
        subjectId: 'Pull_Up',
        claimType: 'technique',
        grade: 'E4',
        text: {'en': 'Approved fallback claim'},
      ),
    ],
  };

  final muscleWiki = {
    'review_state': 'approved',
    'groups': [
      {
        'id': 'chest',
        'kind': 'muscle_group',
        'sort_order': 1,
        'display_name': {'en': 'Chest', 'es': 'Pecho'},
        'anatomical_name': {'en': 'Chest muscles', 'es': 'Músculos del pecho'},
        'common_names': {
          'en': ['Chest'],
          'es': ['Pecho'],
        },
        'aliases': {
          'en': ['chest'],
          'es': ['pecho'],
        },
        'member_region_ids': ['pectoralis-major'],
        'body_areas': ['upper_body'],
        'summary': {
          'en': 'Synthetic chest summary',
          'es': 'Resumen sintético del pecho',
        },
        'claim_ids': [
          'claim.group.chest.classification',
          'claim.group.chest.anatomy_function',
        ],
        'review_state': 'approved',
        'last_reviewed': '2026-12-30',
      },
      {
        'id': 'draft-group',
        'sort_order': 2,
        'display_name': {'en': 'Draft group'},
        'member_region_ids': <String>[],
        'body_areas': <String>[],
        'summary': {'en': 'Draft group summary'},
        'claim_ids': <String>[],
        'review_state': 'draft',
        'last_reviewed': '2026-12-30',
      },
    ],
    'regions': [
      {
        'id': 'pectoralis-major',
        'kind': 'muscle_region',
        'sort_order': 1,
        'tissue_type': 'muscle',
        'canonical_name': {'en': 'Pectoralis major', 'es': 'Pectoral mayor'},
        'short_name': {'en': 'Chest', 'es': 'Pecho'},
        'anatomical_name': {'en': 'Pectoralis major', 'es': 'Pectoral mayor'},
        'common_names': {
          'en': ['Chest'],
          'es': ['Pecho'],
        },
        'aliases': {
          'en': ['pec major'],
          'es': ['pectoral mayor'],
        },
        'primary_group_id': 'chest',
        'group_ids': ['chest'],
        'body_areas': ['upper_body'],
        'summary': {
          'en': 'Synthetic region summary',
          'es': 'Resumen sintético de la región',
        },
        'claim_ids': [
          'claim.region.pectoralis.definition',
          'claim.region.pectoralis.anatomy_function',
          'claim.region.pectoralis.draft',
        ],
        'review_state': 'approved',
        'last_reviewed': '2026-12-30',
      },
      {
        'id': 'draft-region',
        'sort_order': 2,
        'tissue_type': 'muscle',
        'canonical_name': {'en': 'Draft region'},
        'short_name': {'en': 'Draft'},
        'primary_group_id': 'chest',
        'group_ids': ['chest'],
        'body_areas': ['upper_body'],
        'summary': {'en': 'Draft region summary'},
        'claim_ids': <String>[],
        'review_state': 'draft',
        'last_reviewed': '2026-12-30',
      },
    ],
    'citations': [journal, institutional],
    'claims': [
      _claim(
        id: 'claim.group.chest.classification',
        subjectKind: 'muscle_group',
        subjectId: 'chest',
        claimType: 'classification',
        grade: 'E4',
      ),
      _claim(
        id: 'claim.group.chest.anatomy_function',
        subjectKind: 'muscle_group',
        subjectId: 'chest',
        claimType: 'anatomy_function',
        grade: 'E2',
        citations: ['cite.journal', 'cite.institutional'],
      ),
      _claim(
        id: 'claim.region.pectoralis.definition',
        subjectKind: 'muscle_region',
        subjectId: 'pectoralis-major',
        claimType: 'definition',
        grade: 'E2',
        citations: ['cite.journal', 'cite.institutional'],
      ),
      _claim(
        id: 'claim.region.pectoralis.anatomy_function',
        subjectKind: 'muscle_region',
        subjectId: 'pectoralis-major',
        claimType: 'anatomy_function',
        grade: 'E3',
        citations: ['cite.journal', 'cite.institutional'],
      ),
      _claim(
        id: 'claim.region.pectoralis.draft',
        subjectKind: 'muscle_region',
        subjectId: 'pectoralis-major',
        claimType: 'definition',
        grade: 'E2',
        reviewState: 'draft',
        citations: ['cite.journal', 'cite.institutional'],
      ),
    ],
  };

  final terms = {
    'review_state': 'approved',
    'terms': [
      {
        'term_id': 'term.superset',
        'term_type': 'workout_structure',
        'label_key': 'wiki.term.superset.label',
        'summary_key': 'wiki.term.superset.summary',
        'label': {'en': 'Superset', 'es': 'Superserie'},
        'summary': {
          'en': 'Synthetic superset definition',
          'es': 'Definición sintética de superserie',
        },
        'related_term_ids': ['term.circuit'],
        'claim_ids': ['claim.term.superset.definition'],
        'review_state': 'approved',
        'last_reviewed': '2026-12-30',
        'sort_order': 1,
      },
      {
        'term_id': 'term.circuit',
        'term_type': 'workout_structure',
        'label_key': 'wiki.term.circuit.label',
        'summary_key': 'wiki.term.circuit.summary',
        'label': {'en': 'Circuit', 'es': 'Circuito'},
        'summary': {
          'en': 'Synthetic circuit definition',
          'es': 'Definición sintética de circuito',
        },
        'related_term_ids': <String>[],
        'claim_ids': ['claim.term.circuit.definition'],
        'review_state': 'approved',
        'last_reviewed': '2026-12-30',
        'sort_order': 2,
      },
      {
        'term_id': 'term.equipment.bodyweight',
        'term_type': 'equipment_subtype',
        'label_key': 'wiki.term.equipment.bodyweight.label',
        'summary_key': 'wiki.term.equipment.bodyweight.summary',
        'label': {'en': 'Bodyweight', 'es': 'Peso corporal'},
        'summary': {
          'en': 'Synthetic bodyweight definition',
          'es': 'Definición sintética de peso corporal',
        },
        'related_term_ids': <String>[],
        'claim_ids': <String>[],
        'equipment_family_id': 'bodyweight_calisthenics',
        'equipment_subtype_id': 'bodyweight',
        'review_state': 'approved',
        'last_reviewed': '2026-12-30',
        'sort_order': 3,
      },
      {
        'term_id': 'term.equipment.bodyweight_calisthenics',
        'term_type': 'equipment_family',
        'label_key': 'wiki.term.equipment.bodyweight_calisthenics.label',
        'summary_key': 'wiki.term.equipment.bodyweight_calisthenics.summary',
        'label': {
          'en': 'Bodyweight / calisthenics',
          'es': 'Peso corporal / calistenia',
        },
        'summary': {
          'en': 'Synthetic family definition',
          'es': 'Definición sintética de familia',
        },
        'related_term_ids': ['term.equipment.bodyweight'],
        'claim_ids': <String>[],
        'equipment_family_id': 'bodyweight_calisthenics',
        'review_state': 'approved',
        'last_reviewed': '2026-12-30',
        'sort_order': 4,
      },
      {
        'term_id': 'term.draft',
        'term_type': 'workout_structure',
        'label_key': 'wiki.term.draft.label',
        'summary_key': 'wiki.term.draft.summary',
        'label': {'en': 'Draft term', 'es': 'Término borrador'},
        'summary': {'en': 'Draft term summary'},
        'related_term_ids': <String>[],
        'claim_ids': <String>[],
        'review_state': 'draft',
        'last_reviewed': '2026-12-30',
        'sort_order': 5,
      },
    ],
    'claims': [
      _claim(
        id: 'claim.term.superset.definition',
        subjectKind: 'workout_structure',
        subjectId: 'term.superset',
        claimType: 'definition',
        grade: 'E4',
        text: {'en': 'Synthetic superset definition'},
      ),
      _claim(
        id: 'claim.term.circuit.definition',
        subjectKind: 'workout_structure',
        subjectId: 'term.circuit',
        claimType: 'definition',
        grade: 'E4',
      ),
      _claim(
        id: 'claim.equipment_subtype.bodyweight.definition',
        subjectKind: 'equipment_subtype',
        subjectId: 'bodyweight',
        claimType: 'definition',
        grade: 'E4',
      ),
    ],
    'citations': <Map<String, dynamic>>[],
    'aliases': [
      {
        'alias_id': 'alias.en.superset',
        'alias': 'Superset',
        'normalized_alias': 'superset',
        'locale': 'en',
        'targets': [
          {'target_kind': 'wiki_term', 'target_id': 'term.superset'},
        ],
        'hotlink_enabled': true,
        'search_only': false,
        'sort_order': 1,
      },
      {
        'alias_id': 'alias.en.set',
        'alias': 'set',
        'normalized_alias': 'set',
        'locale': 'en',
        'targets': [
          {'target_kind': 'wiki_term', 'target_id': 'term.superset'},
        ],
        'hotlink_enabled': false,
        'search_only': true,
        'sort_order': 2,
      },
      {
        'alias_id': 'alias.en.ambiguous',
        'alias': 'ambiguous',
        'normalized_alias': 'ambiguous',
        'locale': 'en',
        'targets': [
          {'target_kind': 'wiki_term', 'target_id': 'term.superset'},
          {'target_kind': 'wiki_term', 'target_id': 'term.circuit'},
        ],
        'hotlink_enabled': true,
        'search_only': false,
        'sort_order': 3,
      },
      {
        'alias_id': 'alias.en.multi',
        'alias': 'multi',
        'normalized_alias': 'multi',
        'locale': 'en',
        'targets': [
          {'target_kind': 'wiki_term', 'target_id': 'term.superset'},
          {'target_kind': 'wiki_term', 'target_id': 'term.circuit'},
        ],
        'hotlink_enabled': false,
        'search_only': true,
        'sort_order': 4,
      },
      {
        'alias_id': 'alias.en.pecs',
        'alias': 'pecs',
        'normalized_alias': 'pecs',
        'locale': 'en',
        'targets': [
          {'target_kind': 'muscle_group', 'target_id': 'chest'},
        ],
        'hotlink_enabled': true,
        'search_only': false,
        'sort_order': 5,
      },
      {
        'alias_id': 'alias.en.pec_major',
        'alias': 'pec major',
        'normalized_alias': 'pec major',
        'locale': 'en',
        'targets': [
          {'target_kind': 'muscle_region', 'target_id': 'pectoralis-major'},
        ],
        'hotlink_enabled': true,
        'search_only': false,
        'sort_order': 6,
      },
      {
        'alias_id': 'alias.es.superserie',
        'alias': 'Superserie',
        'normalized_alias': 'superserie',
        'locale': 'es',
        'targets': [
          {'target_kind': 'wiki_term', 'target_id': 'term.superset'},
        ],
        'hotlink_enabled': true,
        'search_only': false,
        'sort_order': 7,
      },
      {
        'alias_id': 'alias.es.pecho',
        'alias': 'Pecho',
        'normalized_alias': 'pecho',
        'locale': 'es',
        'targets': [
          {'target_kind': 'muscle_group', 'target_id': 'chest'},
        ],
        'hotlink_enabled': true,
        'search_only': false,
        'sort_order': 8,
      },
    ],
  };

  return _MemoryAssetBundle({
    'assets/data/exercise_catalog.json': jsonEncode(catalog),
    'assets/data/exercise_wiki.json': jsonEncode(wiki),
    'assets/data/muscle_wiki.json': jsonEncode(muscleWiki),
    'assets/data/wiki_terms.json': jsonEncode(terms),
  });
}

AssetExerciseWikiRepository _syntheticRepository() {
  final bundle = _syntheticBundle();
  return AssetExerciseWikiRepository(
    bundle: bundle,
    library: AssetExerciseDataSource(bundle: bundle),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'synthetic wiki repository restricts display and applies D-23 guards',
    () async {
      final repository = _syntheticRepository();

      final pushUp = await repository.readExerciseWiki('Push_Up', locale: 'en');
      expect(pushUp, isNotNull);
      expect(pushUp!.sourceName, 'Push-Up');
      expect(pushUp.sourceRef, 'synthetic-ref@Push_Up');
      expect(pushUp.reviewState, 'approved');
      expect(pushUp.claims.map((claim) => claim.claim.stableId), [
        'claim.exercise.Push_Up.classification',
        'claim.exercise.Push_Up.muscle_target',
      ]);
      // E3 without an institutional source is withheld; draft citations excluded.
      final classification = pushUp.claims.first;
      expect(classification.claim.evidenceGrade, EvidenceGrade.e4);
      expect(classification.citations.map((citation) => citation.stableId), [
        'cite.reference',
      ]);
      final target = pushUp.claims[1];
      expect(target.claim.evidenceGrade, EvidenceGrade.e2);
      expect(target.citations.map((citation) => citation.stableId), [
        'cite.journal',
        'cite.institutional',
      ]);
      expect(target.indirectCitations.single.stableId, 'cite.journal');
      expect(target.indirectCitationNote?.text, 'Indirect synthetic note');

      final pullUp = await repository.readExerciseWiki('Pull_Up', locale: 'es');
      expect(pullUp, isNotNull);
      expect(pullUp!.claims.map((claim) => claim.claim.stableId), [
        'claim.exercise.Pull_Up.technique',
      ]);
      expect(pullUp.claims.single.claim.text.text, 'Approved fallback claim');
      expect(pullUp.claims.single.claim.text.usedFallback, isTrue);
      // Summaries fall back to EN and mark the fallback.
      expect(pullUp.exercise.summary.summary?.text, 'Approved pull summary');
      expect(pullUp.exercise.summary.summary?.usedFallback, isTrue);

      expect(
        await repository.readExerciseWiki('Draft_Exercise', locale: 'en'),
        isNull,
      );

      final classificationClaims = await repository.readClaims(
        subjectKind: WikiSubjectKind.exercise,
        subjectId: 'Push_Up',
        locale: 'en',
      );
      expect(classificationClaims, hasLength(2));

      final equipmentClaims = await repository.readClaims(
        subjectKind: WikiSubjectKind.equipmentSubtype,
        subjectId: 'term.equipment.bodyweight',
        locale: 'en',
      );
      expect(
        equipmentClaims.single.claim.stableId,
        'claim.equipment_subtype.bodyweight.definition',
      );
    },
  );

  test(
    'synthetic muscle wiki entries and terms honour display gates',
    () async {
      final repository = _syntheticRepository();

      final group = await repository.readMuscleGroup('chest', locale: 'en');
      expect(group, isNotNull);
      expect(group!.name.text, 'Chest');
      expect(group.members.single.id, 'pectoralis-major');
      expect(group.members.single.name.text, 'Chest');
      expect(group.claims.map((claim) => claim.claim.stableId), [
        'claim.group.chest.classification',
        'claim.group.chest.anatomy_function',
      ]);
      final anatomy = group.claims[1];
      expect(anatomy.claim.evidenceGrade, EvidenceGrade.e2);
      expect(anatomy.citations, hasLength(2));

      final region = await repository.readMuscleRegion(
        'pectoralis-major',
        locale: 'es',
      );
      expect(region, isNotNull);
      expect(region!.canonicalName.text, 'Pectoral mayor');
      expect(region.summary?.text, 'Resumen sintético de la región');
      expect(region.claims.map((claim) => claim.claim.stableId), [
        'claim.region.pectoralis.definition',
        'claim.region.pectoralis.anatomy_function',
      ]);

      expect(
        await repository.readMuscleGroup('draft-group', locale: 'en'),
        isNull,
      );
      expect(
        await repository.readMuscleRegion('draft-region', locale: 'en'),
        isNull,
      );

      final terms = await repository.readTerms(locale: 'en');
      expect(terms.map((term) => term.id), [
        'term.superset',
        'term.circuit',
        'term.equipment.bodyweight',
        'term.equipment.bodyweight_calisthenics',
      ]);
      final superset = await repository.readTerm('term.superset', locale: 'en');
      expect(superset!.label.text, 'Superset');
      expect(superset.claims.single.claim.evidenceGrade, EvidenceGrade.e4);
      expect(superset.claims.single.citations, isEmpty);
      expect(superset.relatedTermIds, ['term.circuit']);
      expect(
        superset.aliases.map((alias) => alias.alias),
        contains('Superset'),
      );
      // Only the requested locale's alias rows are returned; search-only rows
      // remain visible as aliases but are not hotlinked.
      expect(superset.aliases.any((alias) => alias.alias == 'set'), isTrue);
      expect(
        superset.aliases
            .firstWhere((alias) => alias.alias == 'Superset')
            .hotlinkEnabled,
        isTrue,
      );
      expect(
        superset.aliases
            .firstWhere((alias) => alias.alias == 'set')
            .hotlinkEnabled,
        isFalse,
      );
      expect(await repository.readTerm('term.draft', locale: 'en'), isNull);
    },
  );

  test(
    'synthetic hotlink registry excludes disabled/multi-target aliases',
    () async {
      final repository = _syntheticRepository();
      final en = await repository.readHotlinkAliases(locale: 'en');
      expect(en.map((alias) => alias.normalizedAlias).toSet(), {
        'superset',
        'pecs',
        'pec major',
      });
      expect(en.any((alias) => alias.normalizedAlias == 'set'), isFalse);
      expect(en.any((alias) => alias.normalizedAlias == 'ambiguous'), isFalse);
      expect(en.any((alias) => alias.normalizedAlias == 'multi'), isFalse);

      final termAlias = en.firstWhere(
        (alias) => alias.targetId == 'term.superset',
      );
      expect(termAlias.targetKind, HotlinkTargetKind.wikiTerm);
      final groupAlias = en.firstWhere((alias) => alias.targetId == 'chest');
      expect(groupAlias.targetKind, HotlinkTargetKind.muscleGroup);
      expect(groupAlias.label.text, 'Chest');
      final regionAlias = en.firstWhere(
        (alias) => alias.targetId == 'pectoralis-major',
      );
      expect(regionAlias.targetKind, HotlinkTargetKind.muscleRegion);

      final es = await repository.readHotlinkAliases(locale: 'es');
      expect(es.map((alias) => alias.normalizedAlias).toSet(), {
        'superserie',
        'pecho',
      });
      expect(es.every((alias) => !alias.usedFallback), isTrue);

      final fallback = await repository.readHotlinkAliases(locale: 'fr');
      expect(fallback.map((alias) => alias.normalizedAlias).toSet(), {
        'superset',
        'pecs',
        'pec major',
      });
      expect(fallback.every((alias) => alias.usedFallback), isTrue);
      expect(fallback.every((alias) => alias.sourceLocale == 'en'), isTrue);
    },
  );

  test(
    'synthetic local search is accent-insensitive and filter-aware',
    () async {
      final repository = _syntheticRepository();

      final exact = await repository.search(
        const WikiSearchQuery(locale: 'en', searchText: 'superset'),
      );
      expect(exact.first.type, WikiSearchResultType.term);
      expect(exact.first.id, 'term.superset');
      expect(exact.first.matchedAlias, 'Superset');

      final accentless = await repository.search(
        const WikiSearchQuery(locale: 'es', searchText: 'pecho'),
      );
      expect(
        accentless.any(
          (result) => result.type == WikiSearchResultType.muscleGroup,
        ),
        isTrue,
      );
      final accent = await repository.search(
        const WikiSearchQuery(locale: 'es', searchText: 'Pecho'),
      );
      expect(
        accent.map((result) => result.id),
        accentless.map((result) => result.id),
      );

      final filtered = await repository.search(
        const WikiSearchQuery(
          locale: 'en',
          types: {WikiSearchResultType.exercise},
          classes: {ExerciseClass.compound},
          bodyAreaIds: {'upper_body'},
          equipmentFamilyIds: {'bodyweight_calisthenics'},
          searchText: 'push',
        ),
      );
      expect(filtered.map((result) => result.id), ['Push_Up']);
      expect(
        filtered.every(
          (result) => result.type == WikiSearchResultType.exercise,
        ),
        isTrue,
      );

      final noMatch = await repository.search(
        const WikiSearchQuery(
          locale: 'en',
          types: {WikiSearchResultType.exercise},
          classes: {ExerciseClass.isolation},
          searchText: 'push',
        ),
      );
      expect(noMatch, isEmpty);
    },
  );

  test(
    'real accepted assets load 897 exercises, 24 groups, 63 regions, 120 terms',
    () async {
      final source = AssetExerciseDataSource();
      final catalog = await source.readCatalog(locale: 'en');
      final repository = AssetExerciseWikiRepository(library: source);

      final curl = await repository.readExerciseWiki(
        'Barbell_Curl',
        locale: 'en',
      );
      expect(curl, isNotNull);
      expect(curl!.exercise.summary.name.text, 'Barbell Curl');
      expect(curl.sourceName, 'Barbell Curl');
      expect(curl.sourceRef, contains('founden-bot/muscle-map'));
      expect(curl.reviewState, 'approved');
      expect(curl.claims, hasLength(3));
      expect(
        curl.claims.every(
          (claim) => claim.claim.evidenceGrade == EvidenceGrade.e4,
        ),
        isTrue,
      );
      expect(curl.claims[0].citations, hasLength(2));
      expect(curl.claims[2].indirectCitations, isNotEmpty);
      expect(curl.claims[2].indirectCitationNote, isNotNull);
      // E4 reference works are not D-23 evidence; direct citations are reference
      // works only for exercise claims.
      expect(
        curl.claims[0].citations.every(
          (citation) => citation.sourceKind == CitationSourceKind.referenceWork,
        ),
        isTrue,
      );

      final spanishCurl = await repository.readExerciseWiki(
        'Barbell_Curl',
        locale: 'es',
      );
      expect(spanishCurl!.exercise.summary.name.text, 'Curl con barra');
      expect(spanishCurl.claims.first.claim.text.locale, 'es');
      expect(spanishCurl.claims.first.claim.text.usedFallback, isFalse);

      final fallbackCurl = await repository.readExerciseWiki(
        'Barbell_Curl',
        locale: 'fr',
      );
      expect(fallbackCurl!.exercise.summary.name.text, 'Barbell Curl');
      expect(fallbackCurl.exercise.summary.name.usedFallback, isTrue);
      expect(fallbackCurl.claims.first.claim.text.usedFallback, isTrue);

      final groupEntries = <MuscleGroupWikiEntry>[];
      for (final group in catalog.muscleGroups) {
        final entry = await repository.readMuscleGroup(group.id, locale: 'en');
        expect(entry, isNotNull, reason: 'group ${group.id}');
        groupEntries.add(entry!);
      }
      expect(groupEntries, hasLength(24));
      expect(groupEntries.every((entry) => entry.claims.length == 2), isTrue);
      expect(
        groupEntries.any(
          (entry) => entry.claims.any(
            (claim) => claim.claim.evidenceGrade == EvidenceGrade.e3,
          ),
        ),
        isTrue,
      );
      final regionEntries = <MuscleRegionWikiEntry>[];
      for (final region in catalog.muscleRegions) {
        final entry = await repository.readMuscleRegion(
          region.id,
          locale: 'en',
        );
        expect(entry, isNotNull, reason: 'region ${region.id}');
        regionEntries.add(entry!);
      }
      expect(regionEntries, hasLength(63));
      expect(
        regionEntries.any(
          (entry) => entry.claims.any(
            (claim) => claim.claim.evidenceGrade == EvidenceGrade.e2,
          ),
        ),
        isTrue,
      );
      final achilles = regionEntries.firstWhere(
        (entry) => entry.id == 'achilles-tendon',
      );
      expect(achilles.tissueType, MuscleTissueType.tendon);
      expect(achilles.claims, hasLength(2));

      final terms = await repository.readTerms(locale: 'en');
      expect(terms, hasLength(120));
      final superset = await repository.readTerm('term.superset', locale: 'en');
      expect(superset!.label.text, 'Superset');
      expect(superset.claims.single.claim.evidenceGrade, EvidenceGrade.e4);
      final supersetEs = await repository.readTerm(
        'term.superset',
        locale: 'es',
      );
      expect(supersetEs!.label.text, 'Superserie');
      expect(supersetEs.claims.single.claim.text.locale, 'es');
    },
  );

  test(
    'real hotlink registry keeps only curated locale-aware aliases',
    () async {
      final repository = AssetExerciseWikiRepository(
        library: AssetExerciseDataSource(),
      );
      final en = await repository.readHotlinkAliases(locale: 'en');
      final es = await repository.readHotlinkAliases(locale: 'es');
      final fr = await repository.readHotlinkAliases(locale: 'fr');
      final esMx = await repository.readHotlinkAliases(locale: 'es-MX');

      expect(en, hasLength(170));
      expect(es, hasLength(189));
      expect(fr, hasLength(en.length));
      expect(fr.every((alias) => alias.usedFallback), isTrue);
      expect(esMx, hasLength(es.length));
      expect(esMx.every((alias) => !alias.usedFallback), isTrue);
      expect(esMx.every((alias) => alias.sourceLocale == 'es'), isTrue);

      for (final aliases in [en, es]) {
        expect(
          aliases.map((alias) => alias.normalizedAlias).toSet().length,
          aliases.length,
        );
        expect(
          aliases.any(
            (alias) => alias.targetKind == HotlinkTargetKind.wikiTerm,
          ),
          isTrue,
        );
        expect(
          aliases.any(
            (alias) => alias.targetKind == HotlinkTargetKind.muscleGroup,
          ),
          isTrue,
        );
        expect(
          aliases.any(
            (alias) => alias.targetKind == HotlinkTargetKind.muscleRegion,
          ),
          isTrue,
        );
      }
      expect(en.any((alias) => alias.normalizedAlias == 'superset'), isTrue);
      expect(es.any((alias) => alias.normalizedAlias == 'superserie'), isTrue);
      expect(en.any((alias) => alias.normalizedAlias == 'superserie'), isFalse);

      final excluded = <String>{
        'set',
        'reps',
        'rest',
        'load',
        'round',
        'tempo',
        'other',
        'cardio',
        'balance',
        'stretch',
        'stretching',
        'machine',
        'bench',
        'box',
        'wall',
        'floor',
        'bodyweight',
        'rings',
        'chains',
        'sled',
        'tire',
        'landmine',
        'skierg',
        'ski erg',
        'arms',
        'back',
        'legs',
        'thighs',
        'waist',
        'pecs',
        'biceps brachii',
        'gastrocnemius',
        'rectus abdominis',
        'spine',
        'stomach',
        'shoulder',
        'calf',
        'shin',
        'butt',
        'trap',
        'traps',
        'lat',
        'lats',
        'quad',
        'quads',
        'hams',
      };
      expect(
        en.map((alias) => alias.normalizedAlias).where(excluded.contains),
        isEmpty,
      );
      expect(
        es.map((alias) => alias.normalizedAlias).where(excluded.contains),
        isEmpty,
      );
    },
  );

  test(
    'real local search covers aliases, accents, filters, and no network',
    () async {
      final repository = AssetExerciseWikiRepository(
        library: AssetExerciseDataSource(),
      );

      final superset = await repository.search(
        const WikiSearchQuery(
          locale: 'en',
          searchText: 'superset',
          types: {WikiSearchResultType.term},
        ),
      );
      expect(superset.first.id, 'term.superset');

      final bicepsEn = await repository.search(
        const WikiSearchQuery(locale: 'en', searchText: 'biceps'),
      );
      final bicepsAccent = await repository.search(
        const WikiSearchQuery(locale: 'es', searchText: 'bíceps'),
      );
      expect(bicepsEn.any((result) => result.id == 'biceps'), isTrue);
      expect(
        bicepsEn.map((result) => '${result.type.name}:${result.id}').toSet(),
        bicepsAccent
            .map((result) => '${result.type.name}:${result.id}')
            .toSet(),
      );

      final equipment = await repository.search(
        const WikiSearchQuery(
          locale: 'en',
          searchText: 'prensa de piernas',
          types: {WikiSearchResultType.equipmentSubtype},
        ),
      );
      expect(equipment.first.id, 'leg_press_machine');

      final curl = await repository.search(
        const WikiSearchQuery(
          locale: 'en',
          searchText: 'curl con barra',
          types: {WikiSearchResultType.exercise},
        ),
      );
      expect(curl.any((result) => result.id == 'Barbell_Curl'), isTrue);

      final filtered = await repository.search(
        const WikiSearchQuery(
          locale: 'en',
          searchText: 'barbell curl',
          types: {WikiSearchResultType.exercise},
          classes: {ExerciseClass.isolation},
          bodyAreaIds: {'upper_body'},
          equipmentFamilyIds: {'free_weights'},
        ),
      );
      expect(filtered.map((result) => result.id), contains('Barbell_Curl'));
      expect(
        filtered.every(
          (result) => result.type == WikiSearchResultType.exercise,
        ),
        isTrue,
      );

      final none = await repository.search(
        const WikiSearchQuery(
          locale: 'en',
          searchText: 'barbell curl',
          types: {WikiSearchResultType.exercise},
          classes: {ExerciseClass.cardio},
        ),
      );
      expect(none, isEmpty);
    },
  );
}
