import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/features/nutrition/nutrition_domain.dart';

void main() {
  final day = LocalDate(2026, 12, 30);
  final otherDay = LocalDate(2026, 12, 29);
  final now = DateTime.utc(2026, 12, 30, 18);

  MealLog meal({
    required int id,
    Set<MealColor> colors = const {},
    ProcessingLevel? processingLevel,
    RecordOrigin origin = RecordOrigin.manual,
    LocalDate? localDate,
  }) {
    return MealLog(
      id: id,
      mealType: null,
      colors: colors,
      processingLevel: processingLevel,
      wholeFoodRatio: null,
      fiberRichness: null,
      proteinSourceQuality: null,
      waterContent: null,
      notes: null,
      localDate: localDate ?? day,
      occurredAtUtc: now,
      origin: origin,
      createdAtUtc: now,
      updatedAtUtc: now,
    );
  }

  group('MealColorReading', () {
    test('empty colors stay unknown, never zero', () {
      final reading = MealColorReading.fromMeal(meal(id: 1));
      expect(reading.hasColorData, isFalse);
      expect(reading.colorCount, isNull);
      expect(reading.meetsThreeColorTarget, isNull);
    });

    test('counts distinct approved colors and the 3-color target', () {
      final two = MealColorReading.fromMeal(
        meal(id: 2, colors: const {MealColor.red, MealColor.green}),
      );
      expect(two.hasColorData, isTrue);
      expect(two.colorCount, 2);
      expect(two.meetsThreeColorTarget, isFalse);

      final three = MealColorReading.fromMeal(
        meal(
          id: 3,
          colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
        ),
      );
      expect(three.colorCount, 3);
      expect(three.meetsThreeColorTarget, isTrue);

      final five = MealColorReading.fromMeal(
        meal(
          id: 4,
          colors: const {
            MealColor.red,
            MealColor.orangeYellow,
            MealColor.green,
            MealColor.bluePurple,
            MealColor.whiteBrown,
          },
        ),
      );
      expect(five.colorCount, 5);
      expect(five.meetsThreeColorTarget, isTrue);
    });
  });

  group('MealProcessingMix', () {
    test('counts each level and keeps unknown separate', () {
      final mix = MealProcessingMix.fromMeals([
        meal(id: 1, processingLevel: ProcessingLevel.whole),
        meal(id: 2, processingLevel: ProcessingLevel.whole),
        meal(id: 3, processingLevel: ProcessingLevel.minimallyProcessed),
        meal(id: 4, processingLevel: ProcessingLevel.ultraProcessed),
        meal(id: 5),
        meal(id: 6),
      ]);
      expect(mix.whole, 2);
      expect(mix.minimallyProcessed, 1);
      expect(mix.ultraProcessed, 1);
      expect(mix.unknown, 2);
      expect(mix.totalMeals, 6);
      expect(mix.hasKnownProcessing, isTrue);
      expect(mix.countFor(ProcessingLevel.whole), 2);
      expect(mix.countFor(null), 2);
      expect(mix.shareFor(ProcessingLevel.whole), closeTo(2 / 6, 1e-9));
      expect(
        mix.shareFor(ProcessingLevel.ultraProcessed),
        closeTo(1 / 6, 1e-9),
      );
      expect(mix.shareFor(null), closeTo(2 / 6, 1e-9));
    });

    test('empty meal set has null shares and no known processing', () {
      final mix = MealProcessingMix.fromMeals(const []);
      expect(mix.totalMeals, 0);
      expect(mix.hasKnownProcessing, isFalse);
      expect(mix.shareFor(ProcessingLevel.whole), isNull);
      expect(mix.shareFor(null), isNull);
    });
  });

  group('MealDaySummary', () {
    test('computes documented color measures over manual meals only', () {
      final summary = MealDaySummary.fromMeals(
        localDate: day,
        meals: [
          meal(
            id: 1,
            colors: const {
              MealColor.red,
              MealColor.green,
              MealColor.bluePurple,
            },
            processingLevel: ProcessingLevel.whole,
          ),
          meal(id: 2, colors: const {MealColor.red, MealColor.orangeYellow}),
          meal(id: 3, processingLevel: ProcessingLevel.ultraProcessed),
          meal(
            id: 4,
            colors: const {
              MealColor.red,
              MealColor.orangeYellow,
              MealColor.green,
              MealColor.bluePurple,
              MealColor.whiteBrown,
            },
            processingLevel: ProcessingLevel.minimallyProcessed,
          ),
          meal(
            id: 5,
            colors: const {
              MealColor.red,
              MealColor.green,
              MealColor.bluePurple,
            },
            processingLevel: ProcessingLevel.whole,
            origin: RecordOrigin.imported,
          ),
          meal(
            id: 6,
            colors: const {MealColor.red},
            processingLevel: ProcessingLevel.whole,
            localDate: otherDay,
          ),
        ],
      );

      expect(summary.localDate, day);
      expect(summary.manualMealCount, 4);
      expect(summary.importedMealCount, 1);
      expect(summary.hasManualMeals, isTrue);
      expect(summary.hasImportedMeals, isTrue);
      expect(summary.colorTaggedMealCount, 3);
      expect(summary.mealsWithoutColorTags, 1);
      expect(summary.hasColorData, isTrue);
      // (3 + 2 + 5) / 3 = 3.333... -> 3.3 half-up to one decimal.
      expect(summary.meanColorsPerTaggedMeal, 3.3);
      expect(summary.mealsWithThreePlusColors, 2);
      expect(summary.shareWithThreePlusColors, closeTo(2 / 3, 1e-9));
      expect(
        summary.shareOfLoggedMealsWithThreePlusColors,
        closeTo(2 / 4, 1e-9),
      );
      expect(summary.processingMix.whole, 1);
      expect(summary.processingMix.minimallyProcessed, 1);
      expect(summary.processingMix.ultraProcessed, 1);
      expect(summary.processingMix.unknown, 1);
      expect(summary.processingMix.totalMeals, 4);
    });

    test('rounds mean colors half-up to one decimal', () {
      final summary = MealDaySummary.fromMeals(
        localDate: day,
        meals: [
          for (var i = 0; i < 3; i++)
            meal(id: i, colors: const {MealColor.red, MealColor.green}),
          meal(
            id: 99,
            colors: const {
              MealColor.red,
              MealColor.green,
              MealColor.bluePurple,
            },
          ),
        ],
      );
      expect(summary.meanColorsPerTaggedMeal, 2.3);
    });

    test('no color tags are unknown while processing still summarizes', () {
      final summary = MealDaySummary.fromMeals(
        localDate: day,
        meals: [
          meal(id: 1, processingLevel: ProcessingLevel.whole),
          meal(id: 2),
        ],
      );
      expect(summary.hasManualMeals, isTrue);
      expect(summary.hasColorData, isFalse);
      expect(summary.colorTaggedMealCount, 0);
      expect(summary.mealsWithoutColorTags, 2);
      expect(summary.meanColorsPerTaggedMeal, isNull);
      expect(summary.mealsWithThreePlusColors, 0);
      expect(summary.shareWithThreePlusColors, isNull);
      expect(summary.shareOfLoggedMealsWithThreePlusColors, 0.0);
      expect(summary.processingMix.whole, 1);
      expect(summary.processingMix.unknown, 1);
    });

    test('imported-only day has no primary summary', () {
      final summary = MealDaySummary.fromMeals(
        localDate: day,
        meals: [
          meal(
            id: 1,
            colors: const {
              MealColor.red,
              MealColor.green,
              MealColor.bluePurple,
            },
            processingLevel: ProcessingLevel.whole,
            origin: RecordOrigin.imported,
          ),
        ],
      );
      expect(summary.hasManualMeals, isFalse);
      expect(summary.hasImportedMeals, isTrue);
      expect(summary.importedMealCount, 1);
      expect(summary.manualMealCount, 0);
      expect(summary.hasColorData, isFalse);
      expect(summary.meanColorsPerTaggedMeal, isNull);
      expect(summary.shareOfLoggedMealsWithThreePlusColors, isNull);
      expect(summary.processingMix.totalMeals, 0);
    });
  });
}
