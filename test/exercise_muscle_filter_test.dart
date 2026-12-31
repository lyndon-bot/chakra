import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/exercise_library_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_types.dart';
import 'package:zen_monkey/features/workout/muscle_group_visuals.dart';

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

Map<String, dynamic> _record({
  required String id,
  required String name,
  required String muscleRegion,
  double contribution = 1.0,
  String exerciseClass = 'compound',
  String movementPattern = 'horizontal_push',
  String? jointAction,
  String equipmentFamily = 'bodyweight_calisthenics',
  String equipmentSubtype = 'bodyweight',
  String bodyArea = 'upper_body',
  String reviewState = 'approved',
  String? supportingRegion,
}) {
  return {
    'exercise_id': id,
    'source': {
      'source_id': id,
      'source_name': name,
      'source_ref': 'synthetic-ref@$id',
    },
    'localized_names': {'en': name, 'es': '$name (es)'},
    'training_category': 'strength',
    'exercise_class': exerciseClass,
    'movement_pattern': movementPattern,
    'joint_action': jointAction,
    'muscle_contributions': [
      {'region_id': muscleRegion, 'contribution': contribution},
      if (supportingRegion != null)
        {'region_id': supportingRegion, 'contribution': 0.3},
    ],
    'source_tokens': [
      {'ordinal': 1, 'token': muscleRegion, 'weight': contribution},
    ],
    'body_areas': [bodyArea],
    'primary_equipment_subtype_id': equipmentSubtype,
    'primary_equipment_family_id': equipmentFamily,
    'equipment_variants': [
      {
        'equipment_subtype_id': equipmentSubtype,
        'equipment_family_id': equipmentFamily,
        'is_primary': true,
        'source_label': equipmentSubtype,
      },
    ],
    'summary_key': 'wiki.exercise.${id.toLowerCase()}.summary',
    'technique_summary_key': 'wiki.exercise.${id.toLowerCase()}.technique',
    'review_state': reviewState,
    'last_reviewed': '2026-12-30',
  };
}

