import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _validGrades = {'E1', 'E2', 'E3', 'E4'};
const _validClaimTypes = {
  'definition',
  'anatomy_function',
  'classification',
  'muscle_target',
  'technique',
  'equipment',
  'training_effect',
  'safety_consideration',
};
const _validSourceKinds = {
  'journal',
  'institutional_education',
  'reference_work',
};
const _validReviewStates = {
  'draft',
  'candidate',
  'reviewed',
  'approved',
  'deprecated',
};
const _requiredExerciseClaimTypes = {
  'classification',
  'technique',
  'muscle_target',
};
const _muscleMapCitationId = 'cite.reference_work.muscle_map_1_2_2';
const _freeExerciseDbCitationId =
    'cite.reference_work.free_exercise_db_a304abf';
const _muscleMapCommit = 'e88b959104a10209901834404c7e6160af413a3b';
const _freeExerciseDbCommit = 'a304abf2afcf2d2e89db658431f2a1ae52b5ebf1';
final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _spanishMarker = RegExp(
  r'\b(de|del|la|el|los|las|y|en|con|para|una|un|se|por|que|al|es|son|su|sus|no|lo|como|más|este|esta|estos|estas|entre|sobre|durante|también|cuando|donde)\b',
  caseSensitive: false,
);

Map<String, dynamic> _readJson(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path must exist');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

List<Map<String, dynamic>> _records(Map<String, dynamic> parent, String key) {
  return (parent[key] as List).cast<Map<String, dynamic>>();
}

bool _hasLocalized(dynamic value) {
  if (value is! Map) return false;
  bool ok(dynamic field) {
    if (field is String) return field.trim().isNotEmpty;
    if (field is List) {
      return field.isNotEmpty &&
          field.every((item) => item is String && item.trim().isNotEmpty);
    }
    return false;
  }

  return ok(value['en']) &&
      ok(value['es']) &&
      value.keys.toSet().length == 2 &&
      value.containsKey('en') &&
      value.containsKey('es');
}

void _forbidPlaceholder(String text, String context) {
  final patterns = <RegExp>[
    RegExp(r'\bTODO\b'),
    RegExp(r'\bTBD\b'),
    RegExp(r'lorem ipsum', caseSensitive: false),
    RegExp(r'placeholder', caseSensitive: false),
    RegExp(r'\bxxx\b', caseSensitive: false),
    RegExp(r'translation pending', caseSensitive: false),
    RegExp(r'por traducir', caseSensitive: false),
    RegExp(r'pendiente de traducci[oó]n', caseSensitive: false),
    RegExp(r'\[\[|\]\]|\{\{|\}\}'),
  ];
  for (final pattern in patterns) {
    expect(
      pattern.hasMatch(text),
      isFalse,
      reason: 'Placeholder marker ${pattern.pattern} found in $context',
    );
  }
}

void _expectLocalizedProse(dynamic value, String context) {
  expect(_hasLocalized(value), isTrue, reason: '$context needs EN/ES');
  final map = value as Map<String, dynamic>;
  final en = (map['en'] as String).trim();
  final es = (map['es'] as String).trim();
  expect(en.length, greaterThan(20), reason: '$context EN is too short');
  expect(es.length, greaterThan(20), reason: '$context ES is too short');
  expect(es, isNot(equals(en)), reason: '$context ES must be translated');
  expect(
    _spanishMarker.hasMatch(es),
    isTrue,
    reason: '$context ES lacks Spanish markers',
  );
  _forbidPlaceholder(en, '$context EN');
  _forbidPlaceholder(es, '$context ES');
}

List<String> _tokens(String text) {
  return RegExp(
    r"[a-z0-9']+",
  ).allMatches(text.toLowerCase()).map((match) => match.group(0)!).toList();
}

Set<String> _shingles(List<String> tokens, int size) {
  final result = <String>{};
  for (var i = 0; i + size <= tokens.length; i++) {
    result.add(tokens.sublist(i, i + size).join(' '));
  }
  return result;
}

void main() {
  late Map<String, dynamic> wikiData;
  late Map<String, dynamic> catalog;
  late Map<String, dynamic> howto;
  late Map<String, dynamic> muscleWiki;
  late List<Map<String, dynamic>> exercises;
  late List<Map<String, dynamic>> claims;
  late List<Map<String, dynamic>> citations;
  late List<Map<String, dynamic>> catalogRecords;
  late Map<String, Map<String, dynamic>> exerciseById;
  late Map<String, Map<String, dynamic>> claimById;
  late Map<String, Map<String, dynamic>> citationById;
  late Map<String, Map<String, dynamic>> catalogById;
  late Map<String, Map<String, dynamic>> howtoById;

  setUpAll(() {
    wikiData = _readJson('assets/data/exercise_wiki.json');
    catalog = _readJson('assets/data/exercise_catalog.json');
    howto = _readJson('assets/data/exercise_howto.json');
    muscleWiki = _readJson('assets/data/muscle_wiki.json');
    exercises = _records(wikiData, 'exercises');
    claims = _records(wikiData, 'claims');
    citations = _records(wikiData, 'citations');
    catalogRecords = _records(catalog, 'records');
    exerciseById = {
      for (final exercise in exercises)
        exercise['exercise_id'] as String: exercise,
    };
    claimById = {
      for (final claim in claims) claim['claim_id'] as String: claim,
    };
    citationById = {
      for (final citation in citations)
        citation['citation_id'] as String: citation,
    };
    catalogById = {
      for (final record in catalogRecords)
        record['exercise_id'] as String: record,
    };
    howtoById = {
      for (final entry in (howto['exercises'] as Map).entries)
        entry.key as String: entry.value as Map<String, dynamic>,
    };
  });

  test('dataset has 897 pinned exercises and exact catalog names', () {
    expect(wikiData['schema_version'], '1.0');
    expect(wikiData['task'], 'P1.12');
    expect(wikiData['feature'], 'F-017');
    expect(wikiData['status'], 'accepted');
    expect(wikiData['review_state'], 'approved');
    expect(wikiData['last_reviewed'], matches(_datePattern));
    expect(exercises.length, 897);
    expect(catalogRecords.length, 897);
    expect(
      exercises.map((e) => e['exercise_id'] as String).toSet().length,
      897,
    );
    expect(
      exercises.map((e) => e['exercise_id'] as String).toSet(),
      equals(catalogRecords.map((r) => r['exercise_id'] as String).toSet()),
    );
    expect(wikiData['scope']['exercises'], 897);
    expect(wikiData['counts']['exercise_count'], 897);

    for (final exercise in exercises) {
      final id = exercise['exercise_id'] as String;
      final record = catalogById[id]!;
      expect(exercise['localized_names'], equals(record['localized_names']));
      expect(exercise['source_name'], record['source']['source_name']);
      expect(exercise['source_ref'], record['source']['source_ref']);
      expect(exercise['exercise_class'], record['exercise_class']);
      expect(exercise['training_category'], record['training_category']);
      expect(exercise['movement_pattern'], record['movement_pattern']);
      expect(exercise['joint_action'], record['joint_action']);
      expect(
        exercise['primary_equipment_subtype_id'],
        record['primary_equipment_subtype_id'],
      );
      expect(
        exercise['primary_equipment_family_id'],
        record['primary_equipment_family_id'],
      );
      expect(exercise['primary_group_id'], record['primary_group_id']);
      expect(exercise['body_areas'], record['body_areas']);
      expect(
        exercise['equipment_variant_subtype_ids'],
        (record['equipment_variants'] as List)
            .cast<Map<String, dynamic>>()
            .map((variant) => variant['equipment_subtype_id'])
            .toList(),
      );

      final contributions = (record['muscle_contributions'] as List)
          .cast<Map<String, dynamic>>();
      expect(
        exercise['primary_muscle_region_ids'],
        contributions
            .where((c) => (c['contribution'] as num).toDouble() == 1.0)
            .map((c) => c['region_id'])
            .toList(),
      );
      expect(
        exercise['secondary_muscle_region_ids'],
        contributions
            .where((c) => (c['contribution'] as num).toDouble() < 1.0)
            .map((c) => c['region_id'])
            .toList(),
      );

      expect(exercise['summary_key'], record['summary_key']);
      expect(
        exercise['technique_summary_key'],
        record['technique_summary_key'],
      );
      expect(exercise['instruction_origin'], howtoById[id]!['steps_origin']);
      expect(
        exercise['instruction_step_count'],
        (howtoById[id]!['steps'] as List).length,
      );
      expect(exercise['review_state'], 'approved');
      expect(exercise['last_reviewed'], matches(_datePattern));
      expect(exercise.containsKey('evidence_grade'), isFalse);
    }

    expect(wikiData.containsKey('evidence_grade'), isFalse);
    expect(wikiData['localization']['required_locales'], ['en', 'es']);
    expect(wikiData['localization']['fallback'], 'en');
    expect(
      (wikiData['localization']['translation_method'] as String).toLowerCase(),
      contains('machine-assisted'),
    );
    expect(
      wikiData['localization']['disclosure'] as String,
      contains('native-speaker'),
    );
    final review = wikiData['review'] as Map<String, dynamic>;
    expect(review['status'], 'approved');
    expect(review.containsKey('pending_reviews'), isFalse);
    final caveats = (review['caveats'] as List).cast<String>().join(' ');
    expect(caveats, contains('Approver acceptance'));
    expect(caveats, contains('Exercise Scientist'));
    expect(caveats, contains('Design'));
    expect(caveats, contains('Spanish'));
  });

  test('all exercises have EN/ES prose and exactly three claim links', () {
    for (final exercise in exercises) {
      final id = exercise['exercise_id'] as String;
      _expectLocalizedProse(exercise['summary'], '$id summary');
      _expectLocalizedProse(
        exercise['technique_summary'],
        '$id technique summary',
      );
      final summary = exercise['summary'] as Map<String, dynamic>;
      final technique = exercise['technique_summary'] as Map<String, dynamic>;
      expect(
        (summary['en'] as String).length,
        greaterThan(120),
        reason: '$id summary EN too short',
      );
      expect(
        (technique['en'] as String).length,
        greaterThan(80),
        reason: '$id technique EN too short',
      );

      final claimIds = (exercise['claim_ids'] as List).cast<String>();
      expect(claimIds.length, 3, reason: '$id claim count');
      expect(claimIds.toSet().length, 3, reason: '$id duplicate claim ids');
      final claimsByType = <String, Map<String, dynamic>>{};
      for (final claimId in claimIds) {
        final claim = claimById[claimId];
        expect(claim, isNotNull, reason: '$id missing $claimId');
        expect(claim!['subject_kind'], 'exercise', reason: claimId);
        expect(claim['subject_id'], id, reason: claimId);
        claimsByType[claim['claim_type'] as String] = claim;
      }
      expect(claimsByType.keys.toSet(), _requiredExerciseClaimTypes);

      final classClaim = claimsByType['classification']!;
      final techniqueClaim = claimsByType['technique']!;
      final muscleClaim = claimsByType['muscle_target']!;
      expect(exercise['summary_claim_ids'], [
        classClaim['claim_id'],
        muscleClaim['claim_id'],
      ]);
      expect(exercise['technique_claim_ids'], [techniqueClaim['claim_id']]);
      final claimByType = exercise['claim_ids_by_type'] as Map;
      expect(claimByType['classification'], classClaim['claim_id']);
      expect(claimByType['technique'], techniqueClaim['claim_id']);
      expect(claimByType['muscle_target'], muscleClaim['claim_id']);

      expect(
        summary['en'],
        '${classClaim['claim_text']['en']} ${muscleClaim['claim_text']['en']}',
        reason: '$id EN summary must be backed by its claims',
      );
      expect(
        summary['es'],
        '${classClaim['claim_text']['es']} ${muscleClaim['claim_text']['es']}',
        reason: '$id ES summary must be backed by its claims',
      );
      expect(
        technique['en'],
        techniqueClaim['claim_text']['en'],
        reason: '$id EN technique summary must be its claim text',
      );
      expect(
        technique['es'],
        techniqueClaim['claim_text']['es'],
        reason: '$id ES technique summary must be its claim text',
      );

      final sourceLabel = exercise['instruction_origin'] == 'review-authored'
          ? 'review-authored steps'
          : 'source steps';
      expect(
        technique['en'] as String,
        contains(sourceLabel),
        reason: '$id technique must identify its step origin',
      );
      if (exercise['instruction_origin'] == 'review-authored') {
        expect(
          technique['es'] as String,
          contains('pasos redactados por revisión'),
          reason: '$id ES technique must identify its review-authored origin',
        );
        expect(
          (techniqueClaim['caveat'] as Map)['en'] as String,
          contains('exercise_howto.json'),
          reason: '$id review-authored caveat',
        );
      } else {
        expect(
          technique['es'] as String,
          contains('pasos de origen'),
          reason: '$id ES technique must identify its step origin',
        );
      }
    }
  });

  test('claims are unique, localized, typed, graded, and caveated', () {
    expect(claims.length, 2691);
    expect(claimById.length, 2691);
    final typesByExercise = <String, List<String>>{};
    for (final claim in claims) {
      final id = claim['claim_id'] as String;
      expect(claimById[id], same(claim));
      final subjectId = claim['subject_id'] as String;
      expect(claim['subject_kind'], 'exercise', reason: id);
      expect(exerciseById.containsKey(subjectId), isTrue, reason: id);
      expect(
        _validClaimTypes.contains(claim['claim_type']),
        isTrue,
        reason: id,
      );
      expect(
        _validGrades.contains(claim['evidence_grade']),
        isTrue,
        reason: id,
      );
      expect(
        _validReviewStates.contains(claim['review_state']),
        isTrue,
        reason: id,
      );
      expect(claim['last_reviewed'], matches(_datePattern), reason: id);
      _expectLocalizedProse(claim['claim_text'], '$id claim text');
      _expectLocalizedProse(claim['caveat'], '$id caveat');
      expect(claim['citation_ids'], isA<List>(), reason: id);
      expect(claim['indirect_citation_ids'], isA<List>(), reason: id);
      expect(
        (claim['claim_text_key'] as String).trim().isNotEmpty,
        isTrue,
        reason: '$id claim_text_key',
      );
      expect(
        (claim['caveat_key'] as String).trim().isNotEmpty,
        isTrue,
        reason: '$id caveat_key',
      );
      expect(
        (claim['basis'] as String).trim().isNotEmpty,
        isTrue,
        reason: '$id basis',
      );
      final direct = (claim['citation_ids'] as List).cast<String>();
      expect(direct, isNotEmpty, reason: '$id needs a direct reference');
      for (final citationId in direct) {
        expect(
          citationById.containsKey(citationId),
          isTrue,
          reason: '$id references missing $citationId',
        );
      }
      final indirect = (claim['indirect_citation_ids'] as List).cast<String>();
      for (final citationId in indirect) {
        expect(
          citationById.containsKey(citationId),
          isTrue,
          reason: '$id references missing indirect $citationId',
        );
      }
      if (indirect.isNotEmpty) {
        expect(claim['claim_type'], 'muscle_target', reason: id);
        expect(
          _hasLocalized(claim['indirect_citation_note']),
          isTrue,
          reason: '$id needs a localized indirect citation label',
        );
      } else {
        expect(
          claim.containsKey('indirect_citation_note'),
          isFalse,
          reason: '$id has an indirect note without indirect citations',
        );
      }
      typesByExercise
          .putIfAbsent(subjectId, () => <String>[])
          .add(claim['claim_type'] as String);
    }

    expect(typesByExercise.length, 897);
    for (final entry in typesByExercise.entries) {
      expect(entry.value.length, 3, reason: '${entry.key} claim count');
      expect(entry.value.toSet(), _requiredExerciseClaimTypes);
    }
  });

  test(
    'citation table reuses all 104 muscle records and adds 2 pinned reference works',
    () {
      expect(citations.length, 106);
      expect(citationById.length, 106);
      final sourceKinds = <String, int>{};
      for (final citation in citations) {
        final id = citation['citation_id'] as String;
        expect(citationById[id], same(citation));
        for (final field in [
          'title',
          'authors_or_org',
          'venue',
          'language',
          'review_state',
          'verification',
        ]) {
          expect(
            (citation[field] as String?)?.trim().isNotEmpty,
            isTrue,
            reason: '$id missing $field',
          );
        }
        expect(citation['year'], isA<int>(), reason: id);
        expect(
          _validSourceKinds.contains(citation['source_kind']),
          isTrue,
          reason: id,
        );
        expect(
          _validReviewStates.contains(citation['review_state']),
          isTrue,
          reason: id,
        );
        expect(citation['review_state'], 'reviewed', reason: id);
        expect(citation['last_verified'], matches(_datePattern), reason: id);
        _expectLocalizedProse(citation['takeaway'], '$id takeaway');
        final url = citation['url'] as String?;
        final identifier = citation['doi_or_pmid'] as String?;
        expect(
          (url != null && url.trim().isNotEmpty) ||
              (identifier != null && identifier.trim().isNotEmpty),
          isTrue,
          reason: '$id needs a URL or DOI/PMID',
        );
        if (url != null && url.trim().isNotEmpty) {
          expect(
            url,
            startsWith('https://'),
            reason: '$id URL should be HTTPS',
          );
        }
        sourceKinds[citation['source_kind'] as String] =
            (sourceKinds[citation['source_kind'] as String] ?? 0) + 1;
      }
      expect(sourceKinds, {
        'journal': 64,
        'institutional_education': 40,
        'reference_work': 2,
      });

      final muscleCitations = _records(muscleWiki, 'citations');
      expect(muscleCitations.length, 104);
      for (final original in muscleCitations) {
        final id = original['citation_id'] as String;
        final copied = citationById[id];
        expect(copied, isNotNull, reason: 'missing reused citation $id');
        for (final key in original.keys) {
          expect(
            copied![key],
            equals(original[key]),
            reason: 'reused citation $id altered $key',
          );
        }
        expect(copied!['origin'], 'muscle_wiki.json');
      }

      final muscleMap = citationById[_muscleMapCitationId]!;
      expect(muscleMap['source_kind'], 'reference_work');
      expect(muscleMap['url'] as String, contains(_muscleMapCommit));
      expect(muscleMap['license'] as String, contains('MIT'));
      final freeDb = citationById[_freeExerciseDbCitationId]!;
      expect(freeDb['source_kind'], 'reference_work');
      expect(freeDb['url'] as String, contains(_freeExerciseDbCommit));
      expect(freeDb['license'] as String, contains('Unlicense'));
    },
  );

  test(
    'D-23: no E1-E3 claim without journal + institutional sources; all E4 caveated',
    () {
      var e1e3 = 0;
      for (final claim in claims) {
        final id = claim['claim_id'] as String;
        final grade = claim['evidence_grade'] as String;
        final direct = (claim['citation_ids'] as List).cast<String>();
        final directKinds = direct
            .map(
              (citationId) =>
                  citationById[citationId]!['source_kind'] as String,
            )
            .toSet();
        final indirect = (claim['indirect_citation_ids'] as List)
            .cast<String>();
        final indirectKinds = indirect
            .map(
              (citationId) =>
                  citationById[citationId]!['source_kind'] as String,
            )
            .toSet();
        if (grade == 'E4') {
          expect(_hasLocalized(claim['caveat']), isTrue, reason: id);
          expect(directKinds, {
            'reference_work',
          }, reason: '$id E4 direct kinds');
          expect(
            indirectKinds.difference({'journal', 'institutional_education'}),
            isEmpty,
            reason:
                '$id E4 indirect citations must be labelled journal/ institutional context',
          );
        } else {
          e1e3++;
          expect(directKinds.contains('journal'), isTrue, reason: id);
          expect(
            directKinds.contains('institutional_education'),
            isTrue,
            reason: id,
          );
          expect(direct, isNotEmpty, reason: id);
        }
      }
      expect(e1e3, 0, reason: 'this accepted dataset creates no E1-E3 claims');
      expect(claims.every((claim) => claim['evidence_grade'] == 'E4'), isTrue);
      expect(wikiData['counts']['e1_e3_claim_count'], 0);
    },
  );

  test('technique summaries do not copy long instruction passages', () {
    for (final exercise in exercises) {
      final id = exercise['exercise_id'] as String;
      final steps = (howtoById[id]!['steps'] as List).cast<String>();
      final instructionShingles = <String>{};
      for (final step in steps) {
        instructionShingles.addAll(_shingles(_tokens(step), 8));
      }
      final technique =
          (exercise['technique_summary'] as Map<String, dynamic>)['en']
              as String;
      final techniqueShingles = _shingles(_tokens(technique), 8);
      expect(
        techniqueShingles.intersection(instructionShingles),
        isEmpty,
        reason: '$id technique summary copies an 8-word source span',
      );
    }
  });

  test(
    'summary counts, citation usage, and review states are internally consistent',
    () {
      Map<String, int> tally(Iterable<String> values) {
        final result = <String, int>{};
        for (final value in values) {
          result[value] = (result[value] ?? 0) + 1;
        }
        return result;
      }

      final claimTypes = <String, int>{};
      final claimGrades = <String, int>{};
      final claimReviewStates = <String, int>{};
      for (final claim in claims) {
        final type = claim['claim_type'] as String;
        final grade = claim['evidence_grade'] as String;
        final state = claim['review_state'] as String;
        claimTypes[type] = (claimTypes[type] ?? 0) + 1;
        claimGrades[grade] = (claimGrades[grade] ?? 0) + 1;
        claimReviewStates[state] = (claimReviewStates[state] ?? 0) + 1;
      }
      final citationKinds = tally(
        citations.map((citation) => citation['source_kind'] as String),
      );
      final citationOrigins = tally(
        citations.map((citation) => citation['origin'] as String),
      );
      final exerciseStates = tally(
        exercises.map((exercise) => exercise['review_state'] as String),
      );
      final instructionOrigins = tally(
        exercises.map((exercise) => exercise['instruction_origin'] as String),
      );
      final counts = wikiData['counts'] as Map<String, dynamic>;
      expect(counts['exercise_count'], exercises.length);
      expect(counts['claim_count'], claims.length);
      expect(counts['citation_count'], citations.length);
      expect(counts['claim_type_counts'], claimTypes);
      expect(counts['claim_grade_counts'], claimGrades);
      expect(counts['claim_review_state_counts'], claimReviewStates);
      expect(counts['citation_source_kind_counts'], citationKinds);
      expect(counts['citation_origin_counts'], citationOrigins);
      expect(counts['exercise_review_state_counts'], exerciseStates);
      expect(counts['instruction_origin_counts'], instructionOrigins);
      expect(counts['summaries_with_en_es'], 897);
      expect(counts['technique_summaries_with_en_es'], 897);
      expect(counts['exercises_with_all_three_claims'], 897);
      expect(counts['e1_e3_claim_count'], 0);
      expect(counts['e4_claims_with_caveat'], 2691);
      expect(counts['claims_with_direct_citation'], 2691);
      expect(counts['claims_with_indirect_citation'], 897);
      expect(counts['claims_without_citation'], 0);
      expect(counts['muscle_wiki_citations_reused'], 104);
      expect(counts['new_reference_work_citations'], 2);
      expect(counts['muscle_wiki_only_citation_count'], 4);
      expect(claimTypes, {
        'classification': 897,
        'technique': 897,
        'muscle_target': 897,
      });
      expect(claimGrades, {'E4': 2691});
      expect(claimReviewStates, {'approved': 2691});
      expect(citationKinds, {
        'journal': 64,
        'institutional_education': 40,
        'reference_work': 2,
      });
      expect(citationOrigins, {
        'muscle_wiki.json': 104,
        'exercise_wiki.json': 2,
      });
      expect(exerciseStates, {'approved': 897});
      expect(instructionOrigins, {
        'free-exercise-db': 895,
        'review-authored': 2,
      });
      expect(wikiData['review']['claim_review_states'], claimReviewStates);
      expect(wikiData['review']['exercise_review_states'], exerciseStates);
      expect(wikiData['review']['citation_review_states'], {'reviewed': 106});
      expect(wikiData['review']['status'], 'approved');
      expect(wikiData['review_state'], 'approved');
      expect(wikiData['status'], 'accepted');

      final usage = wikiData['citation_usage'] as Map<String, dynamic>;
      final direct = (usage['direct_citation_ids'] as List)
          .cast<String>()
          .toSet();
      final indirect = (usage['indirect_citation_ids'] as List)
          .cast<String>()
          .toSet();
      final onlyMuscle = (usage['muscle_wiki_only_citation_ids'] as List)
          .cast<String>()
          .toSet();
      expect(direct, {_muscleMapCitationId, _freeExerciseDbCitationId});
      expect(indirect.length, 100);
      expect(onlyMuscle, {
        'cite.journal.intercostals',
        'cite.journal.it_band',
        'cite.statpearls.iliotibial_band',
        'cite.statpearls.achilles',
      });
      expect(
        direct.union(indirect).union(onlyMuscle),
        citationById.keys.toSet(),
        reason:
            'every citation must be direct, indirect, or documented muscle-only',
      );
      expect(direct.intersection(indirect), isEmpty);

      final gaps = wikiData['unresolved_gaps'] as Map<String, dynamic>;
      for (final key in [
        'terms_and_hotlinks',
        'ui_integration',
        'schema_and_seeding',
        'human_review',
        'technique_paraphrase',
        'translation',
        'evidence_grades',
        'citations',
        'source_quality',
      ]) {
        expect(
          (gaps[key] as String?)?.trim().isNotEmpty,
          isTrue,
          reason: 'unresolved_gaps missing $key',
        );
      }
      expect((gaps['unassociated_regions'] as List).cast<String>().toSet(), {
        'achilles-tendon',
        'iliotibial-band',
        'intercostals',
      });
      expect(
        (wikiData['sources']['reference_status'] as String),
        contains('not peer-reviewed'),
      );
    },
  );
}
