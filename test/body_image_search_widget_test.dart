import 'dart:convert';
import 'dart:ui' show SemanticsAction, Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/exercise_library_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/features/workout/exercise_library_page.dart';
import 'package:zen_monkey/features/workout/widgets/muscle_visuals.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';
import 'package:zen_monkey/features/visuals/visual_pass_assets.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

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
      {'region_id': muscleRegion, 'contribution': 1.0},
      if (supportingRegion != null)
        {'region_id': supportingRegion, 'contribution': 0.3},
    ],
    'source_tokens': [
      {'ordinal': 1, 'token': muscleRegion, 'weight': 1.0},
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
      'member_region_ids': ['biceps-long-head'],
      'body_areas': ['upper_body'],
      'sort_order': 2,
    },
    {
      'group_id': 'forearms',
      'display_name_en': 'Forearms',
      'display_name_es': 'Antebrazos',
      'member_region_ids': ['brachioradialis'],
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
    {
      'group_id': 'ribs',
      'display_name_en': 'Ribs',
      'display_name_es': 'Costillas',
      'member_region_ids': ['intercostals'],
      'body_areas': ['upper_body'],
      'sort_order': 5,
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
      'region_id': 'brachioradialis',
      'canonical_name_en': 'Brachioradialis',
      'short_name_en': 'Brachioradialis',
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
    {
      'region_id': 'intercostals',
      'canonical_name_en': 'Intercostals',
      'short_name_en': 'Intercostals',
      'tissue_type': 'muscle',
      'primary_group_id': 'ribs',
      'group_ids': ['ribs'],
      'body_areas': ['upper_body'],
    },
  ];
  final catalog = {
    'review_state': 'approved',
    'taxonomy': {
      'groups': groups,
      'regions': regions,
      'body_area_groups': {
        'upper_body': ['chest', 'biceps', 'forearms', 'ribs'],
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
  return _MemoryAssetBundle({
    'assets/data/exercise_catalog.json': jsonEncode(catalog),
    'assets/data/exercise_wiki.json': jsonEncode({
      'review_state': 'approved',
      'exercises': <Object>[],
    }),
    'assets/data/muscle_wiki.json': jsonEncode({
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
    }),
    'assets/data/wiki_terms.json': jsonEncode({
      'review_state': 'approved',
      'terms': <Object>[],
    }),
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApprovedExerciseCatalogData syntheticData;
  late TaxonomyCatalog syntheticCatalog;
  late TaxonomyCatalog realCatalog;
  late WorkoutVocabulary vocabulary;
  late ExerciseDetail axleDeadlift;

  setUpAll(() async {
    final syntheticLoader = AssetExerciseDataSource(bundle: _syntheticBundle());
    syntheticData = await syntheticLoader.load();
    syntheticCatalog = await syntheticLoader.readCatalog(locale: 'en');

    final realLoader = AssetExerciseDataSource();
    final realData = await realLoader.load();
    realCatalog = await realLoader.readCatalog(locale: 'en');
    vocabulary = await WorkoutVocabulary.load();
    final detailSource = AssetExerciseDataSource(preloadedData: realData);
    axleDeadlift = (await detailSource.readExercise(
      'Axle_Deadlift',
      locale: 'en',
    ))!;
  });

  Future<void> pumpBrowser(
    WidgetTester tester, {
    Size size = const Size(900, 1600),
    double textScale = 1.0,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final source = AssetExerciseDataSource(preloadedData: syntheticData);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: ExerciseBrowser(
            library: source,
            catalog: syntheticCatalog,
            vocabulary: vocabulary,
            locale: 'en',
            onSelect: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  String countText(WidgetTester tester) {
    return tester
        .widget<Text>(
          find.byKey(const ValueKey('workout.library.result_count')),
        )
        .data!;
  }

  Future<void> openMuscleSearch(WidgetTester tester) async {
    await tapVisible(
      tester,
      find.byKey(const ValueKey('workout.library.muscle_search.open')),
    );
    expect(
      find.byKey(const ValueKey('workout.muscle_search.sheet')),
      findsOneWidget,
    );
  }

  testWidgets('sheet filters by group, supports supporting mode, and clears', (
    tester,
  ) async {
    await pumpBrowser(tester);
    expect(countText(tester), '3 exercises');

    await openMuscleSearch(tester);
    final targetsOnly = tester.widget<ChoiceChip>(
      find.byKey(const ValueKey('workout.muscle.match.targets_only')),
    );
    final supporting = tester.widget<ChoiceChip>(
      find.byKey(const ValueKey('workout.muscle.match.targets_and_supporting')),
    );
    expect(targetsOnly.selected, isTrue);
    expect(supporting.selected, isFalse);

    await tapVisible(
      tester,
      find.byKey(const ValueKey('workout.muscle.group.chest')),
    );
    expect(
      find.byKey(const ValueKey('workout.muscle_search.sheet')),
      findsNothing,
    );
    expect(countText(tester), '1 exercises');
    expect(find.textContaining('Muscle filter: Chest'), findsOneWidget);

    await openMuscleSearch(tester);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('workout.muscle.group.forearms')),
    );
    expect(countText(tester), '0 exercises');
    expect(
      find.textContaining(
        'No approved exercises target Forearms with the current filters.',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('workout.library.empty_clear')),
      findsOneWidget,
    );

    await openMuscleSearch(tester);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('workout.muscle.match.targets_and_supporting')),
    );
    expect(
      tester
          .widget<ChoiceChip>(
            find.byKey(
              const ValueKey('workout.muscle.match.targets_and_supporting'),
            ),
          )
          .selected,
      isTrue,
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('workout.muscle.group.forearms')),
    );
    expect(countText(tester), '1 exercises');
    expect(
      find.byKey(const ValueKey('workout.exercise.Barbell_Curl')),
      findsOneWidget,
    );
    expect(
      find.textContaining('Muscle filter: Forearms · Targets + supporting'),
      findsOneWidget,
    );

    await tapVisible(
      tester,
      find.byKey(const ValueKey('workout.library.clear_muscle_filter')),
    );
    expect(countText(tester), '3 exercises');
    expect(
      find.byKey(const ValueKey('workout.library.muscle_filter_chip')),
      findsNothing,
    );
  });

  testWidgets(
    'visual tile semantics, pending-layer note, no-match, and clear',
    (tester) async {
      final handle = tester.ensureSemantics();
      await pumpBrowser(tester);
      await openMuscleSearch(tester);

      final chestTile = find.byKey(
        const ValueKey('workout.muscle.group.chest'),
      );
      final chestNode = tester.getSemantics(chestTile);
      expect(chestNode.label, 'Filter exercises by Chest');
      final chestFlags = chestNode.getSemanticsData().flagsCollection;
      expect(chestFlags.isButton, isTrue);
      expect(chestFlags.isSelected, Tristate.isFalse);
      expect(
        chestNode.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );

      expect(
        find.textContaining('No direct body layer yet: Lower back, Ribs.'),
        findsOneWidget,
      );
      final ribsNode = tester.getSemantics(
        find.byKey(const ValueKey('workout.muscle.group.ribs')),
      );
      expect(ribsNode.label, contains('Ribs'));
      expect(ribsNode.label, contains('Visual body layer pending'));

      await tapVisible(tester, chestTile);
      expect(countText(tester), '1 exercises');
      await openMuscleSearch(tester);
      final selectedChest = tester.getSemantics(
        find.byKey(const ValueKey('workout.muscle.group.chest')),
      );
      expect(
        selectedChest.getSemanticsData().flagsCollection.isSelected,
        Tristate.isTrue,
      );
      expect(selectedChest.label, 'Filter exercises by Chest');
      await tapVisible(
        tester,
        find.byKey(const ValueKey('workout.muscle_search.close')),
      );

      await openMuscleSearch(tester);
      await tapVisible(
        tester,
        find.byKey(const ValueKey('workout.muscle.group.ribs')),
      );
      expect(countText(tester), '0 exercises');
      expect(
        find.textContaining(
          'No approved exercises target Ribs with the current filters.',
        ),
        findsOneWidget,
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('workout.library.empty_clear')),
      );
      expect(countText(tester), '3 exercises');
      expect(
        find.byKey(const ValueKey('workout.library.muscle_filter_chip')),
        findsNothing,
      );
      handle.dispose();
    },
  );

  testWidgets('muscle filter combines with search and clear filters', (
    tester,
  ) async {
    await pumpBrowser(tester);
    await tester.enterText(
      find.byKey(const ValueKey('workout.library.search')),
      'curl',
    );
    await tester.pumpAndSettle();
    expect(countText(tester), '1 exercises');

    await openMuscleSearch(tester);
    await tapVisible(
      tester,
      find.byKey(const ValueKey('workout.muscle.group.forearms')),
    );
    expect(countText(tester), '0 exercises');
    expect(
      find.textContaining(
        'No approved exercises target Forearms with the current filters.',
      ),
      findsOneWidget,
    );

    await tapVisible(
      tester,
      find.byKey(const ValueKey('workout.library.clear_filters')),
    );
    expect(countText(tester), '3 exercises');
    expect(find.textContaining('No approved exercises'), findsNothing);
  });

  testWidgets('body map shows target/supporting and pending-layer notes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: ExerciseDetailPage(
          detail: axleDeadlift,
          catalog: realCatalog,
          vocabulary: vocabulary,
          locale: 'en',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final map = find.byKey(const ValueKey('workout.detail.body_map'));
    await tester.ensureVisible(map);
    await tester.pumpAndSettle();

    expect(find.text('Affected muscle groups'), findsOneWidget);
    expect(find.text('Target'), findsOneWidget);
    expect(find.text('Supporting'), findsOneWidget);
    expect(find.text('No direct body layer yet: Lower back.'), findsOneWidget);

    final handle = tester.ensureSemantics();
    final node = tester.getSemantics(
      find.bySemanticsLabel(RegExp(r'^Affected muscle groups\. Target:')),
    );
    expect(node.label, contains('Target:'));
    expect(node.label, contains('Supporting:'));
    expect(node.label, contains('Lower back'));
    expect(node.label, contains('Forearms'));
    handle.dispose();
  });

  testWidgets('body map semantics list target and supporting group names', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: MuscleBodyMap(
              catalog: realCatalog,
              vocabulary: vocabulary,
              locale: 'en',
              targetGroupIds: const {'biceps'},
              supportingGroupIds: const {'forearms'},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final handle = tester.ensureSemantics();
    final node = tester.getSemantics(
      find.bySemanticsLabel(RegExp('^Affected muscle groups')),
    );
    expect(node.label, contains('Target: Biceps. Supporting: Forearms'));
    expect(find.textContaining('No direct body layer yet'), findsNothing);
    // Front and back bases plus the two front highlight layers from the
    // accepted 2D SVG baseline.
    expect(find.byType(VisualAsset), findsNWidgets(4));
    final bodyAssets = tester
        .widgetList<VisualAsset>(find.byType(VisualAsset))
        .map((asset) => asset.asset)
        .toList();
    expect(bodyAssets.every((asset) => asset.endsWith('.svg')), isTrue);
    expect(bodyAssets, contains('assets/taxonomy/body_front.svg'));
    handle.dispose();
  });

  testWidgets('visual muscle search renders at 200% text scale', (
    tester,
  ) async {
    await pumpBrowser(tester, size: const Size(900, 1800), textScale: 2.0);
    await openMuscleSearch(tester);
    expect(
      find.byKey(const ValueKey('workout.muscle.group.chest')),
      findsOneWidget,
    );
    await tapVisible(
      tester,
      find.byKey(const ValueKey('workout.muscle.group.chest')),
    );
    expect(countText(tester), '1 exercises');
    expect(tester.takeException(), isNull);
  });
}
