import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/exercise_library_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_types.dart';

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
  String movementPattern = 'horizontal_push',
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
    'movement_pattern': movementPattern,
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

_MemoryAssetBundle _syntheticBundle() {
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
      _catalogRecord(
        id: 'Pull_Up',
        name: 'Pull-Up',
        esName: 'Dominada',
        movementPattern: 'vertical_pull',
      ),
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
        'review_state': 'approved',
        'summary': {'en': 'Approved push summary', 'es': 'Resumen aprobado'},
        'technique_summary': {
          'en': 'Approved technique',
          'es': 'Técnica aprobada',
        },
        'last_reviewed': '2026-12-30',
      },
      {
        'exercise_id': 'Pull_Up',
        'review_state': 'draft',
        'summary': {'en': 'Unapproved pull summary', 'es': 'No aprobado'},
        'technique_summary': {'en': 'Unapproved technique', 'es': 'No'},
        'last_reviewed': null,
      },
    ],
  };
  final muscleWiki = {
    'review_state': 'approved',
    'groups': [
      {
        'id': 'chest',
        'sort_order': 1,
        'display_name': {'en': 'Chest', 'es': 'Pecho'},
      },
    ],
    'regions': [
      {
        'id': 'pectoralis-major',
        'sort_order': 1,
        'canonical_name': {'en': 'Pectoralis major', 'es': 'Pectoral mayor'},
        'short_name': {'en': 'Chest', 'es': 'Pecho'},
      },
    ],
  };
  final terms = {
    'review_state': 'approved',
    'terms': [
      {
        'term_id': 'term.equipment.bodyweight',
        'term_type': 'equipment_subtype',
        'label_key': 'wiki.term.equipment.bodyweight.label',
        'summary_key': 'wiki.term.equipment.bodyweight.summary',
        'label': {'en': 'Bodyweight', 'es': 'Peso corporal'},
        'summary': {'en': 'Bodyweight', 'es': 'Peso corporal'},
        'review_state': 'approved',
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
          'en': 'Bodyweight / calisthenics',
          'es': 'Peso corporal / calistenia',
        },
        'review_state': 'approved',
      },
      {
        'term_id': 'term.draft',
        'term_type': 'exercise_class',
        'label_key': 'wiki.term.draft.label',
        'summary_key': 'wiki.term.draft.summary',
        'label': {'en': 'Draft', 'es': 'Borrador'},
        'summary': {'en': 'Draft', 'es': 'Borrador'},
        'review_state': 'draft',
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'approved P1.12 assets load all 897 exercises and canonical taxonomy',
    () async {
      final source = AssetExerciseDataSource();
      final data = await source.load();
      expect(data.exercises, hasLength(897));
      expect(data.taxonomy.groups, hasLength(24));
      expect(data.taxonomy.regions, hasLength(63));
      expect(data.taxonomy.bodyAreas, hasLength(4));
      expect(data.taxonomy.equipmentFamilies, hasLength(7));
      expect(data.taxonomy.equipmentSubtypes, hasLength(66));
      expect(data.terms, hasLength(120));
      expect(data.exercises.every((e) => e.reviewState == 'approved'), isTrue);
      expect(
        data.exercises.every((e) => e.localizedNames['en']!.isNotEmpty),
        isTrue,
      );
      expect(
        data.exercises.every((e) => e.localizedNames['es']!.isNotEmpty),
        isTrue,
      );
      expect(data.proseByExerciseId, hasLength(897));
    },
  );

  test(
    'library search/filter, localized fallback, and detail mapping',
    () async {
      final source = AssetExerciseDataSource();

      final all = await source
          .watchExercises(const ExerciseLibraryQuery(locale: 'en'))
          .first;
      expect(all, hasLength(897));

      final curl = await source.readExercise('Barbell_Curl', locale: 'en');
      expect(curl, isNotNull);
      expect(curl!.summary.id, 'Barbell_Curl');
      expect(curl.summary.name.text, 'Barbell Curl');
      expect(curl.summary.name.usedFallback, isFalse);
      expect(curl.summary.exerciseClass, ExerciseClass.isolation);
      expect(curl.summary.trainingCategory, TrainingCategory.strength);
      expect(curl.summary.movementPattern, MovementPattern.jointAction);
      expect(curl.summary.jointAction, JointAction.elbowFlexion);
      expect(curl.summary.primaryEquipmentSubtypeId, 'barbell');
      expect(curl.summary.primaryEquipmentFamilyId, 'free_weights');
      expect(curl.summary.equipmentSubtypeIds, ['barbell']);
      expect(curl.summary.targetMuscleGroupIds, {'biceps'});
      expect(curl.summary.supportingMuscleGroupIds, {'forearms'});
      expect(curl.summary.lastReviewed?.iso8601, '2026-12-30');
      expect(curl.summary.summary?.text, contains('Barbell Curl'));
      expect(curl.techniqueSummary.text, isNotEmpty);
      expect(curl.muscleContributions, hasLength(7));
      expect(curl.equipmentVariants.single.isPrimary, isTrue);
      expect(curl.sourceTokens, isNotEmpty);

      final spanish = await source.readExercise('Barbell_Curl', locale: 'es');
      expect(spanish!.summary.name.text, 'Curl con barra');
      expect(spanish.summary.name.locale, 'es');
      expect(spanish.summary.name.usedFallback, isFalse);
      expect(spanish.summary.summary!.locale, 'es');

      final regionalSpanish = await source.readExercise(
        'Barbell_Curl',
        locale: 'es-MX',
      );
      expect(regionalSpanish!.summary.name.text, 'Curl con barra');
      expect(regionalSpanish.summary.name.usedFallback, isFalse);

      final fallback = await source.readExercise('Barbell_Curl', locale: 'fr');
      expect(fallback!.summary.name.text, 'Barbell Curl');
      expect(fallback.summary.name.locale, 'en');
      expect(fallback.summary.name.usedFallback, isTrue);

      final bench = await source
          .watchExercises(
            const ExerciseLibraryQuery(
              locale: 'en',
              searchText: 'bench press',
              classes: {ExerciseClass.compound},
              bodyAreaIds: {'upper_body'},
              equipmentFamilyIds: {'free_weights'},
              limit: 20,
            ),
          )
          .first;
      expect(bench, isNotEmpty);
      expect(bench.length, lessThanOrEqualTo(20));
      expect(
        bench.every((e) => e.exerciseClass == ExerciseClass.compound),
        isTrue,
      );
      expect(bench.every((e) => e.bodyAreaIds.contains('upper_body')), isTrue);
      expect(
        bench.any((e) => e.id == 'Barbell_Bench_Press_-_Medium_Grip'),
        isTrue,
      );

      final spanishSearch = await source
          .watchExercises(
            const ExerciseLibraryQuery(
              locale: 'en',
              searchText: 'curl con barra',
            ),
          )
          .first;
      expect(spanishSearch.any((e) => e.id == 'Barbell_Curl'), isTrue);
    },
  );

  test('taxonomy catalog and exercise mapping use canonical IDs', () async {
    final source = AssetExerciseDataSource();
    final catalog = await source.readCatalog(locale: 'en');
    expect(catalog.muscleGroups, hasLength(24));
    expect(catalog.muscleRegions, hasLength(63));
    expect(catalog.bodyAreas, hasLength(4));
    expect(catalog.equipmentFamilies, hasLength(7));
    expect(catalog.equipmentSubtypes, hasLength(66));
    final chest = catalog.muscleGroups.firstWhere((g) => g.id == 'chest');
    expect(chest.displayName.text, isNotEmpty);
    final spanishCatalog = await source.readCatalog(locale: 'es');
    final spanishChest = spanishCatalog.muscleGroups.firstWhere(
      (g) => g.id == 'chest',
    );
    expect(spanishChest.displayName.locale, 'es');
    expect(
      catalog.equipmentSubtypes
          .firstWhere((s) => s.id == 'barbell')
          .displayName
          .text,
      'Barbell',
    );
    expect(
      spanishCatalog.equipmentSubtypes
          .firstWhere((s) => s.id == 'barbell')
          .displayName
          .text,
      'Barra',
    );

    final mapping = await source.readExerciseMapping('Leg_Press');
    expect(mapping, isNotNull);
    expect(mapping!.regionContributions, isNotEmpty);
    expect(mapping.targetGroupIds, containsAll(['quadriceps', 'hip-flexors']));
    expect(mapping.supportingGroupIds, containsAll(['glutes', 'adductors']));
    expect(mapping.bodyAreaIds, contains('lower_body'));
    expect(await source.readExerciseMapping('No_Such_Exercise'), isNull);
  });

  test('draft rows and unapproved prose/terms are withheld', () async {
    final source = AssetExerciseDataSource(bundle: _syntheticBundle());
    final results = await source
        .watchExercises(const ExerciseLibraryQuery(locale: 'en'))
        .first;
    expect(results.map((e) => e.id), ['Push_Up', 'Pull_Up']);
    expect(results.any((e) => e.id == 'Draft_Exercise'), isFalse);

    final pushUp = results.firstWhere((e) => e.id == 'Push_Up');
    expect(pushUp.summary?.text, 'Approved push summary');
    final pullUp = results.firstWhere((e) => e.id == 'Pull_Up');
    expect(pullUp.summary, isNull);
    final pullDetail = await source.readExercise('Pull_Up', locale: 'en');
    expect(pullDetail!.techniqueSummary.text, isEmpty);

    final pushDetail = await source.readExercise('Push_Up', locale: 'es');
    expect(pushDetail!.summary.name.text, 'Flexión de pecho');
    expect(pushDetail.summary.summary!.text, 'Resumen aprobado');
    expect(await source.readExercise('Draft_Exercise', locale: 'en'), isNull);

    final hiddenProse = await source
        .watchExercises(
          const ExerciseLibraryQuery(locale: 'en', searchText: 'unapproved'),
        )
        .first;
    expect(hiddenProse, isEmpty);

    final data = await source.load();
    expect(data.terms.map((t) => t.id), [
      'term.equipment.bodyweight',
      'term.equipment.bodyweight_calisthenics',
    ]);
    final catalog = await source.readCatalog(locale: 'es');
    expect(catalog.equipmentSubtypes.single.displayName.text, 'Peso corporal');
    expect(
      catalog.equipmentFamilies.single.displayName.text,
      'Peso corporal / calistenia',
    );
  });
}
