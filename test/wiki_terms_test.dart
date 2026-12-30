import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _requiredTermIds = <String>{
  'term.workout_block',
  'term.straight_set',
  'term.superset',
  'term.circuit',
  'term.round',
  'term.set',
  'term.reps',
  'term.load',
  'term.rpe',
  'term.rest',
  'term.tempo',
  'term.range_of_motion',
  'term.exercise_class',
  'term.training_category',
  'term.movement_pattern',
  'term.joint_action',
  'term.class.compound',
  'term.class.isolation',
  'term.class.cardio',
  'term.class.mobility',
  'term.class.balance',
  'term.category.strength',
  'term.category.stretching',
  'term.category.plyometrics',
  'term.category.cardio',
  'term.category.powerlifting',
  'term.category.strongman',
  'term.category.olympic_weightlifting',
  'term.pattern.squat',
  'term.pattern.lunge',
  'term.pattern.hinge',
  'term.pattern.horizontal_push',
  'term.pattern.vertical_push',
  'term.pattern.horizontal_pull',
  'term.pattern.vertical_pull',
  'term.pattern.carry',
  'term.pattern.rotation',
  'term.pattern.anti_rotation',
  'term.pattern.anti_extension',
  'term.pattern.anti_lateral_flexion',
  'term.pattern.locomotion',
  'term.pattern.jump',
  'term.pattern.throw',
  'term.pattern.stretch',
  'term.pattern.balance',
  'term.pattern.joint_action',
  'term.pattern.other',
};

const _validTermTypes = <String>{
  'workout_structure',
  'workout_variable',
  'classification_concept',
  'exercise_class',
  'training_category',
  'movement_pattern',
  'equipment_family',
  'equipment_subtype',
};
const _validReviewStates = {
  'draft',
  'candidate',
  'reviewed',
  'approved',
  'deprecated',
};
const _validTargetKinds = {'wiki_term', 'muscle_group', 'muscle_region'};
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

// Deliberately independent of the dataset's documented denylist.  These
// surfaces stay search-only even when they resolve to one target.
const _genericSearchOnlySurfacesEn = <String>{
  'ab',
  'abs',
  'arms',
  'back',
  'band',
  'bands',
  'bar',
  'bench',
  'body weight',
  'bodyweight',
  'box',
  'butt',
  'cable',
  'calf',
  'chains',
  'chest',
  'core',
  'delts',
  'floor',
  'grip',
  'hams',
  'lat',
  'lats',
  'legs',
  'load',
  'machine',
  'other',
  'pecs',
  'quad',
  'quads',
  'rep',
  'reps',
  'rest',
  'rings',
  'round',
  'set',
  'sets',
  'shin',
  'shoulder',
  'shoulders',
  'sled',
  'spine',
  'stomach',
  'stretch',
  'stretching',
  'tempo',
  'thighs',
  'tire',
  'trap',
  'traps',
  'waist',
  'wall',
  'weight',
  'weights',
  'cardio',
  'balance',
  'landmine',
  'skierg',
  'ski erg',
};
const _genericSearchOnlySurfacesEs = <String>{
  'abdominal',
  'abdominales',
  'abdomen',
  'agarre',
  'anillas',
  'banco',
  'banda',
  'bandas',
  'barra',
  'brazos',
  'cable',
  'cadenas',
  'cajon',
  'carga',
  'cintura',
  'columna',
  'columna vertebral',
  'descanso',
  'dorsal',
  'dorsales',
  'equilibrio',
  'espalda',
  'espinilla',
  'estomago',
  'estiramiento',
  'gemelo',
  'gemelos',
  'hombro',
  'hombros',
  'lat',
  'lats',
  'llanta',
  'llantas',
  'maquina',
  'muslo',
  'muslos',
  'neumatico',
  'neumaticos',
  'otro',
  'pared',
  'paredes',
  'peso',
  'peso corporal',
  'piernas',
  'plato',
  'rep',
  'reps',
  'repeticion',
  'repeticiones',
  'ronda',
  'rondas',
  'serie',
  'series',
  'suelo',
  'tempo',
  'trapecio',
  'trapecios',
  'trasero',
  'trineo',
  'trineos',
  'cardio',
  'skierg',
};

const _brandOrSourceHotlinkExclusions = <String>{'skierg', 'ski erg'};