_MemoryAssetBundle _syntheticBundle() {
  final groups = [
    {
      'group_id': 'chest',
      'display_name_en': 'Chest',
      'display_name_es': 'Pecho',
      'member_region_ids': ['pectoralis-major'],
      'body_areas': ['upper_body'],
      'sort_order': 1,
    },
    {
      'group_id': 'biceps',
      'display_name_en': 'Biceps',
      'display_name_es': 'Bíceps',
      'member_region_ids': ['biceps-long-head', 'biceps-short-head'],
      'body_areas': ['upper_body'],
      'sort_order': 2,
    },
    {
      'group_id': 'forearms',
      'display_name_en': 'Forearms',
      'display_name_es': 'Antebrazos',
      'member_region_ids': ['brachioradialis', 'wrist-flexors'],
      'body_areas': ['upper_body'],
      'sort_order': 3,
    },
    {
      'group_id': 'lower-back',
      'display_name_en': 'Lower back',
      'display_name_es': 'Espalda baja',
      'member_region_ids': ['erector-spinae'],
      'body_areas': ['core'],
      'sort_order': 4,
    },
  ];
  final regions = [
    {
      'region_id': 'pectoralis-major',
      'canonical_name_en': 'Pectoralis major',
      'short_name_en': 'Chest',
      'tissue_type': 'muscle',
      'primary_group_id': 'chest',
      'group_ids': ['chest'],
      'body_areas': ['upper_body'],
    },
    {
      'region_id': 'biceps-long-head',
      'canonical_name_en': 'Biceps, long head',
      'short_name_en': 'Biceps, long head',
      'tissue_type': 'muscle',
      'primary_group_id': 'biceps',
      'group_ids': ['biceps'],
      'body_areas': ['upper_body'],
    },
    {
      'region_id': 'biceps-short-head',
      'canonical_name_en': 'Biceps, short head',
      'short_name_en': 'Biceps, short head',
      'tissue_type': 'muscle',
      'primary_group_id': 'biceps',
      'group_ids': ['biceps'],
      'body_areas': ['upper_body'],
    },
    {
      'region_id': 'brachioradialis',
      'canonical_name_en': 'Brachioradialis',
      'short_name_en': 'Brachioradialis',
      'tissue_type': 'muscle',
      'primary_group_id': 'forearms',
      'group_ids': ['forearms'],
      'body_areas': ['upper_body'],
    },
    {
      'region_id': 'wrist-flexors',
      'canonical_name_en': 'Wrist and finger flexors',
      'short_name_en': 'Wrist flexors',
      'tissue_type': 'muscle',
      'primary_group_id': 'forearms',
      'group_ids': ['forearms'],
      'body_areas': ['upper_body'],
    },
    {
      'region_id': 'erector-spinae',
      'canonical_name_en': 'Erector spinae',
      'short_name_en': 'Erector spinae',
      'tissue_type': 'muscle',
      'primary_group_id': 'lower-back',
      'group_ids': ['lower-back'],
      'body_areas': ['core'],
    },
  ];
  final catalog = {
    'review_state': 'approved',
    'taxonomy': {
      'groups': groups,
      'regions': regions,
      'body_area_groups': {
        'upper_body': ['chest', 'biceps', 'forearms'],
        'lower_body': <String>[],
        'core': ['lower-back'],
      },
    },
    'equipment': {
      'families': [
        {
          'family_id': 'bodyweight_calisthenics',
          'display_name_en': 'Bodyweight / calisthenics',
          'subtype_ids': ['bodyweight'],
        },
        {
          'family_id': 'free_weights',
          'display_name_en': 'Free weights',
          'subtype_ids': ['barbell'],
        },
      ],
      'subtypes': [
        {
          'equipment_subtype_id': 'bodyweight',
          'equipment_family_id': 'bodyweight_calisthenics',
        },
        {
          'equipment_subtype_id': 'barbell',
          'equipment_family_id': 'free_weights',
        },
      ],
    },
    'records': [
      _record(id: 'Push_Up', name: 'Push-Up', muscleRegion: 'pectoralis-major'),
      _record(
        id: 'Barbell_Curl',
        name: 'Barbell Curl',
        muscleRegion: 'biceps-long-head',
        exerciseClass: 'isolation',
        movementPattern: 'joint_action',
        jointAction: 'elbow_flexion',
        equipmentFamily: 'free_weights',
        equipmentSubtype: 'barbell',
        supportingRegion: 'brachioradialis',
      ),
      _record(
        id: 'Back_Extension',
        name: 'Back Extension',
        muscleRegion: 'erector-spinae',
        exerciseClass: 'isolation',
        movementPattern: 'joint_action',
        jointAction: 'trunk_extension',
        bodyArea: 'core',
      ),
      _record(
        id: 'Draft_Curl',
        name: 'Draft Curl',
        muscleRegion: 'biceps-long-head',
        exerciseClass: 'isolation',
        movementPattern: 'joint_action',
        jointAction: 'elbow_flexion',
        equipmentFamily: 'free_weights',
        equipmentSubtype: 'barbell',
        reviewState: 'draft',
      ),
    ],
  };
  final muscleWiki = {
    'review_state': 'approved',
    'groups': [
      for (final group in groups)
        {
          'id': group['group_id'],
          'sort_order': group['sort_order'],
          'display_name': {
            'en': group['display_name_en'],
            'es': group['display_name_es'],
          },
        },
    ],
    'regions': [
      for (final region in regions)
        {
          'id': region['region_id'],
          'sort_order': 1,
          'canonical_name': {
            'en': region['canonical_name_en'],
            'es': region['canonical_name_en'],
          },
          'short_name': {
            'en': region['short_name_en'],
            'es': region['short_name_en'],
          },
        },
    ],
  };
  return _MemoryAssetBundle({
    'assets/data/exercise_catalog.json': jsonEncode(catalog),
    'assets/data/exercise_wiki.json': jsonEncode({
      'review_state': 'approved',
      'exercises': <Object>[],
    }),
    'assets/data/muscle_wiki.json': jsonEncode(muscleWiki),
    'assets/data/wiki_terms.json': jsonEncode({
      'review_state': 'approved',
      'terms': <Object>[],
    }),
  });
}

