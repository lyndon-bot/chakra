import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/asset_exercise_data_source.dart';
import 'package:zen_monkey/data/repositories/exercise_library_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_reference_catalog.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/features/workout/quick_workout.dart';
import 'package:zen_monkey/features/workout/quick_workout_sheet.dart';
import 'package:zen_monkey/features/workout/workout_vocabulary.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

final class _FailOnceLibrary implements ExerciseLibraryRepository {
  _FailOnceLibrary(this.inner);

  final ExerciseLibraryRepository inner;
  int watchCalls = 0;

  @override
  Stream<List<ExerciseSummary>> watchExercises(ExerciseLibraryQuery query) {
    watchCalls++;
    if (watchCalls == 1) {
      return Stream<List<ExerciseSummary>>.error(
        StateError('library unavailable'),
      );
    }
    return inner.watchExercises(query);
  }

  @override
  Future<ExerciseDetail?> readExercise(
    String exerciseId, {
    required String locale,
  }) => inner.readExercise(exerciseId, locale: locale);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApprovedExerciseCatalogData catalogData;
  late TaxonomyCatalog catalog;
  late WorkoutVocabulary vocabulary;
  late AssetExerciseDataSource library;

  setUpAll(() async {
    final loader = AssetExerciseDataSource();
    catalogData = await loader.load();
    catalog = await loader.readCatalog(locale: 'en');
    vocabulary = await WorkoutVocabulary.load();
  });

  setUp(() {
    library = AssetExerciseDataSource(preloadedData: catalogData);
  });

  Future<void> pumpSheet(
    WidgetTester tester, {
    ExerciseLibraryRepository? source,
    required ValueChanged<List<QuickExerciseTarget>> onStart,
    required VoidCallback onStartEmpty,
    double textScale = 1.0,
    EdgeInsets viewInsets = EdgeInsets.zero,
    bool disableAnimations = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(430, 932));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(430, 932),
            textScaler: TextScaler.linear(textScale),
            viewInsets: viewInsets,
            disableAnimations: disableAnimations,
          ),
          child: Scaffold(
            body: QuickWorkoutSheet(
              library: source ?? library,
              catalog: catalog,
              vocabulary: vocabulary,
              locale: 'en',
              onStart: onStart,
              onStartEmpty: onStartEmpty,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> searchAndTapExercise(
    WidgetTester tester, {
    required String search,
    required String exerciseId,
  }) async {
    await tester.enterText(
      find.byKey(const ValueKey('workout.library.search')),
      search,
    );
    await tester.pumpAndSettle();
    final card = find.byKey(ValueKey('workout.exercise.$exerciseId'));
    if (card.evaluate().isEmpty) {
      final scrollable = find
          .descendant(
            of: find.byKey(const ValueKey('workout.library.scroll')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        card,
        160,
        scrollable: scrollable,
        maxScrolls: 80,
      );
    }
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'selection toggles, target steppers/reps update summary, Start sends payload',
    (tester) async {
      List<QuickExerciseTarget>? started;
      var emptyStarts = 0;
      await pumpSheet(
        tester,
        onStart: (targets) => started = targets,
        onStartEmpty: () => emptyStarts++,
      );

      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('workout.quick.summary')))
            .data,
        '0 exercises · 0 target sets',
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('workout.quick.start')),
            )
            .onPressed,
        isNull,
      );

      await searchAndTapExercise(
        tester,
        search: 'barbell curl',
        exerciseId: 'Barbell_Curl',
      );