final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _normalizedAliasPattern = RegExp(r'^[a-z0-9]+(?: [a-z0-9]+)*$');
final _spanishMarker = RegExp(
  r'\b(de|del|la|el|los|las|y|en|con|para|una|un|se|por|que|al|es|son|su|sus|no|lo|como|más|este|esta|estos|estas|entre|sobre|durante|también|cuando|donde)\b',
  caseSensitive: false,
);
final _medicalClaimMarker = RegExp(
  r'\b(diagnos\w*|treatment\w*|treat\w*|cure\w*|prescri\w*|rehabilitat\w*|therap\w*|medical\w*|clinical\w*|injury|injuries|pain|disease\w*|diagnóstic\w*|tratamiento\w*|curar|curación|prescripción\w*|rehabilitación\w*|terapia\w*|médic\w*|clínic\w*|lesión|lesiones|dolor|enfermedad\w*)\b',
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

Map<String, dynamic> _map(dynamic value) {
  return value as Map<String, dynamic>;
}

List<dynamic> _list(dynamic value) {
  return value as List<dynamic>;
}

bool _hasLocalized(dynamic value) {
  if (value is! Map) return false;
  final map = value.cast<String, dynamic>();
  if (map.keys.toSet().length != 2 ||
      !map.containsKey('en') ||
      !map.containsKey('es')) {
    return false;
  }
  for (final locale in ['en', 'es']) {
    final text = map[locale];
    if (text is! String || text.trim().isEmpty) return false;
  }
  return true;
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

void _expectLocalizedText(dynamic value, String context, {int minLength = 1}) {
  expect(_hasLocalized(value), isTrue, reason: '$context needs EN/ES');
  final map = value as Map<String, dynamic>;
  final en = (map['en'] as String).trim();
  final es = (map['es'] as String).trim();
  expect(en.length, greaterThanOrEqualTo(minLength), reason: '$context EN');
  expect(es.length, greaterThanOrEqualTo(minLength), reason: '$context ES');
  _forbidPlaceholder(en, '$context EN');
  _forbidPlaceholder(es, '$context ES');
}

void _expectProse(dynamic value, String context) {
  _expectLocalizedText(value, context, minLength: 20);
  final map = value as Map<String, dynamic>;
  final en = (map['en'] as String).trim();
  final es = (map['es'] as String).trim();
  expect(es, isNot(equals(en)), reason: '$context ES must be translated');
  expect(
    _spanishMarker.hasMatch(es),
    isTrue,
    reason: '$context ES lacks Spanish markers',
  );
}

String _normalizeAlias(String text) {
  var value = text.toLowerCase();
  const replacements = {
    'á': 'a',
    'à': 'a',
    'ä': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ë': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'ï': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ö': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'ü': 'u',
    'û': 'u',
    'ñ': 'n',
    'ç': 'c',
  };
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final char = String.fromCharCode(rune);
    buffer.write(replacements[char] ?? char);
  }
  value = buffer.toString();
  value = value.replaceAll(RegExp(r'[^a-z0-9]+'), ' ');
  return value.trim().replaceAll(RegExp(r'\s+'), ' ');
}

String _targetKey(dynamic target) {
  final map = _map(target);
  return '${map['target_kind']}:${map['target_id']}';
}

Set<String> _targetKeys(Map<String, dynamic> alias) {
  return _list(alias['targets']).map(_targetKey).toSet();
}

Map<String, int> _tally(Iterable<String> values) {
  final result = <String, int>{};
  for (final value in values) {
    result[value] = (result[value] ?? 0) + 1;
  }
  return result;
}

Map<String, int> _sortedCounts(Map<String, int> counts) {
  final keys = counts.keys.toList()..sort();
  return {for (final key in keys) key: counts[key]!};
}

void _walkStrings(
  dynamic value,
  String path,
  void Function(String, String) visit,
) {
  if (value is Map) {
    for (final entry in value.entries) {
      _walkStrings(entry.value, '$path.${entry.key}', visit);
    }
  } else if (value is List) {
    for (var index = 0; index < value.length; index++) {
      _walkStrings(value[index], '$path[$index]', visit);
    }
  } else if (value is String) {
    visit(path, value);
  }
}

Map<String, dynamic> _emptyTarget(String kind, String id) {
  return {'target_kind': kind, 'target_id': id};
}

void main() {
  late Map<String, dynamic> wikiData;
  late Map<String, dynamic> catalog;
  late Map<String, dynamic> muscleWiki;
  late List<Map<String, dynamic>> terms;
  late List<Map<String, dynamic>> claims;
  late List<Map<String, dynamic>> citations;
  late List<Map<String, dynamic>> aliases;
  late List<Map<String, dynamic>> catalogRecords;
  late List<Map<String, dynamic>> muscleAliases;
  late Map<String, Map<String, dynamic>> termById;
  late Map<String, Map<String, dynamic>> claimById;
  late Map<String, Map<String, dynamic>> aliasByLocaleNormalized;
  late Set<String> termIds;
  late Set<String> groupIds;
  late Set<String> regionIds;
  late Set<String> exerciseIds;
  late Set<String> familyIds;
  late Map<String, String> subtypeFamily;
  late Map<String, Set<String>> muscleAliasTargets;

  setUpAll(() {
    wikiData = _readJson('assets/data/wiki_terms.json');
    catalog = _readJson('assets/data/exercise_catalog.json');
    muscleWiki = _readJson('assets/data/muscle_wiki.json');

    terms = _records(wikiData, 'terms');
    claims = _records(wikiData, 'claims');
    citations = _records(wikiData, 'citations');
    aliases = _records(wikiData, 'aliases');
    catalogRecords = _records(catalog, 'records');
    muscleAliases = _records(muscleWiki, 'aliases');

    termById = {for (final term in terms) term['term_id'] as String: term};
    claimById = {
      for (final claim in claims) claim['claim_id'] as String: claim,
    };
    aliasByLocaleNormalized = {
      for (final alias in aliases)
        '${alias['locale']}|${alias['normalized_alias']}': alias,
    };
    termIds = termById.keys.toSet();
    groupIds = _records(
      muscleWiki,
      'groups',
    ).map((group) => group['id'] as String).toSet();
    regionIds = _records(
      muscleWiki,
      'regions',
    ).map((region) => region['id'] as String).toSet();
    exerciseIds = catalogRecords
        .map((record) => record['exercise_id'] as String)
        .toSet();

    final equipment = _map(catalog['equipment']);
    familyIds = _records(
      equipment,
      'families',
    ).map((family) => family['family_id'] as String).toSet();
    subtypeFamily = {
      for (final subtype in _records(equipment, 'subtypes'))
        subtype['equipment_subtype_id'] as String:
            subtype['equipment_family_id'] as String,
    };

    muscleAliasTargets = {
      for (final alias in muscleAliases)
        alias['alias'] as String: _list(alias['canonical_targets'])
            .cast<String>()
            .map((target) {
              final parts = target.split(':');
              final kind = parts.first == 'group'
                  ? 'muscle_group'
                  : 'muscle_region';
              return '$kind:${parts.sublist(1).join(':')}';
            })
            .toSet(),
    };
  });

  test('dataset metadata and term IDs are stable and collision-free', () {
    expect(wikiData['schema_version'], '1.0');
    expect(wikiData['dataset_id'], 'zen-monkey-wiki-terms');
    expect(wikiData['feature'], 'F-017');
    expect(wikiData['task'], 'P1.12');
    expect(wikiData['status'], 'accepted');
    expect(wikiData['review_state'], 'approved');
    expect(wikiData['last_reviewed'], matches(_datePattern));
    expect(wikiData['prepared'], matches(_datePattern));

    expect(terms.length, 120);
    expect(termIds.length, terms.length);
    final actualGlossary = termIds
        .where((id) => !id.startsWith('term.equipment.'))
        .toSet();
    expect(actualGlossary, _requiredTermIds);
    expect(actualGlossary.length, 47);

    for (final id in termIds) {
      expect(id, startsWith('term.'));
      expect(
        exerciseIds.contains(id),
        isFalse,
        reason: 'term ID collides with an exercise ID: $id',
      );
      expect(
        groupIds.contains(id),
        isFalse,
        reason: 'term ID collides with a muscle group ID: $id',
      );
      expect(
        regionIds.contains(id),
        isFalse,
        reason: 'term ID collides with a muscle region ID: $id',
      );
      expect(
        _records(
          catalog['equipment'],
          'families',
        ).any((family) => family['family_id'] == id),
        isFalse,
        reason: 'term ID collides with an equipment family ID: $id',
      );
      expect(
        subtypeFamily.containsKey(id),
        isFalse,
        reason: 'term ID collides with an equipment subtype ID: $id',
      );
    }

    expect(
      wikiData['scope']['term_count'],
      terms.length,
      reason: 'scope term count must match',
    );
    expect(wikiData['scope']['equipment_family_terms'], 7);
    expect(wikiData['scope']['equipment_subtype_terms'], 66);
  });

  test('all 7 equipment families and 66 equipment subtypes are covered', () {
    final equipment = _map(catalog['equipment']);
    final families = _records(equipment, 'families');
    final subtypes = _records(equipment, 'subtypes');
    expect(families.length, 7);
    expect(subtypes.length, 66);

    final equipmentTerms = terms
        .where((term) => (term['term_type'] as String).startsWith('equipment_'))
        .toList();
    expect(equipmentTerms.length, 73);
    expect(
      equipmentTerms
          .where((term) => term['term_type'] == 'equipment_family')
          .length,
      7,
    );
    expect(
      equipmentTerms
          .where((term) => term['term_type'] == 'equipment_subtype')
          .length,
      66,
    );

    for (final family in families) {
      final id = family['family_id'] as String;
      final term = termById['term.equipment.$id'];
      expect(term, isNotNull, reason: 'missing equipment family $id');
      expect(term!['term_type'], 'equipment_family');
      expect(term['equipment_family_id'], id);
      expect(term['label']['en'], family['display_name_en']);
      expect(term.containsKey('equipment_subtype_id'), isFalse);
    }

    for (final subtype in subtypes) {
      final id = subtype['equipment_subtype_id'] as String;
      final familyId = subtype['equipment_family_id'] as String;
      expect(id, isNot(anyOf('machine', 'free_weights')));
      expect(familyIds.contains(familyId), isTrue);
      expect(subtypeFamily[id], familyId);
      final term = termById['term.equipment.$id'];
      expect(term, isNotNull, reason: 'missing equipment subtype $id');
      expect(term!['term_type'], 'equipment_subtype');
      expect(term['equipment_subtype_id'], id);
      expect(term['equipment_family_id'], familyId);
      expect(term['related_term_ids'], contains('term.equipment.$familyId'));
    }

    final coverage = _map(wikiData['equipment_coverage']);
    expect(coverage['family_count'], 7);
    expect(coverage['subtype_count'], 66);
    expect(
      _list(coverage['families_covered']).cast<String>().toSet(),
      familyIds,
    );
    expect(
      _list(coverage['subtypes_covered']).cast<String>().toSet(),
      subtypeFamily.keys.toSet(),
    );

    final usedSubtypes = <String>{};
    for (final record in catalogRecords) {
      final primary = record['primary_equipment_subtype_id'] as String;
      expect(
        termById.containsKey('term.equipment.$primary'),
        isTrue,
        reason: '${record['exercise_id']} primary subtype $primary is missing',
      );
      for (final variant in _list(record['equipment_variants'])) {
        final subtypeId = _map(variant)['equipment_subtype_id'] as String;
        usedSubtypes.add(subtypeId);
        expect(
          termById.containsKey('term.equipment.$subtypeId'),
          isTrue,
          reason: '${record['exercise_id']} variant $subtypeId is missing',
        );
      }
    }
    final unused =
        subtypeFamily.keys.where((id) => !usedSubtypes.contains(id)).toList()
          ..sort();
    final reportedUnused = _list(
      coverage['subtypes_without_catalog_variant_usage'],
    ).cast<String>().toList()..sort();
    expect(reportedUnused, unused);
    expect(
      coverage['subtypes_with_catalog_variant_usage'],
      usedSubtypes.length,
    );
    expect(usedSubtypes.length, 52);
    expect(unused.length, 14);
    expect(
      _list(
        coverage['families_with_catalog_variant_usage'],
      ).cast<String>().toSet(),
      familyIds,
    );
    expect(coverage['subtypes_with_catalog_primary_usage'], 52);
  });

  test(
    'term labels, summaries, related links, and review metadata are complete',
    () {
      expect(
        terms.map((term) => term['term_type'] as String).toSet(),
        _validTermTypes,
      );
      final labelKeys = <String>{};
      final summaryKeys = <String>{};

      for (final term in terms) {
        final id = term['term_id'] as String;
        final slug = id.replaceFirst('term.', '');
        expect(_hasLocalized(term['label']), isTrue, reason: '$id label');
        _expectLocalizedText(term['label'], '$id label');
        _expectProse(term['summary'], '$id summary');
        expect(term['label_key'], 'wiki.term.$slug.label');
        expect(term['summary_key'], 'wiki.term.$slug.summary');
        expect(labelKeys.add(term['label_key'] as String), isTrue);
        expect(summaryKeys.add(term['summary_key'] as String), isTrue);

        final related = _list(term['related_term_ids']).cast<String>().toList();
        expect(related, isNotEmpty, reason: '$id related terms');
        expect(
          related.toSet().length,
          related.length,
          reason: '$id related duplicates',
        );
        expect(related.contains(id), isFalse, reason: '$id relates to itself');
        for (final relatedId in related) {
          expect(
            termIds.contains(relatedId),
            isTrue,
            reason: '$id -> $relatedId',
          );
        }

        final claimIds = _list(term['claim_ids']).cast<String>().toList();
        expect(claimIds, hasLength(1), reason: '$id claim link');
        final refs = _list(term['definition_source_refs']).cast<String>();
        expect(refs, isNotEmpty, reason: '$id source refs');
        for (final ref in refs) {
          expect(ref, isNotEmpty);
          expect(ref.startsWith('docs/') || ref.startsWith('assets/'), isTrue);
          expect(ref.contains('http'), isFalse);
        }
        expect(_validReviewStates.contains(term['review_state']), isTrue);
        expect(term['review_state'], 'approved');
        expect(term['last_reviewed'], matches(_datePattern));
        expect(term.containsKey('evidence_grade'), isFalse);
      }

      final sortOrders = terms.map((term) => term['sort_order'] as int).toList()
        ..sort();
      expect(sortOrders.length, terms.length);
      for (var index = 0; index < sortOrders.length; index++) {
        expect(sortOrders[index], index + 1);
      }
    },
  );

  test('claims are E4 project definitions with no medical claims', () {
    expect(wikiData['citations'], isEmpty);
    expect(citations, isEmpty);
    expect(claims.length, 120);
    expect(claimById.length, claims.length);
    expect(
      claims.map((claim) => claim['claim_id']).toSet().length,
      claims.length,
    );

    final claimTextKeys = <String>{};
    for (final term in terms) {
      final id = term['term_id'] as String;
      final claimIds = _list(term['claim_ids']).cast<String>().toList();
      final claim = claimById[claimIds.single];
      expect(claim, isNotNull, reason: 'missing claim for $id');

      final expectedKind = switch (term['term_type']) {
        'equipment_family' => 'equipment_family',
        'equipment_subtype' => 'equipment_subtype',
        'workout_structure' => 'workout_structure',
        _ => 'glossary_term',
      };
      expect(claim!['subject_kind'], expectedKind, reason: id);
      if (expectedKind == 'equipment_family') {
        expect(familyIds.contains(claim['subject_id']), isTrue);
      } else if (expectedKind == 'equipment_subtype') {
        expect(subtypeFamily.containsKey(claim['subject_id']), isTrue);
      } else {
        expect(claim['subject_id'], id);
      }

      expect(_validClaimTypes.contains(claim['claim_type']), isTrue);
      expect(claim['claim_type'], 'definition', reason: '$id claim type');
      expect(claim['evidence_grade'], 'E4', reason: '$id grade');
      expect(claim['review_state'], 'approved', reason: '$id review');
      expect(claim['last_reviewed'], matches(_datePattern));
      expect(_list(claim['citation_ids']), isEmpty, reason: '$id citations');
      expect(claim['basis'], isA<String>());
      expect((claim['basis'] as String).trim(), isNotEmpty);
      expect(_list(claim['source_refs']), isNotEmpty);
      _expectLocalizedText(claim['claim_text'], '$id claim text');
      _expectProse(claim['caveat'], '$id caveat');
      expect(
        claim['claim_text'],
        equals(term['summary']),
        reason: '$id summary/claim',
      );
      expect(claimTextKeys.add(claim['claim_text_key'] as String), isTrue);
      expect(claim['claim_text_key'], isA<String>());
      expect(claim['caveat_key'], 'wiki.term.caveat.project_definition');

      expect(
        _medicalClaimMarker.hasMatch(
          '${_map(claim['claim_text'])['en']} ${_map(claim['claim_text'])['es']} '
          '${_map(claim['caveat'])['en']} ${_map(claim['caveat'])['es']} '
          '${_map(term['summary'])['en']} ${_map(term['summary'])['es']}',
        ),
        isFalse,
        reason: '$id contains medical-claim wording',
      );
    }

    for (final claim in claims) {
      expect(claim['claim_type'], isNot('training_effect'));
      expect(claim['claim_type'], isNot('safety_consideration'));
    }

    final counts = _map(wikiData['counts']);
    expect(counts['e1_e3_claim_count'], 0);
    expect(counts['e4_claim_count'], 120);
    expect(counts['citation_count'], 0);
    expect(_map(wikiData['evidence'])['e1_e3_claim_count'], 0);
    expect(_map(wikiData['evidence'])['citation_count'], 0);
  });

  test('alias registry is normalized, unique, and locale-aware', () {
    expect(aliases.length, 938);
    expect(
      aliases.map((alias) => alias['alias_id']).toSet().length,
      aliases.length,
    );
    expect(aliasByLocaleNormalized.length, aliases.length);

    final sortOrders = <int>[];
    for (final alias in aliases) {
      final locale = alias['locale'] as String;
      final normalized = alias['normalized_alias'] as String;
      final surface = alias['alias'] as String;
      expect(locale, anyOf('en', 'es'));
      expect(surface.trim(), isNotEmpty);
      expect(normalized, _normalizeAlias(surface));
      expect(normalized, matches(_normalizedAliasPattern));
      expect(
        alias['alias_id'],
        'alias.$locale.${normalized.replaceAll(' ', '_')}',
      );
      _forbidPlaceholder(surface, '${alias['alias_id']} alias');

      final targets = _list(alias['targets']);
      expect(targets, isNotEmpty);
      for (final target in targets) {
        final map = _map(target);
        expect(_validTargetKinds.contains(map['target_kind']), isTrue);
        final targetId = map['target_id'] as String;
        if (map['target_kind'] == 'wiki_term') {
          expect(
            termIds.contains(targetId),
            isTrue,
            reason: '$surface -> $targetId',
          );
        } else if (map['target_kind'] == 'muscle_group') {
          expect(
            groupIds.contains(targetId),
            isTrue,
            reason: '$surface -> $targetId',
          );
        } else {
          expect(
            regionIds.contains(targetId),
            isTrue,
            reason: '$surface -> $targetId',
          );
        }
      }

      expect(_list(alias['sources']), isNotEmpty);
      expect(alias['sources'], isA<List>());
      expect(alias['source_aliases'], isA<List>());
      expect(alias['hotlink_enabled'], isA<bool>());
      expect(alias['search_only'], isA<bool>());
      expect(alias['search_only'], !(alias['hotlink_enabled'] as bool));
      if (targets.length > 1) {
        expect(
          alias['hotlink_enabled'],
          isFalse,
          reason: '$surface multi-target',
        );
        expect(alias['search_only'], isTrue, reason: '$surface multi-target');
      }
      sortOrders.add(alias['sort_order'] as int);
    }

    sortOrders.sort();
    for (var index = 0; index < sortOrders.length; index++) {
      expect(sortOrders[index], index + 1);
    }

    // Every term label is a searchable alias surface for its term.
    for (final term in terms) {
      for (final locale in ['en', 'es']) {
        final label = _map(term['label'])[locale] as String;
        final alias =
            aliasByLocaleNormalized['$locale|${_normalizeAlias(label)}'];
        expect(
          alias,
          isNotNull,
          reason:
              '${term['term_id']} $locale label missing from alias registry',
        );
        expect(
          _targetKeys(alias!).contains('wiki_term:${term['term_id']}'),
          isTrue,
          reason: '${term['term_id']} $locale label targets',
        );
      }
    }
  });

  test(
    'muscle alias candidates keep canonical targets and Spanish aliases',
    () {
      var spanishCovered = 0;
      var muscleHotlinks = 0;
      for (final source in muscleAliases) {
        final sourceAlias = source['alias'] as String;
        final expectedTargets = muscleAliasTargets[sourceAlias]!;
        final rows = aliases
            .where(
              (alias) => _list(
                alias['source_aliases'],
              ).cast<String>().contains(sourceAlias),
            )
            .toList();
        expect(rows, isNotEmpty, reason: 'missing muscle alias $sourceAlias');
        final enRows = rows.where((alias) => alias['locale'] == 'en').toList();
        final esRows = rows.where((alias) => alias['locale'] == 'es').toList();
        expect(
          enRows,
          isNotEmpty,
          reason: 'missing EN muscle alias $sourceAlias',
        );
        expect(
          esRows,
          isNotEmpty,
          reason: 'missing ES muscle alias $sourceAlias',
        );
        spanishCovered++;

        for (final row in rows) {
          expect(
            _targetKeys(row),
            expectedTargets,
            reason: 'muscle alias $sourceAlias changed targets',
          );
          if (row['hotlink_enabled'] == true) {
            muscleHotlinks++;
            expect(_list(row['targets']), hasLength(1));
          }
        }
        if (expectedTargets.length > 1) {
          for (final row in rows) {
            expect(row['hotlink_enabled'], isFalse);
            expect(row['search_only'], isTrue);
          }
        }
      }

      expect(muscleAliases.length, 89);
      expect(spanishCovered, 89);
      expect(muscleHotlinks, greaterThan(0));
      expect(muscleHotlinks, lessThan(89));

      final counts = _map(wikiData['counts']);
      expect(counts['muscle_source_alias_count'], 89);
      expect(counts['muscle_source_aliases_with_spanish_alias'], 89);
      final spanishRows = aliases
          .where(
            (alias) =>
                alias['locale'] == 'es' &&
                _list(
                  alias['sources'],
                ).cast<String>().contains('muscle_wiki_curated_spanish_alias'),
          )
          .length;
      expect(counts['spanish_muscle_alias_row_count'], spanishRows);
      expect(spanishRows, greaterThan(0));

      final aliasPolicy = _map(wikiData['alias_policy']);
      final mapping = _map(aliasPolicy['muscle_source_mapping']);
      expect(mapping['group:<id>'], _emptyTarget('muscle_group', '<id>'));
      expect(mapping['region:<id>'], _emptyTarget('muscle_region', '<id>'));
    },
  );

  test('hotlink allowlist is conservative and unambiguous', () {
    final hotlinksByLocale = <String, int>{};
    final hotlinkSurfaceTargets = <String, Set<String>>{};
    for (final alias in aliases) {
      if (alias['hotlink_enabled'] != true) continue;
      final locale = alias['locale'] as String;
      final normalized = alias['normalized_alias'] as String;
      hotlinksByLocale[locale] = (hotlinksByLocale[locale] ?? 0) + 1;
      final targets = _list(alias['targets']);
      expect(targets, hasLength(1), reason: '$locale:$normalized');
      expect(_list(alias['sources']).isNotEmpty, isTrue);
      expect(
        (locale == 'en'
                ? _genericSearchOnlySurfacesEn
                : _genericSearchOnlySurfacesEs)
            .contains(normalized),
        isFalse,
        reason: 'generic surface hotlinked: $locale:$normalized',
      );
      expect(
        _brandOrSourceHotlinkExclusions.contains(normalized),
        isFalse,
        reason: 'brand/source surface hotlinked: $locale:$normalized',
      );
      final target = _map(targets.single);
      if (target['target_kind'] == 'wiki_term') {
        final targetId = target['target_id'] as String;
        expect(
          targetId.startsWith('term.equipment.other_'),
          isFalse,
          reason: 'catch-all term hotlinked: $targetId',
        );
        expect(targetId, isNot('term.pattern.other'));
      }
      hotlinkSurfaceTargets
          .putIfAbsent(normalized, () => <String>{})
          .add(_targetKey(target));
    }
    for (final entry in hotlinkSurfaceTargets.entries) {
      expect(
        entry.value.length,
        1,
        reason: 'surface ${entry.key} resolves to multiple hotlink targets',
      );
    }

    final aliasCountByLocale = _tally(
      aliases.map((alias) => alias['locale'] as String),
    );
    for (final locale in ['en', 'es']) {
      final count = hotlinksByLocale[locale] ?? 0;
      expect(count, greaterThan(0), reason: '$locale needs hotlinks');
      expect(
        count,
        lessThan(aliasCountByLocale[locale]! / 2),
        reason: '$locale hotlinks must be a conservative subset',
      );
    }
    final totalHotlinks = hotlinksByLocale.values.fold<int>(0, (a, b) => a + b);
    expect(totalHotlinks, greaterThan(100));
    expect(
      aliases.where((alias) => alias['search_only'] == true).length,
      greaterThan(totalHotlinks),
    );

    final expectedHotlinks = <String, String>{
      'en|superset': 'wiki_term:term.superset',
      'en|circuit': 'wiki_term:term.circuit',
      'en|rpe': 'wiki_term:term.rpe',
      'en|range of motion': 'wiki_term:term.range_of_motion',
      'en|straight set': 'wiki_term:term.straight_set',
      'es|superserie': 'wiki_term:term.superset',
      'es|circuito': 'wiki_term:term.circuit',
      'es|rpe': 'wiki_term:term.rpe',
      'es|rango de movimiento': 'wiki_term:term.range_of_motion',
      'es|serie directa': 'wiki_term:term.straight_set',
      'en|barbell': 'wiki_term:term.equipment.barbell',
      'en|treadmill': 'wiki_term:term.equipment.treadmill',
      'es|pesa rusa': 'wiki_term:term.equipment.kettlebell',
      'es|mancuerna': 'wiki_term:term.equipment.dumbbell',
      'en|anterior deltoid': 'muscle_region:front-deltoid',
      'en|bicep': 'muscle_group:biceps',
      'en|glute': 'muscle_group:glutes',
      'en|hamstring': 'muscle_group:hamstrings',
      'es|deltoides anterior': 'muscle_region:front-deltoid',
      'es|biceps': 'muscle_group:biceps',
    };
    for (final entry in expectedHotlinks.entries) {
      final alias = aliasByLocaleNormalized[entry.key];
      expect(alias, isNotNull, reason: 'missing expected alias ${entry.key}');
      expect(alias!['hotlink_enabled'], isTrue, reason: entry.key);
      expect(_targetKeys(alias), {entry.value}, reason: entry.key);
    }

    const expectedSearchOnly = <String>[
      'en|set',
      'en|reps',
      'en|rest',
      'en|load',
      'en|round',
      'en|tempo',
      'en|other',
      'en|cardio',
      'en|balance',
      'en|stretch',
      'en|stretching',
      'en|machine',
      'en|floor',
      'en|wall',
      'en|box',
      'en|bench',
      'en|rings',
      'en|chains',
      'en|sled',
      'en|tire',
      'en|bodyweight',
      'en|landmine',
      'en|skierg',
      'en|other machine',
      'en|shoulder',
      'en|back',
      'en|spine',
      'en|achilles',
      'es|serie',
      'es|repeticiones',
      'es|descanso',
      'es|carga',
      'es|ronda',
      'es|tempo',
      'es|otro',
      'es|cardio',
      'es|equilibrio',
      'es|estiramiento',
      'es|maquina',
      'es|suelo',
      'es|pared',
      'es|cajon',
      'es|banco',
      'es|anillas',
      'es|cadenas',
      'es|trineo',
      'es|neumatico',
      'es|peso corporal',
      'es|skierg',
      'es|hombro',
      'es|espalda',
      'es|columna',
    ];
    for (final key in expectedSearchOnly) {
      final alias = aliasByLocaleNormalized[key];
      expect(alias, isNotNull, reason: 'missing expected alias $key');
      expect(alias!['hotlink_enabled'], isFalse, reason: key);
      expect(alias['search_only'], isTrue, reason: key);
    }
  });

  test('top-level counts, coverage, and review metadata are consistent', () {
    final counts = _map(wikiData['counts']);

    final termTypeCounts = _sortedCounts(
      _tally(terms.map((term) => term['term_type'] as String)),
    );
    expect(termTypeCounts, {
      'classification_concept': 4,
      'equipment_family': 7,
      'equipment_subtype': 66,
      'exercise_class': 5,
      'movement_pattern': 19,
      'training_category': 7,
      'workout_structure': 5,
      'workout_variable': 7,
    });
    expect(counts['term_count'], terms.length);
    expect(counts['term_type_counts'], termTypeCounts);

    final termReviewCounts = _sortedCounts(
      _tally(terms.map((term) => term['review_state'] as String)),
    );
    expect(termReviewCounts, {'approved': 120});
    expect(counts['term_review_state_counts'], termReviewCounts);
    expect(counts['term_labels_with_en_es'], 120);
    expect(counts['term_summaries_with_en_es'], 120);
    expect(counts['equipment_family_term_count'], 7);
    expect(counts['equipment_subtype_term_count'], 66);

    final claimTypeCounts = _sortedCounts(
      _tally(claims.map((claim) => claim['claim_type'] as String)),
    );
    final claimGradeCounts = _sortedCounts(
      _tally(claims.map((claim) => claim['evidence_grade'] as String)),
    );
    final claimReviewCounts = _sortedCounts(
      _tally(claims.map((claim) => claim['review_state'] as String)),
    );
    expect(claimTypeCounts, {'definition': 120});
    expect(claimGradeCounts, {'E4': 120});
    expect(claimReviewCounts, {'approved': 120});
    expect(counts['claim_count'], claims.length);
    expect(counts['claim_type_counts'], claimTypeCounts);
    expect(counts['claim_grade_counts'], claimGradeCounts);
    expect(counts['claim_review_state_counts'], claimReviewCounts);
    expect(counts['citation_count'], citations.length);

    final aliasLocaleCounts = _sortedCounts(
      _tally(aliases.map((alias) => alias['locale'] as String)),
    );
    final hotlinkLocaleCounts = _sortedCounts(
      _tally(
        aliases
            .where((alias) => alias['hotlink_enabled'] == true)
            .map((alias) => alias['locale'] as String),
      ),
    );
    final searchOnlyLocaleCounts = _sortedCounts(
      _tally(
        aliases
            .where((alias) => alias['search_only'] == true)
            .map((alias) => alias['locale'] as String),
      ),
    );
    final targetKindCounts = _sortedCounts(
      _tally(
        aliases
            .expand((alias) => _list(alias['targets']))
            .map((target) => _map(target)['target_kind'] as String),
      ),
    );
    final sourceCounts = _sortedCounts(
      _tally(aliases.expand((alias) => _list(alias['sources']).cast<String>())),
    );
    final multiTargetCount = aliases
        .where((alias) => _list(alias['targets']).length > 1)
        .length;
    expect(counts['alias_count'], aliases.length);
    expect(counts['alias_count_by_locale'], aliasLocaleCounts);
    expect(
      counts['hotlink_enabled_count'],
      hotlinkLocaleCounts.values.fold<int>(0, (a, b) => a + b),
    );
    expect(counts['hotlink_enabled_by_locale'], hotlinkLocaleCounts);
    expect(
      counts['search_only_count'],
      searchOnlyLocaleCounts.values.fold<int>(0, (a, b) => a + b),
    );
    expect(counts['search_only_by_locale'], searchOnlyLocaleCounts);
    expect(counts['multi_target_alias_count'], multiTargetCount);
    expect(counts['alias_target_kind_counts'], targetKindCounts);
    expect(counts['alias_source_counts'], sourceCounts);
    expect(counts['unique_normalized_aliases_by_locale'], aliasLocaleCounts);
    expect(counts['muscle_source_alias_count'], 89);
    expect(counts['muscle_source_aliases_with_spanish_alias'], 89);

    final review = _map(wikiData['review']);
    expect(review['status'], 'approved');
    expect(review['term_review_states'], termReviewCounts);
    expect(review['claim_review_states'], claimReviewCounts);
    expect(review['citation_review_states'], isEmpty);
    expect(review['last_reviewed'], matches(_datePattern));
    expect(review.containsKey('pending_reviews'), isFalse);
    final caveats = _list(review['caveats']).cast<String>().join(' ');
    expect(caveats, contains('Approver acceptance'));
    expect(caveats, contains('Exercise Scientist'));
    expect(caveats, contains('Design'));
    expect(caveats, contains('Spanish'));

    final evidence = _map(wikiData['evidence']);
    expect(evidence['claim_count'], claims.length);
    expect(evidence['claim_type_counts'], claimTypeCounts);
    expect(evidence['claim_grade_counts'], claimGradeCounts);
    expect(evidence['claim_review_state_counts'], claimReviewCounts);
    expect(evidence['citation_count'], 0);
    expect(evidence['e1_e3_claim_count'], 0);
    expect(evidence['e4_claim_count'], claims.length);

    final localization = _map(wikiData['localization']);
    expect(_list(localization['required_locales']), ['en', 'es']);
    expect(localization['fallback'], 'en');

    final aliasPolicy = _map(wikiData['alias_policy']);
    expect(aliasPolicy['normalization'], isA<String>());
    expect(aliasPolicy['hotlink_rule'], isA<String>());
    expect(_list(aliasPolicy['notes']), isNotEmpty);

    final reviewNotes = _map(wikiData['review_notes']);
    expect(_list(reviewNotes['what_is_verified']), isNotEmpty);
    expect(_list(reviewNotes['what_is_not_verified_or_pending']), isNotEmpty);

    final gaps = _map(wikiData['unresolved_gaps']);
    expect(gaps['human_review'], isA<String>());
    expect(gaps['translation'], isA<String>());
    expect(gaps['ui_and_seeding'], isA<String>());
    expect(gaps['evidence'], isA<String>());
    expect(gaps['medical_advice'], isA<String>());
    expect(_list(gaps['unused_equipment_subtypes']), isNotEmpty);
  });

  test('no placeholder strings or fabricated citation links appear', () {
    _walkStrings(wikiData, r'wiki_terms', (path, text) {
      _forbidPlaceholder(text, path);
    });

    // Term/claim/alias prose must not invent citation URLs.  The dataset has
    // no external citation records in this slice.
    for (final section in [
      ['terms', terms],
      ['claims', claims],
      ['aliases', aliases],
    ]) {
      for (final item in section[1] as List<Map<String, dynamic>>) {
        _walkStrings(item, section[0] as String, (path, text) {
          expect(
            text.contains('http://') || text.contains('https://'),
            isFalse,
            reason: 'unexpected citation URL in $path',
          );
        });
      }
    }
    expect(citations, isEmpty);
    expect(_map(wikiData['counts'])['citation_count'], 0);
  });
}
