import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/app_database.dart' as db;
import 'package:zen_monkey/data/repositories/drift_meal_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/features/nutrition/nutrition_module_page.dart';
import 'package:zen_monkey/features/nutrition/nutrition_widgets.dart';
import 'package:zen_monkey/theme/zen_tokens.dart';

import 'support/meal_test_support.dart';

class _ThrowingMealRepository implements MealRepository {
  @override
  Stream<List<MealLog>> watchMeals({required LocalDateRange range}) =>
      Stream<List<MealLog>>.error(StateError('synthetic local read failure'));

  @override
  Future<MealLog?> readMeal(int mealId) async => null;

  @override
  Future<int> logMeal(MealLogDraft draft) async => 1;

  @override
  Future<void> updateMeal(int mealId, MealLogDraft draft) async {}

  @override
  Future<void> deleteMeal(int mealId) async {}
}

void main() {
  setUpAll(configureMealTestSqlite);

  late db.AppDatabase database;
  late FixedMealLocalDayService localDay;
  late DriftMealRepository repository;

  setUp(() {
    database = mealMemoryDatabase();
    localDay = FixedMealLocalDayService();
    repository = DriftMealRepository(database, localDay);
  });

  Widget buildModule() {
    return MaterialApp(
      theme: buildZenTheme(),
      home: Scaffold(
        body: NutritionModulePage(
          mealRepository: repository,
          localDayService: localDay,
        ),
      ),
    );
  }

  Future<void> tapKey(WidgetTester tester, Key key) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enterKey(WidgetTester tester, Key key, String value) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.enterText(finder, value);
    await tester.pump();
  }

  void expectNoForbiddenCopy(WidgetTester tester) {
    final copy = tester
        .widgetList<Text>(find.byType(Text))
        .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
        .join(' ')
        .toLowerCase();
    for (final word in ['calorie', 'calories', 'kcal', 'macro', 'gram']) {
      expect(
        copy.contains(word),
        isFalse,
        reason: 'UI copy must not mention "$word"',
      );
    }
    expect(
      copy.contains('weight'),
      isFalse,
      reason: 'UI copy must not mention "weight"',
    );
  }

  Future<void> disposeModule(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 10));
  }

  test('meal color visuals pair label, token, and distinct shape', () {
    expect(
      MealColor.values.map((color) => color.displayLabel).toSet(),
      hasLength(5),
    );
    expect(
      MealColor.values.map((color) => color.shapeIcon).toSet(),
      hasLength(5),
    );
    expect(
      MealColor.values.map((color) => color.swatchColor).toSet(),
      hasLength(5),
    );
    expect(MealColor.red.displayLabel, 'Red foods');
    expect(MealColor.orangeYellow.displayLabel, 'Orange / yellow foods');
    expect(MealColor.bluePurple.displayLabel, 'Blue / purple foods');
    expect(processingLevelLabel(null), 'Not set');
    expect(mealQualityRatingLabel(null), 'Not set');
    expect(proteinSourceQualityLabel(null), 'Not set');
  });

  testWidgets('empty state, log, edit, and delete meal flow', (tester) async {
    await tester.pumpWidget(buildModule());
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('daily-summary-empty')), findsOneWidget);
    expect(find.byKey(const Key('empty-meals-card')), findsOneWidget);
    expect(find.text('Nothing logged yet'), findsWidgets);
    expect(find.byKey(const Key('daily-summary')), findsOneWidget);
    expectNoForbiddenCopy(tester);

    await tapKey(tester, const Key('add-meal-button'));
    expect(find.text('Add meal'), findsOneWidget);
    expect(find.text('Save meal'), findsOneWidget);

    final redChip = tester.widget<FilterChip>(
      find.byKey(const Key('color-chip-red')),
    );
    expect((redChip.label as Text).data, 'Red foods');
    expect(redChip.avatar, isA<MealColorSwatch>());
    expect(redChip.selected, isFalse);

    await tapKey(tester, const Key('color-chip-red'));
    await tapKey(tester, const Key('color-chip-green'));
    await tapKey(tester, const Key('color-chip-bluePurple'));
    await tapKey(tester, const Key('processing-chip-whole'));
    await tapKey(tester, const Key('fiber-chip-high'));
    await tapKey(tester, const Key('protein-chip-mixed'));
    await tapKey(tester, const Key('water-chip-medium'));
    await enterKey(tester, const Key('meal-type-field'), 'Breakfast');
    await enterKey(tester, const Key('meal-notes-field'), 'Synthetic bowl');
    await tapKey(tester, const Key('save-meal-button'));
    await tester.pumpAndSettle();

    final rows = await database.select(database.mealLogs).get();
    expect(rows, hasLength(1));
    final savedId = rows.single.id;
    final saved = await repository.readMeal(savedId);
    expect(saved, isNotNull);
    final savedMeal = saved!;
    expect(savedMeal.mealType, 'Breakfast');
    expect(savedMeal.colors, {
      MealColor.red,
      MealColor.green,
      MealColor.bluePurple,
    });
    expect(savedMeal.processingLevel, ProcessingLevel.whole);
    expect(savedMeal.fiberRichness, MealQualityRating.high);
    expect(savedMeal.proteinSourceQuality, ProteinSourceQuality.mixed);
    expect(savedMeal.waterContent, MealQualityRating.medium);
    expect(savedMeal.notes, 'Synthetic bowl');
    expect(savedMeal.localDate, mealTestDate);
    expect(savedMeal.origin, RecordOrigin.manual);
    expect(savedMeal.occurredAtUtc, mealTestNowUtc);
    expect(savedMeal.createdAtUtc, mealTestNowUtc);
    expect(savedMeal.updatedAtUtc, mealTestNowUtc);

    expect(find.text('3.0 colors / meal'), findsOneWidget);
    expect(find.text('1 of 1'), findsOneWidget);
    expect(find.text('Breakfast'), findsOneWidget);
    expect(find.text('Red foods'), findsOneWidget);
    expect(find.text('Whole · 1'), findsOneWidget);
    expect(find.text('Whole'), findsOneWidget);
    expect(find.text('Fiber richness'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Synthetic bowl'), findsOneWidget);
    expectNoForbiddenCopy(tester);

    await tapKey(tester, Key('edit-meal-${savedMeal.id}'));
    expect(find.text('Edit meal'), findsOneWidget);
    final selectedBlue = tester.widget<FilterChip>(
      find.byKey(const Key('color-chip-bluePurple')),
    );
    expect(selectedBlue.selected, isTrue);

    await tapKey(tester, const Key('color-chip-bluePurple'));
    await tapKey(tester, const Key('processing-chip-minimally-processed'));
    await tapKey(tester, const Key('fiber-chip-medium'));
    await enterKey(tester, const Key('meal-notes-field'), 'Updated note');
    await tapKey(tester, const Key('save-meal-button'));
    await tester.pumpAndSettle();

    final updated = await repository.readMeal(savedId);
    expect(updated, isNotNull);
    expect(updated!.id, savedId);
    final updatedMeal = updated;
    expect(updatedMeal.colors, {MealColor.red, MealColor.green});
    expect(updatedMeal.processingLevel, ProcessingLevel.minimallyProcessed);
    expect(updatedMeal.fiberRichness, MealQualityRating.medium);
    expect(updatedMeal.proteinSourceQuality, ProteinSourceQuality.mixed);
    expect(updatedMeal.waterContent, MealQualityRating.medium);
    expect(updatedMeal.notes, 'Updated note');
    expect(updatedMeal.mealType, 'Breakfast');
    expect(updatedMeal.createdAtUtc, savedMeal.createdAtUtc);
    expect(updatedMeal.localDate, mealTestDate);

    expect(find.text('2.0 colors / meal'), findsOneWidget);
    expect(find.text('0 of 1'), findsOneWidget);
    expect(find.text('Minimally processed · 1'), findsOneWidget);
    expect(find.text('Updated note'), findsOneWidget);
    expectNoForbiddenCopy(tester);

    await tapKey(tester, Key('delete-meal-${savedMeal.id}'));
    expect(find.text('Delete this meal?'), findsOneWidget);
    await tapKey(tester, const Key('confirm-delete-button'));
    await tester.pumpAndSettle();

    expect(await repository.readMeal(savedId), isNull);
    expect(find.byKey(const Key('daily-summary-empty')), findsOneWidget);
    expect(find.byKey(const Key('empty-meals-card')), findsOneWidget);
    await disposeModule(tester);
  });

  testWidgets('unknown colors stay neutral and imported rows are excluded', (
    tester,
  ) async {
    final importedId = await repository.logMeal(
      mealDraft(
        mealType: 'Imported lunch',
        colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
        processingLevel: ProcessingLevel.whole,
        origin: RecordOrigin.imported,
      ),
    );

    await tester.pumpWidget(buildModule());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('daily-summary-empty')), findsOneWidget);
    expect(find.byKey(const Key('imported-excluded-note')), findsOneWidget);

    // Log a manual meal through the UI without colors or processing; unknown
    // values must be saved as null/empty rather than defaulted.
    await tapKey(tester, const Key('add-meal-button'));
    await tapKey(tester, const Key('save-meal-button'));
    await tester.pumpAndSettle();

    final rows = await database.select(database.mealLogs).get();
    final manualId = rows.singleWhere((row) => row.origin == 'manual').id;
    final manualMeal = await repository.readMeal(manualId);
    expect(manualMeal, isNotNull);
    expect(manualMeal!.colors, isEmpty);
    expect(manualMeal.processingLevel, isNull);
    expect(manualMeal.notes, isNull);
    expect(manualMeal.origin, RecordOrigin.manual);

    expect(find.byKey(const Key('color-data-unknown')), findsOneWidget);
    expect(find.byKey(const Key('diversity-value')), findsNothing);
    expect(find.byKey(const Key('three-color-value')), findsNothing);
    expect(find.textContaining('3.0 colors'), findsNothing);
    expect(find.byKey(const Key('imported-excluded-note')), findsOneWidget);
    expect(find.textContaining('1 imported entry'), findsOneWidget);

    expect(find.byKey(Key('meal-$manualId-colors-unknown')), findsOneWidget);
    expect(find.text('Colors not logged'), findsOneWidget);
    expect(find.byKey(Key('meal-$manualId-processing')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(Key('meal-$manualId-processing'))).data,
      'Not set',
    );
    expect(find.byKey(const Key('processing-count-whole')), findsOneWidget);
    expect(find.text('Whole · 0'), findsOneWidget);
    expect(find.text('Not set · 1'), findsOneWidget);
    expect(find.textContaining('unknown'), findsWidgets);
    expect(find.text('Imported'), findsOneWidget);
    expect(find.text('Imported lunch'), findsOneWidget);
    expect(find.byKey(Key('meal-$importedId-color-red')), findsOneWidget);
    expectNoForbiddenCopy(tester);
    await disposeModule(tester);
  });

  testWidgets('day navigation moves to prior days and returns to today', (
    tester,
  ) async {
    await tester.pumpWidget(buildModule());
    await tester.pumpAndSettle();

    expect(find.text('December 30, 2026'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    final next = tester.widget<IconButton>(
      find.byKey(const Key('next-day-button')),
    );
    expect(next.onPressed, isNull);

    await tapKey(tester, const Key('previous-day-button'));
    expect(find.text('December 29, 2026'), findsOneWidget);
    expect(find.byKey(const Key('daily-summary-empty')), findsOneWidget);
    expect(find.byKey(const Key('empty-meals-card')), findsOneWidget);
    final enabledNext = tester.widget<IconButton>(
      find.byKey(const Key('next-day-button')),
    );
    expect(enabledNext.onPressed, isNotNull);

    await tapKey(tester, const Key('today-button'));
    expect(find.text('December 30, 2026'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    await disposeModule(tester);
  });

  testWidgets('load failure shows a recoverable neutral error state', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildZenTheme(),
        home: Scaffold(
          body: NutritionModulePage(
            mealRepository: _ThrowingMealRepository(),
            localDayService: localDay,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('meals-load-error')), findsOneWidget);
    expect(
      find.text('Meals could not be loaded from this device.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('retry-meals-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('meals-load-error')), findsOneWidget);
  });
}