Future<List<String>> _ids(
  AssetExerciseDataSource source,
  ExerciseLibraryQuery query,
) async {
  final results = await source.watchExercises(query).first;
  return [for (final result in results) result.id];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('canonical muscle-group query filter', () {
    late AssetExerciseDataSource source;

    setUp(() {
      source = AssetExerciseDataSource(bundle: _syntheticBundle());
    });

    test(
      'targets-only default matches target groups and withholds drafts',
      () async {
        expect(
          await _ids(
            source,
            const ExerciseLibraryQuery(locale: 'en', muscleGroupIds: {'chest'}),
          ),
          ['Push_Up'],
        );
        expect(
          await _ids(
            source,
            const ExerciseLibraryQuery(
              locale: 'en',
              muscleGroupIds: {'biceps'},
            ),
          ),
          ['Barbell_Curl'],
        );
        expect(
          await _ids(
            source,
            const ExerciseLibraryQuery(
              locale: 'en',
              muscleGroupIds: {'lower-back'},
            ),
          ),
          ['Back_Extension'],
        );
        expect(
          await _ids(
            source,
            const ExerciseLibraryQuery(
              locale: 'en',
              muscleGroupIds: {'forearms'},
            ),
          ),
          isEmpty,
        );
        expect(
          await _ids(
            source,
            const ExerciseLibraryQuery(
              locale: 'en',
              muscleGroupIds: {'not-a-group'},
            ),
          ),
          isEmpty,
        );
      },
    );

    test(
      'supporting semantics are opt-in and OR within the group set',
      () async {
        expect(
          await _ids(
            source,
            const ExerciseLibraryQuery(
              locale: 'en',
              muscleGroupIds: {'forearms'},
              muscleGroupMatch: MuscleGroupMatch.targetsAndSupporting,
            ),
          ),
          ['Barbell_Curl'],
        );
        expect(
          await _ids(
            source,
            const ExerciseLibraryQuery(
              locale: 'en',
              muscleGroupIds: {'biceps'},
              muscleGroupMatch: MuscleGroupMatch.targetsAndSupporting,
            ),
          ),
          ['Barbell_Curl'],
        );
        expect(
          await _ids(
            source,
            const ExerciseLibraryQuery(
              locale: 'en',
              muscleGroupIds: {'chest', 'biceps'},
            ),
          ),
          ['Push_Up', 'Barbell_Curl'],
        );
        expect(
          await _ids(
            source,
            const ExerciseLibraryQuery(
              locale: 'en',
              muscleGroupIds: {'chest', 'biceps'},
              limit: 1,
            ),
          ),
          ['Push_Up'],
        );
      },
    );

    test('muscle filter composes with search, class, and equipment', () async {
      expect(
        await _ids(
          source,
          const ExerciseLibraryQuery(
            locale: 'en',
            searchText: 'curl',
            muscleGroupIds: {'forearms'},
          ),
        ),
        isEmpty,
      );
      expect(
        await _ids(
          source,
          const ExerciseLibraryQuery(
            locale: 'en',
            searchText: 'curl',
            muscleGroupIds: {'forearms'},
            muscleGroupMatch: MuscleGroupMatch.targetsAndSupporting,
          ),
        ),
        ['Barbell_Curl'],
      );
      expect(
        await _ids(
          source,
          const ExerciseLibraryQuery(
            locale: 'en',
            classes: {ExerciseClass.isolation},
            muscleGroupIds: {'chest'},
          ),
        ),
        isEmpty,
      );
      expect(
        await _ids(
          source,
          const ExerciseLibraryQuery(
            locale: 'en',
            equipmentFamilyIds: {'free_weights'},
            muscleGroupIds: {'chest'},
          ),
        ),
        isEmpty,
      );
      expect(
        await _ids(
          source,
          const ExerciseLibraryQuery(
            locale: 'en',
            equipmentFamilyIds: {'free_weights'},
            muscleGroupIds: {'biceps'},
          ),
        ),
        ['Barbell_Curl'],
      );
    });
  });

  test(
    'approved 897-exercise assets filter by canonical muscle group',
    () async {
      final source = AssetExerciseDataSource();

      final chest = await source
          .watchExercises(
            const ExerciseLibraryQuery(locale: 'en', muscleGroupIds: {'chest'}),
          )
          .first;
      expect(chest, isNotEmpty);
      expect(
        chest.every(
          (exercise) => exercise.targetMuscleGroupIds.contains('chest'),
        ),
        isTrue,
      );
      expect(
        chest.any(
          (exercise) => exercise.id == 'Barbell_Bench_Press_-_Medium_Grip',
        ),
        isTrue,
      );

      final forearmsTargets = await source
          .watchExercises(
            const ExerciseLibraryQuery(
              locale: 'en',
              muscleGroupIds: {'forearms'},
            ),
          )
          .first;
      final forearmsAny = await source
          .watchExercises(
            const ExerciseLibraryQuery(
              locale: 'en',
              muscleGroupIds: {'forearms'},
              muscleGroupMatch: MuscleGroupMatch.targetsAndSupporting,
            ),
          )
          .first;
      expect(
        forearmsTargets.every(
          (exercise) => exercise.targetMuscleGroupIds.contains('forearms'),
        ),
        isTrue,
      );
      expect(
        forearmsAny.every(
          (exercise) =>
              exercise.targetMuscleGroupIds.contains('forearms') ||
              exercise.supportingMuscleGroupIds.contains('forearms'),
        ),
        isTrue,
      );
      expect(
        forearmsAny.any((exercise) => exercise.id == 'Barbell_Curl'),
        isTrue,
      );
      expect(
        forearmsTargets.any((exercise) => exercise.id == 'Barbell_Curl'),
        isFalse,
      );
      expect(forearmsAny.length, greaterThan(forearmsTargets.length));

      for (final groupId in ['ribs', 'tendons']) {
        expect(
          await source
              .watchExercises(
                ExerciseLibraryQuery(locale: 'en', muscleGroupIds: {groupId}),
              )
              .first,
          isEmpty,
          reason: '$groupId has no approved exercise mapping yet',
        );
      }
      expect(
        await source
            .watchExercises(
              const ExerciseLibraryQuery(
                locale: 'en',
                muscleGroupIds: {'made-up-muscle'},
              ),
            )
            .first,
        isEmpty,
      );
    },
  );

  test(
    'group visual metadata mirrors the 24 canonical groups and assets',
    () async {
      final source = AssetExerciseDataSource();
      final catalog = await source.readCatalog(locale: 'en');
      expect(catalog.muscleGroups, hasLength(24));
      expect(
        muscleGroupVisuals.keys.toSet(),
        catalog.muscleGroups.map((group) => group.id).toSet(),
      );
      expect(
        catalog.muscleGroups
            .where((group) => !muscleGroupVisuals[group.id]!.hasBodyLayer)
            .map((group) => group.id)
            .toSet(),
        {'lower-back', 'ribs', 'serratus'},
      );

      String dimensions(String svg) {
        final match = RegExp(r'width="(\d+)" height="(\d+)"').firstMatch(svg)!;
        return '${match.group(1)}x${match.group(2)}';
      }

      final baseDimensions = {
        for (final view in MuscleBodyView.values)
          view: dimensions(File(muscleBodyBaseAsset(view)).readAsStringSync()),
      };
      for (final group in catalog.muscleGroups) {
        final meta = muscleGroupVisuals[group.id]!;
        expect(meta.id, group.id);
        final illustration = File(meta.illustrationAsset);
        final layer = File(meta.layerAsset);
        expect(illustration.existsSync(), isTrue, reason: group.id);
        expect(layer.existsSync(), isTrue, reason: group.id);
        expect(
          dimensions(illustration.readAsStringSync()),
          baseDimensions[meta.view],
          reason: '${group.id} illustration view',
        );
        final layerText = layer.readAsStringSync();
        expect(
          dimensions(layerText),
          baseDimensions[meta.view],
          reason: '${group.id} layer view',
        );
        expect(
          layerText.contains('<path'),
          meta.hasBodyLayer,
          reason: '${group.id} layer availability',
        );
      }
    },
  );
}
