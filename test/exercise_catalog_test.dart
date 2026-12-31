import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _validClasses = {'compound', 'isolation', 'cardio', 'mobility', 'balance'};
const _validCategories = {
  'strength',
  'stretching',
  'plyometrics',
  'cardio',
  'powerlifting',
  'strongman',
  'olympic_weightlifting',
};
const _validPatterns = {
  'squat',
  'lunge',
  'hinge',
  'horizontal_push',
  'vertical_push',
  'horizontal_pull',
  'vertical_pull',
  'carry',
  'rotation',
  'anti_rotation',
  'anti_extension',
  'anti_lateral_flexion',
  'locomotion',
  'jump',
  'throw',
  'stretch',
  'balance',
  'joint_action',
  'other',
};
const _validJointActions = {
  'shoulder_flexion',
  'shoulder_extension',
  'shoulder_abduction',
  'shoulder_adduction',
  'shoulder_horizontal_abduction',
  'shoulder_horizontal_adduction',
  'shoulder_external_rotation',
  'shoulder_internal_rotation',
  'scapular_elevation',
  'scapular_depression',
  'scapular_protraction',
  'scapular_retraction',
  'elbow_flexion',
  'elbow_extension',
  'forearm_pronation',
  'forearm_supination',
  'wrist_flexion',
  'wrist_extension',
  'grip',
  'neck_flexion',
  'neck_extension',
  'neck_rotation',
  'neck_lateral_flexion',
  'trunk_flexion',
  'trunk_extension',
  'trunk_lateral_flexion',
  'trunk_rotation',
  'hip_flexion',
  'hip_extension',
  'hip_abduction',
  'hip_adduction',
  'hip_external_rotation',
  'hip_internal_rotation',
  'knee_flexion',
  'knee_extension',
  'ankle_dorsiflexion',
  'ankle_plantarflexion',
  'ankle_inversion',
  'ankle_eversion',
  'toe_flexion',
  'toe_extension',
  'other',
};
const _validBodyAreas = {'upper_body', 'lower_body', 'core', 'full_body'};
final _validContributions = <double>{1.0, 0.6, 0.3};
const _validEquipmentStatuses = {
  'source_mapped',
  'source_machine_refined',
  'resolved_from_name_and_instructions',
};
const _validConfidence = {'high', 'medium'};
const _sourceEquipmentValues = {
  'body only',
  'barbell',
  'dumbbell',
  'kettlebells',
  'e-z curl bar',
  'cable',
  'bands',
  'medicine ball',
  'exercise ball',
  'foam roll',
  'machine',
};
const _allowedIdenticalSpanishNames = {'Burpees'};
final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