      expect(
        find.byKey(const ValueKey('workout.quick.selected.Barbell_Curl')),
        findsOneWidget,
      );
      expect(find.byType(Checkbox), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('workout.quick.summary')))
            .data,
        '1 exercise · 3 target sets',
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('workout.quick.start')),
            )
            .onPressed,
        isNotNull,
      );

      await tester.tap(
        find.byKey(const ValueKey('workout.quick.sets_plus.Barbell_Curl')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('workout.quick.sets_plus.Barbell_Curl')),
      );
      await tester.pump();
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey('workout.quick.sets_value.Barbell_Curl'),
              ),
            )
            .data,
        '5',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('workout.quick.summary')))
            .data,
        '1 exercise · 5 target sets',
      );
      await tester.enterText(
        find.byKey(const ValueKey('workout.quick.reps.Barbell_Curl')),
        '99',
      );
      await tester.pump();
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('workout.quick.reps.Barbell_Curl')),
            )
            .controller!
            .text,
        isEmpty,
      );
      await tester.enterText(
        find.byKey(const ValueKey('workout.quick.reps.Barbell_Curl')),
        '12',
      );
      await tester.pump();

      // Tapping the same exercise row again toggles it off and disables Start.
      final card = find.byKey(const ValueKey('workout.exercise.Barbell_Curl'));
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('workout.quick.selected.Barbell_Curl')),
        findsNothing,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('workout.quick.summary')))
            .data,
        '0 exercises · 0 target sets',
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('workout.quick.start')),
            )
            .onPressed,
        isNull,
      );

      // Re-selecting starts from the defaults again (3 sets, blank reps).
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(
              find.byKey(
                const ValueKey('workout.quick.sets_value.Barbell_Curl'),
              ),
            )
            .data,
        '3',
      );
      await tester.tap(
        find.byKey(const ValueKey('workout.quick.sets_plus.Barbell_Curl')),
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('workout.quick.sets_plus.Barbell_Curl')),
      );
      await tester.pump();
      await tester.enterText(
        find.byKey(const ValueKey('workout.quick.reps.Barbell_Curl')),
        '10',
      );
      await tester.pump();

      await searchAndTapExercise(tester, search: 'plank', exerciseId: 'Plank');
      final plankPlus = find.byKey(
        const ValueKey('workout.quick.sets_plus.Plank'),
      );
      await tester.ensureVisible(plankPlus);
      await tester.pumpAndSettle();
      await tester.tap(plankPlus);
      await tester.pump();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('workout.quick.summary')))
            .data,
        '2 exercises · 9 target sets',
      );

      await tester.tap(find.byKey(const ValueKey('workout.quick.start')));
      await tester.pump();
      expect(started, const [
        QuickExerciseTarget(
          exerciseId: 'Barbell_Curl',
          targetSets: 5,
          targetReps: 10,
        ),
        QuickExerciseTarget(exerciseId: 'Plank', targetSets: 4),
      ]);
      expect(emptyStarts, 0);
    },
  );

  testWidgets(
    'empty selection, empty search, and the secondary empty-workout action',
    (tester) async {
      List<QuickExerciseTarget>? started;
      var emptyStarts = 0;
      await pumpSheet(
        tester,
        onStart: (targets) => started = targets,
        onStartEmpty: () => emptyStarts++,
      );

      await tester.tap(find.byKey(const ValueKey('workout.quick.start_empty')));
      await tester.pump();
      expect(emptyStarts, 1);
      expect(started, isNull);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('workout.quick.start')),
            )
            .onPressed,
        isNull,
      );

      await tester.enterText(
        find.byKey(const ValueKey('workout.library.search')),
        'zzzzzz-no-such-exercise',
      );
      await tester.pumpAndSettle();
      expect(
        find.text('No approved exercises match these filters.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('workout.quick.start')),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets('library failure shows an honest state and Retry reloads', (
    tester,
  ) async {
    final failing = _FailOnceLibrary(library);
    await pumpSheet(
      tester,
      source: failing,
      onStart: (_) {},
      onStartEmpty: () {},
    );
    expect(
      find.text('The exercise library could not be read.'),
      findsOneWidget,
    );
    expect(failing.watchCalls, 1);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(failing.watchCalls, 2);
    expect(find.text('The exercise library could not be read.'), findsNothing);
    expect(
      find.byKey(const ValueKey('workout.library.search')),
      findsOneWidget,
    );
  });

  testWidgets(
    'large text, keyboard inset, 48dp targets, live summary, and checkbox semantics',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpSheet(
        tester,
        onStart: (_) {},
        onStartEmpty: () {},
        textScale: 2.0,
        viewInsets: const EdgeInsets.only(bottom: 160),
        disableAnimations: true,
      );

      await searchAndTapExercise(
        tester,
        search: 'barbell curl',
        exerciseId: 'Barbell_Curl',
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('workout.quick.start')), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('workout.quick.start')),
            )
            .onPressed,
        isNotNull,
      );

      final plus = tester.getSize(
        find.byKey(const ValueKey('workout.quick.sets_plus.Barbell_Curl')),
      );
      final minus = tester.getSize(
        find.byKey(const ValueKey('workout.quick.sets_minus.Barbell_Curl')),
      );
      expect(plus.height, greaterThanOrEqualTo(48));
      expect(plus.width, greaterThanOrEqualTo(48));
      expect(minus.height, greaterThanOrEqualTo(48));

      final summarySemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(const ValueKey('workout.quick.summary')),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(summarySemantics.properties.liveRegion, isTrue);

      final checkboxSemantics = tester.widget<Semantics>(
        find
            .ancestor(
              of: find.byKey(
                const ValueKey('workout.quick.selected_checkbox.Barbell_Curl'),
              ),
              matching: find.byType(Semantics),
            )
            .first,
      );
      expect(checkboxSemantics.properties.checked, isTrue);
      expect(checkboxSemantics.properties.label, 'Selected: Barbell Curl');
      semantics.dispose();
    },
  );

  testWidgets(
    'modal sheet uses the reduced-motion transition and returns empty selection',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 932));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      List<QuickExerciseTarget>? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildZenTheme(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(430, 932),
              disableAnimations: true,
            ),
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FilledButton(
                    key: const ValueKey('open.quick.sheet'),
                    onPressed: () async {
                      result = await showQuickWorkoutSheet(
                        context,
                        library: library,
                        catalog: catalog,
                        vocabulary: vocabulary,
                        locale: 'en',
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('open.quick.sheet')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(find.byKey(const ValueKey('workout.quick.sheet')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('workout.quick.start_empty')));
      await tester.pumpAndSettle();
      expect(result, isEmpty);
    },
  );
}
