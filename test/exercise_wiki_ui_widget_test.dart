import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_wiki_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_library_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_types.dart';
import 'package:zen_monkey/data/repositories/exercise_wiki_repository.dart';
import 'package:zen_monkey/data/repositories/localization_repository.dart';
import 'package:zen_monkey/features/charts/chart_copy.dart';
import 'package:zen_monkey/features/charts/chart_data.dart';
import 'package:zen_monkey/features/charts/muscle_heatmap.dart';
import 'package:zen_monkey/features/wiki/wiki_badges.dart';
import 'package:zen_monkey/features/wiki/wiki_copy.dart';
import 'package:zen_monkey/features/wiki/wiki_linked_text.dart';
import 'package:zen_monkey/features/wiki/wiki_views.dart';
import 'package:zen_monkey/features/workout/exercise_library_page.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'chart_test_support.dart';

final class _StubWikiRepository implements ExerciseWikiRepository {
  _StubWikiRepository(this.entry);

  final ExerciseWikiEntry? entry;

  @override
  Future<ExerciseWikiEntry?> readExerciseWiki(
    String exerciseId, {
    required String locale,
  }) async => entry;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError('Stub only implements readExerciseWiki');
  }
}

ExerciseWikiEntry _stubEntry() {
  final summary = ExerciseSummary(
    id: 'Stub_Exercise',
    name: const LocalizedValue(
      key: 'wiki.exercise.stub.name',
      text: 'Stub Exercise',
      locale: 'en',
      usedFallback: true,
    ),
    summary: null,
    exerciseClass: ExerciseClass.compound,
    trainingCategory: TrainingCategory.strength,
    movementPattern: MovementPattern.horizontalPush,
    jointAction: null,
    primaryEquipmentSubtypeId: 'bodyweight',
    primaryEquipmentFamilyId: 'bodyweight_calisthenics',
    equipmentSubtypeIds: const ['bodyweight'],
    bodyAreaIds: const ['upper_body'],
    targetMuscleGroupIds: const {},
    supportingMuscleGroupIds: const {},
    lastReviewed: null,
  );
  return ExerciseWikiEntry(
    exercise: ExerciseDetail(
      summary: summary,
      techniqueSummary: const LocalizedValue(
        key: 'wiki.exercise.stub.technique',
        text: '',
        locale: 'en',
        usedFallback: false,
      ),
      muscleContributions: const [],
      equipmentVariants: const [],
      sourceTokens: const [],
    ),
    claims: const [],
    reviewState: 'approved',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApprovedExerciseCatalogData catalogData;
  late AssetExerciseDataSource exerciseData;
  late TaxonomyCatalog catalogEn;
  late WorkoutVocabulary vocabulary;
  late AssetExerciseWikiRepository wiki;

  setUpAll(() async {
    final loader = AssetExerciseDataSource();
    catalogData = await loader.load();
    catalogEn = await loader.readCatalog(locale: 'en');
    vocabulary = await WorkoutVocabulary.load();
    exerciseData = AssetExerciseDataSource(preloadedData: catalogData);
    wiki = AssetExerciseWikiRepository(library: exerciseData);
    // Warm the accepted-asset futures so widget tests only await resolved data.
    await exerciseData.readExercise('Barbell_Curl', locale: 'en');
    await exerciseData
        .watchExercises(const ExerciseLibraryQuery(locale: 'en', limit: 1))
        .first;
    await wiki.readTerms(locale: 'en');
    await wiki.readExerciseWiki('Barbell_Curl', locale: 'en');
    await wiki.readHotlinkAliases(locale: 'es');
    await wiki.readHotlinkAliases(locale: 'en');
  });

  void configureView(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    await tester.pumpAndSettle();
  }

  Future<void> pumpApp(WidgetTester tester, Widget home) async {
    configureView(tester);
    await tester.pumpWidget(MaterialApp(theme: buildZenTheme(), home: home));
    await settle(tester);
  }

  testWidgets(
    'exercise wiki sheet shows approved detail, claims, citations, nav, and back',
    (tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                key: const ValueKey('open-wiki'),
                onPressed: () => showExerciseWikiSheet(
                  context,
                  repository: wiki,
                  catalog: catalogEn,
                  vocabulary: vocabulary,
                  exerciseId: 'Barbell_Curl',
                  locale: 'en',
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('open-wiki')));
      await settle(tester);

      final entry = await tester.runAsync(
        () => wiki.readExerciseWiki('Barbell_Curl', locale: 'en'),
      );
      expect(entry, isNotNull);
      expect(find.text('Exercise wiki'), findsOneWidget);
      expect(find.text('Barbell Curl'), findsAtLeastNWidgets(1));
      expect(find.text('Isolation'), findsAtLeastNWidgets(1));
      expect(find.text('Free weights'), findsAtLeastNWidgets(1));
      expect(find.text('E4 · Insufficient'), findsAtLeastNWidgets(1));
      expect(find.text('Evidence claims'), findsOneWidget);
      expect(find.text('Summary'), findsWidgets);
      expect(find.text('Technique'), findsWidgets);
      expect(find.text('Canonical muscle mapping'), findsOneWidget);
      expect(find.text('Biceps'), findsAtLeastNWidgets(1));
      expect(
        find.textContaining('founden-bot/muscle-map'),
        findsAtLeastNWidgets(1),
      );
      expect(find.textContaining('2026-12-30'), findsWidgets);
      expect(
        find.text(entry!.claims.first.citations.first.title),
        findsWidgets,
      );

      final groupChip = find.byKey(const ValueKey('wiki.link.group.biceps'));
      await tester.ensureVisible(groupChip);
      await settle(tester);
      await tester.tap(groupChip);
      await settle(tester);
      expect(find.text('Muscle group'), findsOneWidget);
      expect(find.text('Member regions'), findsOneWidget);
      expect(find.text('Biceps'), findsAtLeastNWidgets(1));

      final regionRow = find
          .byKey(const ValueKey('wiki.link.region.biceps-long-head'))
          .last;
      await tester.ensureVisible(regionRow);
      await settle(tester);
      await tester.tap(regionRow);
      await settle(tester);
      expect(find.text('Muscle region'), findsOneWidget);
      expect(find.textContaining('Biceps, long head'), findsAtLeastNWidgets(1));

      await tester.tap(
        find.byKey(const ValueKey('wiki.sheet.back.Muscle region')),
      );
      await settle(tester);
      expect(find.text('Muscle region'), findsNothing);
      expect(find.text('Member regions'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('wiki.sheet.back.Muscle group')),
      );
      await settle(tester);
      expect(find.text('Member regions'), findsNothing);
      expect(find.text('Exercise wiki'), findsOneWidget);
    },
  );

  testWidgets(
    'library intro hotlinks open local terms and keep the back path',
    (tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: ExerciseBrowser(
            library: exerciseData,
            catalog: catalogEn,
            vocabulary: vocabulary,
            locale: 'en',
            wikiRepository: wiki,
            onSelect: (_) {},
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('workout.library.wiki_intro')),
        findsOneWidget,
      );
      final supersetLink = find.text('superset');
      expect(supersetLink, findsOneWidget);
      await tester.tap(supersetLink);
      await settle(tester);
      expect(find.text('Glossary term'), findsOneWidget);
      expect(find.text('Superset'), findsWidgets);
      expect(find.text('E4 · Insufficient'), findsAtLeastNWidgets(1));
      expect(find.text('Evidence claims'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('wiki.sheet.back.Glossary term')),
      );
      await settle(tester);
      expect(find.text('Glossary term'), findsNothing);
      expect(
        find.byKey(const ValueKey('workout.library.wiki_intro')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('workout.library.glossary')));
      await settle(tester);
      expect(find.text('Glossary & terms'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('wiki.glossary.search')),
        'bíceps',
      );
      await settle(tester);
      expect(
        find.byKey(const ValueKey('wiki.search.result.muscleGroup.biceps')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('wiki.search.result.muscleGroup.biceps')),
      );
      await settle(tester);
      expect(find.text('Muscle group'), findsAtLeastNWidgets(1));
      expect(find.text('Biceps'), findsAtLeastNWidgets(1));
      expect(find.text('Member regions'), findsOneWidget);
    },
  );

  testWidgets('library header scrolls with results on a short phone viewport', (
    tester,
  ) async {
    configureView(tester);
    tester.view.physicalSize = const Size(1080, 1800);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: Scaffold(
          body: ExerciseBrowser(
            library: exerciseData,
            catalog: catalogEn,
            vocabulary: vocabulary,
            locale: 'en',
            wikiRepository: wiki,
            onSelect: (_) {},
          ),
        ),
      ),
    );
    await settle(tester);

    expect(
      find.byKey(const ValueKey('workout.library.scroll')),
      findsOneWidget,
    );
    final search = find.byKey(const ValueKey('workout.library.search'));
    final before = tester.getTopLeft(search).dy;
    await tester.drag(
      find.byKey(const ValueKey('workout.library.result_count')),
      const Offset(0, -400),
    );
    await settle(tester);
    final after = tester.getTopLeft(search).dy;
    expect(after, lessThan(before - 100));
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith(
              'workout.exercise.',
            ),
      ),
      findsWidgets,
    );
  });

  testWidgets(
    'exercise detail integrates wiki evidence and muscle navigation',
    (tester) async {
      await pumpApp(
        tester,
        ExerciseDetailPage.load(
          library: exerciseData,
          catalog: catalogEn,
          vocabulary: vocabulary,
          locale: 'en',
          wikiRepository: wiki,
          exerciseId: 'Barbell_Curl',
        ),
      );
      expect(find.text('Exercise detail'), findsAtLeastNWidgets(1));
      expect(find.text('Evidence claims'), findsOneWidget);
      expect(find.text('E4 · Insufficient'), findsAtLeastNWidgets(1));
      expect(
        find.byKey(const ValueKey('workout.detail.open_wiki')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('workout.detail.wiki_section')),
        findsOneWidget,
      );

      final regionLink = find.byKey(
        const ValueKey('workout.detail.region.biceps-long-head'),
      );
      await tester.ensureVisible(regionLink);
      await settle(tester);
      await tester.tap(regionLink);
      await settle(tester);
      expect(find.text('Muscle region'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('wiki.sheet.back.Muscle region')),
      );
      await settle(tester);

      final groupChip = find.byKey(
        const ValueKey('workout.detail.group.biceps'),
      );
      await tester.ensureVisible(groupChip);
      await settle(tester);
      await tester.tap(groupChip);
      await settle(tester);
      expect(find.text('Muscle group'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('wiki.sheet.back.Muscle group')),
      );
      await settle(tester);

      final openWiki = find.byKey(const ValueKey('workout.detail.open_wiki'));
      await tester.ensureVisible(openWiki);
      await settle(tester);
      await tester.tap(openWiki);
      await settle(tester);
      expect(find.text('Exercise wiki'), findsOneWidget);
    },
  );

  testWidgets(
    'missing summaries, technique, claims, and translations degrade gracefully',
    (tester) async {
      final stub = _StubWikiRepository(_stubEntry());
      await pumpApp(
        tester,
        Scaffold(
          body: ExerciseWikiView(
            repository: stub,
            catalog: catalogEn,
            vocabulary: vocabulary,
            exerciseId: 'Stub_Exercise',
            locale: 'en',
          ),
        ),
      );
      expect(find.text('Stub Exercise'), findsOneWidget);
      expect(find.text('English fallback'), findsWidgets);
      expect(find.text('No approved summary is available.'), findsOneWidget);
      expect(
        find.text('No approved technique summary is available.'),
        findsOneWidget,
      );
      expect(
        find.text('No approved evidence claims are available.'),
        findsOneWidget,
      );
      expect(find.textContaining('not medical advice'), findsOneWidget);

      final missing = _StubWikiRepository(null);
      await pumpApp(
        tester,
        Scaffold(
          body: ExerciseWikiView(
            repository: missing,
            catalog: catalogEn,
            vocabulary: vocabulary,
            exerciseId: 'Missing',
            locale: 'en',
          ),
        ),
      );
      expect(
        find.text(
          'This wiki entry is not available in the approved local content.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('badges pair color with text, glyphs, and semantics', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    configureView(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final grade in EvidenceGrade.values)
                  WikiEvidenceBadge(grade: grade, copy: const WikiCopy('en')),
                const WikiBodyAreaChip(
                  bodyAreaId: 'upper_body',
                  copy: WikiCopy('en'),
                ),
                const WikiEquipmentFamilyBadge(
                  familyId: 'free_weights',
                  label: 'Free weights',
                ),
                const WikiClassBadge(
                  exerciseClass: ExerciseClass.compound,
                  label: 'Compound',
                ),
                const WikiTissueChip(
                  tissueType: MuscleTissueType.tendon,
                  copy: WikiCopy('en'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('E1 · Strong'), findsOneWidget);
    expect(find.text('E2 · Moderate'), findsOneWidget);
    expect(find.text('E3 · Limited'), findsOneWidget);
    expect(find.text('E4 · Insufficient'), findsOneWidget);
    expect(find.byIcon(Icons.verified_rounded), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.help_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsOneWidget);
    expect(find.text('Upper body'), findsOneWidget);
    expect(find.byIcon(Icons.north_rounded), findsOneWidget);
    expect(find.text('Free weights'), findsOneWidget);
    expect(find.byIcon(Icons.fitness_center), findsAtLeastNWidgets(1));
    expect(find.text('Compound'), findsOneWidget);
    expect(find.byIcon(Icons.hexagon_outlined), findsOneWidget);
    expect(find.text('Tendon'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Evidence grade: E4 · Insufficient'),
      findsOneWidget,
    );
    semantics.dispose();

    // Spanish labels remain paired with the same code + glyph.
    final esSemantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: const Scaffold(
          body: Center(
            child: WikiEvidenceBadge(
              grade: EvidenceGrade.e4,
              copy: WikiCopy('es'),
            ),
          ),
        ),
      ),
    );
    await settle(tester);
    expect(find.text('E4 · Insuficiente'), findsOneWidget);
    expect(find.byIcon(Icons.radio_button_unchecked_rounded), findsOneWidget);
    expect(
      find.bySemanticsLabel('Grado de evidencia: E4 · Insuficiente'),
      findsOneWidget,
    );
    esSemantics.dispose();
  });

  testWidgets('heatmap group cells open canonical muscle-group sheets', (
    tester,
  ) async {
    final data = MuscleHeatmapData.fromInsight(
      insight: heatmapInsight(),
      catalog: catalogEn,
    );
    await pumpApp(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: MuscleHeatmapCard(
              data: data,
              copy: const ChartCopy('en'),
              onOpenMuscleGroup: (groupId) => showMuscleGroupWikiSheet(
                context,
                repository: wiki,
                groupId: groupId,
                locale: 'en',
              ),
            ),
          ),
        ),
      ),
    );
    final chestCell = find.byKey(const ValueKey('charts.heatmap.group.chest'));
    expect(chestCell, findsOneWidget);
    await tester.tap(chestCell);
    await settle(tester);
    expect(find.text('Muscle group'), findsOneWidget);
    expect(find.text('Chest'), findsAtLeastNWidgets(1));
    expect(find.text('Member regions'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('wiki.sheet.back.Muscle group')),
    );
    await settle(tester);
    expect(find.text('Member regions'), findsNothing);
  });

  testWidgets('Spanish hotlink copy opens a local term sheet', (tester) async {
    await pumpApp(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => Padding(
            padding: const EdgeInsets.all(16),
            child: WikiLinkedText(
              text: const WikiCopy('es').text('wiki.library.intro'),
              locale: 'es',
              repository: wiki,
              onOpenAlias: (alias) => openWikiAlias(
                context,
                alias: alias,
                repository: wiki,
                locale: 'es',
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('superserie'), findsOneWidget);
    await tester.tap(find.text('superserie'));
    await settle(tester);
    expect(find.text('Término del glosario'), findsOneWidget);
    expect(find.text('Superserie'), findsWidgets);
  });

  test(
    'wiki UI copy contains no forbidden medical/outcome claims or network code',
    () {
      final forbidden = RegExp(
        r'\b(cure|cures|guarantee|guaranteed|calorie|calories|kcal|'
        r'best exercise|fat burn|burn fat|miracle)\b',
        caseSensitive: false,
      );
      for (final locale in ['en', 'es']) {
        final copy = WikiCopy(locale);
        for (final key in const [
          'wiki.library.intro',
          'wiki.attribution.body',
          'wiki.review_disclosure',
          'wiki.claims.indirect_default',
          'wiki.no_summary',
          'wiki.no_claims',
        ]) {
          expect(
            forbidden.hasMatch(copy.text(key)),
            isFalse,
            reason: '$locale $key contains a forbidden claim',
          );
        }
      }
      final wikiFiles = Directory('lib/features/wiki')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));
      for (final file in wikiFiles) {
        final source = file.readAsStringSync();
        expect(source.contains('Image.network'), isFalse, reason: file.path);
        expect(
          source.contains('SvgPicture.network'),
          isFalse,
          reason: file.path,
        );
        expect(source.contains('HttpClient'), isFalse, reason: file.path);
        expect(source.contains('url_launcher'), isFalse, reason: file.path);
        expect(source.contains("import 'dart:io'"), isFalse, reason: file.path);
      }
    },
  );
}