Map<String, dynamic> _readJson(String path) {
  final file = File(path);
  expect(file.existsSync(), isTrue, reason: '$path must exist');
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

List<Map<String, dynamic>> _records(Map<String, dynamic> parent, String key) {
  return (parent[key] as List).cast<Map<String, dynamic>>();
}

Map<String, double> _contributionMap(dynamic value) {
  final result = <String, double>{};
  for (final raw in value as List) {
    final item = raw as Map<String, dynamic>;
    result[item['region_id'] as String] = (item['contribution'] as num).toDouble();
  }
  return result;
}

void _forbidPlaceholderText(String text, String context) {
  final lower = text.toLowerCase();
  for (final marker in ['todo', 'tbd', 'placeholder', 'lorem ipsum', 'xxx']) {
    expect(
      lower.contains(marker),
      isFalse,
      reason: 'Placeholder marker "$marker" found in $context',
    );
  }
}

void main() {
  late Map<String, dynamic> catalog;
  late List<Map<String, dynamic>> records;
  late Map<String, dynamic> muscleSource;
  late Map<String, dynamic> muscleWiki;
  late Map<String, Map<String, dynamic>> muscleRows;

  late Set<String> regionIds;
  late Set<String> groupIds;
  late Map<String, List<String>> groupMembers;
  late Map<String, List<String>> groupBodyAreas;
  late Map<String, int> groupOrder;
  late Map<String, List<String>> regionGroups;
  late Map<String, String> subtypeFamily;
  late Set<String> familyIds;
  late Map<String, Map<String, double>> sourceContributions;

  setUpAll(() {
    catalog = _readJson('assets/data/exercise_catalog.json');
    records = _records(catalog, 'records');
    muscleSource = _readJson('assets/data/exercise_muscles.json');
    muscleWiki = _readJson('assets/data/muscle_wiki.json');
    muscleRows = {
      for (final row in (muscleSource['exercises'] as List))
        (row as Map<String, dynamic>)['id'] as String: row,
    };
    sourceContributions = {
      for (final entry in muscleRows.entries)
        entry.key: {
          for (final region in entry.value['regions'] as List)
            (region as Map<String, dynamic>)['id'] as String:
                (region['contribution'] as num?)?.toDouble() ??
                    (region['weight'] as num).toDouble(),
        },
    };

    final taxonomy = catalog['taxonomy'] as Map<String, dynamic>;
    final groups = _records(taxonomy, 'groups');
    final regions = _records(taxonomy, 'regions');
    groupIds = groups.map((g) => g['group_id'] as String).toSet();
    regionIds = regions.map((r) => r['region_id'] as String).toSet();
    groupMembers = {
      for (final g in groups)
        g['group_id'] as String: (g['member_region_ids'] as List).cast<String>(),
    };
    groupBodyAreas = {
      for (final g in groups)
        g['group_id'] as String: (g['body_areas'] as List).cast<String>(),
    };
    groupOrder = {
      for (final g in groups) g['group_id'] as String: g['sort_order'] as int,
    };
    regionGroups = {
      for (final r in regions)
        r['region_id'] as String: (r['group_ids'] as List).cast<String>(),
    };

    final equipment = catalog['equipment'] as Map<String, dynamic>;
    final families = _records(equipment, 'families');
    final subtypes = _records(equipment, 'subtypes');
    familyIds = families.map((f) => f['family_id'] as String).toSet();
    subtypeFamily = {
      for (final s in subtypes)
        s['equipment_subtype_id'] as String: s['equipment_family_id'] as String,
    };
  });

  test('catalog has 897 unique pinned source exercises and all enums are valid', () {
    expect(records.length, 897);
    expect(
      records.map((r) => r['exercise_id'] as String).toSet().length,
      897,
    );
    expect(catalog['counts']['exercise_count'], 897);
    expect(
      records.map((r) => r['exercise_id'] as String).toSet(),
      equals(muscleRows.keys.toSet()),
    );
    expect(
      records.map((r) => (r['localized_names'] as Map)['en'] as String).toSet().length,
      897,
    );

    for (final record in records) {
      final id = record['exercise_id'] as String;
      final source = record['source'] as Map<String, dynamic>;
      expect(source['source_id'], id);
      expect(source['source_name'], muscleRows[id]!['name']);

      final category = record['training_category'] as String;
      final exerciseClass = record['exercise_class'] as String;
      final pattern = record['movement_pattern'] as String;
      final jointAction = record['joint_action'];
      expect(_validCategories.contains(category), isTrue, reason: '$id category');
      expect(_validClasses.contains(exerciseClass), isTrue, reason: '$id class');
      expect(_validPatterns.contains(pattern), isTrue, reason: '$id pattern');
      if (jointAction != null) {
        expect(_validJointActions.contains(jointAction), isTrue, reason: '$id joint');
      }

      expect(
        (pattern == 'joint_action') == (jointAction != null),
        isTrue,
        reason: '$id movement_pattern/joint_action invariant',
      );
      if (exerciseClass == 'isolation') {
        expect(pattern, 'joint_action', reason: '$id isolation must use joint_action');
        expect(jointAction, isNotNull, reason: '$id isolation joint_action');
      }
      if (exerciseClass == 'compound') {
        expect(pattern, isNot('joint_action'), reason: '$id compound cannot be joint_action');
      }
      if (exerciseClass == 'mobility') {
        expect(pattern, 'stretch', reason: '$id mobility must use stretch');
      }
      if (exerciseClass == 'cardio') {
        expect(pattern, 'locomotion', reason: '$id cardio must use locomotion');
      }
      if (exerciseClass == 'balance') {
        expect(pattern, 'balance', reason: '$id balance must use balance');
      }

      expect(record['review_state'], 'approved');
      expect(record['last_reviewed'], matches(_datePattern));
      expect(record['wiki_status'], 'pending_prose_claims_terms');
      final contentStatus = record['content_status'] as Map<String, dynamic>;
      for (final field in ['summary', 'technique', 'claims', 'citations', 'terms']) {
        expect(contentStatus[field], 'pending', reason: '$id $field status');
      }
      expect(record['evidence_claim_ids'], isEmpty);
      for (final key in ['summary_key', 'technique_summary_key']) {
        final value = record[key] as String;
        expect(value.startsWith('wiki.exercise.'), isTrue);
        expect(value.endsWith(key == 'summary_key' ? '.summary' : '.technique'), isTrue);
      }
    }

    final summaryKeys = records.map((r) => r['summary_key'] as String).toSet();
    expect(summaryKeys.length, 897);
    expect(
      records.map((r) => r['technique_summary_key'] as String).toSet().length,
      897,
    );
    expect(catalog['status'], 'structural_base');
    expect(catalog['review_state'], 'approved');
    expect(catalog['last_reviewed'], matches(_datePattern));
    final wikiStatus = catalog['wiki_status'] as Map<String, dynamic>;
    expect(wikiStatus['state'], 'structural_base_only');
    for (final field in [
      'summaries',
      'technique_summaries',
      'claims',
      'citations',
      'glossary_terms',
      'hotlinks',
      'design_review',
      'seeding',
    ]) {
      expect(wikiStatus[field], 'pending');
    }
    expect(wikiStatus['approver_review'], 'approved');
    final contentStatus = catalog['content_status'] as Map<String, dynamic>;
    expect(contentStatus['structural_fields'], 'populated_accepted');
    expect(contentStatus['localized_names'],
        'populated_accepted_pending_spanish_review');
    for (final field in [
      'summary_prose',
      'technique_claims',
      'evidence_claims',
      'citations',
      'terms',
      'design_readability_review',
      'production_seeding',
    ]) {
      expect(contentStatus[field], 'pending');
    }
    expect(contentStatus['approver_review'], 'approved');
  });

  test('24 groups and 63 regions resolve and taxonomy matches the accepted slice', () {
    final taxonomy = catalog['taxonomy'] as Map<String, dynamic>;
    final groups = _records(taxonomy, 'groups');
    final regions = _records(taxonomy, 'regions');
    expect(groups.length, 24);
    expect(regions.length, 63);
    expect(groupIds.length, 24);
    expect(regionIds.length, 63);

    final wikiGroups = {
      for (final g in muscleWiki['groups'] as List)
        (g as Map<String, dynamic>)['id'] as String: g,
    };
    final wikiRegions = {
      for (final r in muscleWiki['regions'] as List)
        (r as Map<String, dynamic>)['id'] as String: r,
    };
    expect(wikiGroups.length, 24);
    expect(wikiRegions.length, 63);

    for (final group in groups) {
      final id = group['group_id'] as String;
      final wiki = wikiGroups[id]!;
      expect(group['member_region_ids'], wiki['member_region_ids'], reason: id);
      expect(group['body_areas'], wiki['body_areas'], reason: id);
      for (final regionId in group['member_region_ids'] as List) {
        expect(regionIds.contains(regionId), isTrue, reason: '$id -> $regionId');
      }
      for (final area in group['body_areas'] as List) {
        expect(_validBodyAreas.contains(area), isTrue, reason: '$id area $area');
        expect(area, isNot('full_body'));
      }
    }
    for (final region in regions) {
      final id = region['region_id'] as String;
      final wiki = wikiRegions[id]!;
      expect(region['group_ids'], wiki['group_ids'], reason: id);
      expect(region['body_areas'], wiki['body_areas'], reason: id);
      expect(region['primary_group_id'], wiki['primary_group_id'], reason: id);
      expect(region['tissue_type'], wiki['tissue_type'], reason: id);
      for (final groupId in region['group_ids'] as List) {
        expect(groupIds.contains(groupId), isTrue, reason: '$id -> $groupId');
      }
    }

    final usedRegions = <String>{};
    final usedGroups = <String>{};
    for (final record in records) {
      for (final contribution in record['muscle_contributions'] as List) {
        usedRegions.add((contribution as Map<String, dynamic>)['region_id'] as String);
      }
      for (final group in record['derived_groups'] as List) {
        usedGroups.add((group as Map<String, dynamic>)['group_id'] as String);
      }
    }
    expect(usedRegions.length, 60);
    expect(usedGroups.length, 22);
    final coverage = catalog['taxonomy']['region_coverage'] as Map<String, dynamic>;
    expect(coverage['reached'], 60);
    expect(coverage['total'], 63);
    expect(
      (coverage['unassociated_region_ids'] as List).cast<String>().toSet(),
      {'achilles-tendon', 'iliotibial-band', 'intercostals'},
    );
    final groupCoverage = catalog['taxonomy']['group_coverage'] as Map<String, dynamic>;
    expect(groupCoverage['reached'], 22);
    expect(groupCoverage['total'], 24);
    expect(
      (groupCoverage['unassociated_group_ids'] as List).cast<String>().toSet(),
      {'ribs', 'tendons'},
    );
    expect(regionIds.containsAll({'achilles-tendon', 'iliotibial-band', 'intercostals'}), isTrue);
    expect(groupIds.containsAll({'ribs', 'tendons'}), isTrue);
  });

  test('muscle contributions, source tokens, groups, and body areas derive correctly', () {
    for (final record in records) {
      final id = record['exercise_id'] as String;
      final contributions = record['muscle_contributions'] as List;
      expect(contributions, isNotEmpty, reason: id);
      final contributionMap = _contributionMap(contributions);
      expect(contributionMap.length, contributions.length, reason: '$id duplicate regions');
      expect(contributionMap.keys.every(regionIds.contains), isTrue, reason: '$id region');
      expect(
        contributionMap.values.every(_validContributions.contains),
        isTrue,
        reason: '$id contribution weight',
      );
      expect(
        contributionMap,
        equals(sourceContributions[id]),
        reason: '$id must match exercise_muscles.json',
      );

      final tokens = record['source_tokens'] as List;
      expect(tokens, isNotEmpty, reason: id);
      expect(
        tokens.map((t) => (t as Map<String, dynamic>)['ordinal']).toSet().length,
        tokens.length,
        reason: '$id token ordinals',
      );
      final direct = <String, double>{};
      final expanded = <String, double>{};
      for (final raw in tokens) {
        final token = raw as Map<String, dynamic>;
        final name = token['token'] as String;
        final weight = (token['weight'] as num).toDouble();
        expect(_validContributions.contains(weight), isTrue, reason: '$id token weight');
        final kind = token['resolved_kind'] as String;
        if (kind == 'region') {
          expect(regionIds.contains(name), isTrue, reason: '$id token $name');
          expect(token['resolved_region_ids'], [name], reason: '$id token expansion');
          direct[name] = weight;
        } else {
          expect(kind, 'group');
          expect(groupIds.contains(name), isTrue, reason: '$id token $name');
          expect(token['resolved_region_ids'], groupMembers[name], reason: '$id group expansion');
          for (final regionId in groupMembers[name]!) {
            final current = expanded[regionId] ?? 0;
            if (weight > current) expanded[regionId] = weight;
          }
        }
      }
      final tokenMap = {...expanded, ...direct};
      expect(tokenMap, equals(contributionMap), reason: '$id source token expansion');

      final expectedGroups = <String, double>{};
      for (final entry in contributionMap.entries) {
        for (final groupId in regionGroups[entry.key]!) {
          final current = expectedGroups[groupId] ?? 0;
          if (entry.value > current) expectedGroups[groupId] = entry.value;
        }
      }
      final derived = <String, double>{
        for (final raw in record['derived_groups'] as List)
          (raw as Map<String, dynamic>)['group_id'] as String:
              (raw['contribution'] as num).toDouble(),
      };
      expect(derived, equals(expectedGroups), reason: '$id derived groups');
      expect(derived.keys.every(groupIds.contains), isTrue, reason: '$id group ids');
      expect(derived.values.every(_validContributions.contains), isTrue, reason: '$id group weights');
      expect(derived, isNotEmpty, reason: id);

      // Deterministic primary-group rule: max contribution, then count of
      // primary member regions, then taxonomy sort order, then id.
      final maxContribution = expectedGroups.values.reduce((a, b) => a > b ? a : b);
      final primaryCounts = <String, int>{};
      for (final groupId in expectedGroups.keys) {
        var count = 0;
        for (final entry in contributionMap.entries) {
          if (entry.value == expectedGroups[groupId] &&
              regionGroups[entry.key]!.contains(groupId)) {
            count++;
          }
        }
        primaryCounts[groupId] = count;
      }
      final ranked = expectedGroups.keys.toList()
        ..sort((a, b) {
          final byContribution = expectedGroups[b]!.compareTo(expectedGroups[a]!);
          if (byContribution != 0) return byContribution;
          final byPrimary = primaryCounts[b]!.compareTo(primaryCounts[a]!);
          if (byPrimary != 0) return byPrimary;
          final byOrder = groupOrder[a]!.compareTo(groupOrder[b]!);
          if (byOrder != 0) return byOrder;
          return a.compareTo(b);
        });
      expect(record['primary_group_id'], ranked.first, reason: '$id primary group');
      expect(derived[record['primary_group_id']], maxContribution, reason: '$id primary group max');

      final expectedAreas = <String>{};
      for (final groupId in expectedGroups.keys) {
        expectedAreas.addAll(groupBodyAreas[groupId]!);
      }
      if (expectedAreas.contains('upper_body') &&
          expectedAreas.contains('lower_body')) {
        expectedAreas.add('full_body');
      }
      final bodyAreas = (record['body_areas'] as List).cast<String>().toSet();
      expect(bodyAreas, equals(expectedAreas), reason: '$id body areas');
      expect(bodyAreas.every(_validBodyAreas.contains), isTrue, reason: '$id body area tag');
      expect(
        bodyAreas.contains('full_body'),
        expectedAreas.contains('upper_body') && expectedAreas.contains('lower_body'),
        reason: '$id full_body derivation',
      );
    }
  });

  test('equipment variants resolve to canonical families and every exercise has one primary', () {
    final equipment = catalog['equipment'] as Map<String, dynamic>;
    expect(familyIds.length, 7);
    expect((equipment['families'] as List).length, 7);
    expect((equipment['subtypes'] as List).length, subtypeFamily.length);
    expect(equipment['null_source_rows'], 137);
    expect(equipment['resolved_null_source_rows'], 137);
    expect(equipment['machine_source_rows'], 69);
    expect(equipment['unresolved_null_source_row_ids'], isEmpty);
    expect(catalog['counts']['null_equipment_rows_resolved'], 137);
    expect(catalog['counts']['null_equipment_rows_unresolved'], 0);

    var nullRows = 0;
    var machineRows = 0;
    var sourceMappedRows = 0;
    var resolvedNullRows = 0;
    final statusCounts = <String, int>{};

    for (final record in records) {
      final id = record['exercise_id'] as String;
      final variants = record['equipment_variants'] as List;
      expect(variants, isNotEmpty, reason: id);
      final seenSubtypes = <String>{};
      var primaryCount = 0;
      String? primarySubtype;
      String? primaryFamily;
      for (final raw in variants) {
        final variant = raw as Map<String, dynamic>;
        final subtype = variant['equipment_subtype_id'] as String;
        final family = variant['equipment_family_id'] as String;
        expect(subtypeFamily.containsKey(subtype), isTrue, reason: '$id subtype $subtype');
        expect(subtypeFamily[subtype], family, reason: '$id subtype family');
        expect(familyIds.contains(family), isTrue, reason: '$id family');
        expect(seenSubtypes.add(subtype), isTrue, reason: '$id duplicate variant $subtype');
        final isPrimary = variant['is_primary'] as bool;
        if (isPrimary) {
          primaryCount++;
          primarySubtype = subtype;
          primaryFamily = family;
        }
      }
      expect(primaryCount, 1, reason: '$id exactly one primary variant');
      expect(record['primary_equipment_subtype_id'], primarySubtype);
      expect(record['primary_equipment_family_id'], primaryFamily);

      final resolution = record['equipment_resolution'] as Map<String, dynamic>;
      final source = record['source'] as Map<String, dynamic>;
      final sourceEquipment = source['source_equipment'];
      expect(resolution['source_equipment'], sourceEquipment);
      expect(resolution['primary_equipment_subtype_id'], primarySubtype);
      expect(resolution['primary_equipment_family_id'], primaryFamily);
      final status = resolution['status'] as String;
      expect(_validEquipmentStatuses.contains(status), isTrue, reason: '$id status');
      expect((resolution['basis'] as String).trim(), isNotEmpty, reason: '$id basis');
      expect(_validConfidence.contains(resolution['confidence']), isTrue, reason: '$id confidence');
      statusCounts[status] = (statusCounts[status] ?? 0) + 1;

      if (sourceEquipment == null) {
        nullRows++;
        expect(status, 'resolved_from_name_and_instructions', reason: '$id null status');
        resolvedNullRows++;
      } else {
        expect(sourceEquipment, isA<String>());
        expect(_sourceEquipmentValues.contains(sourceEquipment), isTrue, reason: '$id source equipment');
        if (sourceEquipment == 'machine') {
          machineRows++;
          expect(status, 'source_machine_refined', reason: '$id machine status');
        } else {
          sourceMappedRows++;
          expect(status, 'source_mapped', reason: '$id mapped status');
        }
      }
    }

    expect(nullRows, 137);
    expect(resolvedNullRows, 137);
    expect(machineRows, 69);
    expect(sourceMappedRows, 691);
    expect(statusCounts['resolved_from_name_and_instructions'], 137);
    expect(statusCounts['source_machine_refined'], 69);
    expect(statusCounts['source_mapped'], 691);
    expect(
      catalog['counts']['equipment_resolution_status_counts'],
      equals(statusCounts),
    );
  });

  test('all records have real EN/ES names and pending content is not overstated', () {
    final englishNames = <String>{};
    final spanishNames = <String>{};

    for (final record in records) {
      final id = record['exercise_id'] as String;
      final names = record['localized_names'] as Map<String, dynamic>;
      expect(names.keys.toSet(), equals({'en', 'es'}), reason: '$id locales');
      final en = (names['en'] as String).trim();
      final es = (names['es'] as String).trim();
      expect(en, isNotEmpty, reason: '$id EN name');
      expect(es, isNotEmpty, reason: '$id ES name');
      expect(en, record['source']['source_name']);
      expect(englishNames.add(en), isTrue, reason: '$id duplicate EN name');
      expect(spanishNames.add(es), isTrue, reason: '$id duplicate ES name');
      _forbidPlaceholderText(en, '$id EN name');
      _forbidPlaceholderText(es, '$id ES name');
      expect(es.contains('¿'), isFalse, reason: '$id ES unresolved token');
      if (es == en) {
        expect(
          _allowedIdenticalSpanishNames.contains(en),
          isTrue,
          reason: '$id ES name is identical to EN',
        );
      }
    }
    expect(englishNames.length, 897);
    expect(spanishNames.length, 897);

    final counts = catalog['counts'] as Map<String, dynamic>;
    expect(counts['records_with_summary_prose'], 0);
    expect(counts['records_with_technique_prose'], 0);
    expect(counts['records_with_claims'], 0);
    expect(counts['records_with_citations'], 0);
    expect(counts['records_with_terms'], 0);
    expect(counts['localized_name_coverage'], {'en': 897, 'es': 897});
    final gaps = catalog['unresolved_gaps'] as Map<String, dynamic>;
    expect(gaps['null_equipment_source_rows'], isEmpty);
    expect(gaps['movement_patterns_flagged_other'], hasLength(28));
    expect(gaps['regions_without_exercise_association'], hasLength(3));
    expect(gaps['groups_without_exercise_association'], hasLength(2));
  });

  test('top-level counts are internally consistent and other is reported', () {
    final counts = catalog['counts'] as Map<String, dynamic>;
    Map<String, int> tally(Iterable<String> values) {
      final result = <String, int>{};
      for (final value in values) {
        result[value] = (result[value] ?? 0) + 1;
      }
      return result;
    }

    expect(
      counts['exercise_class_counts'],
      equals(tally(records.map((r) => r['exercise_class'] as String))),
    );
    expect(
      counts['training_category_counts'],
      equals(tally(records.map((r) => r['training_category'] as String))),
    );
    expect(
      counts['movement_pattern_counts'],
      equals(tally(records.map((r) => r['movement_pattern'] as String))),
    );
    expect(
      counts['joint_action_counts'],
      equals(tally(
        records
            .map((r) => r['joint_action'])
            .whereType<String>()
            .map((v) => v),
      )),
    );
    expect(counts['other_movement_pattern_count'], 28);
    final otherIds = (catalog['classification']['other_movement_pattern_ids'] as List)
        .cast<String>()
        .toSet();
    expect(otherIds, {
      for (final r in records)
        if (r['movement_pattern'] == 'other') r['exercise_id'] as String,
    });
    expect(counts['isolation_joint_action_coverage'],
        {'isolation_exercises': 267, 'with_joint_action': 267});
    expect(
      counts['equipment_resolution_confidence_counts'] as Map<String, dynamic>,
      equals(
        tally(records
            .map((r) => (r['equipment_resolution'] as Map)['confidence'] as String)),
      ),
    );
    expect(counts['primary_equipment_family_counts'],
        equals(tally(records.map((r) => r['primary_equipment_family_id'] as String))));
    expect(counts['primary_equipment_subtype_counts'],
        equals(tally(records.map((r) => r['primary_equipment_subtype_id'] as String))));
    expect(counts['equipment_variant_count'],
        records.fold<int>(0, (sum, r) => sum + (r['equipment_variants'] as List).length));
  });
}
