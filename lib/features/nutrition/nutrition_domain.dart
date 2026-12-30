/// Local meal color/processing display measures for F-003 (P2.2).
///
/// These are deterministic display helpers derived from stored `meal_logs`
/// rows. They implement the documented measures used by SPEC §4,
/// SCORING.md §2.2 (color target), and ANALYTICS.md §4.3 (M-NUT-01/02/03
/// definitions) for a single captured local day. They do not implement the
/// analytics engine's windows, baselines, coverage gates, or insights (P2.10),
/// the D-06 Coat Luster/avatar formula (P2.4), or D-07 reward triggers (P2.5).
///
/// Imported rows (`RecordOrigin.imported`) are labelled but excluded from the
/// primary daily summary, matching D-09 and the analytics primary-origin rule.
library;

import '../../data/repositories/local_day.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/repository_types.dart';

/// Documented color target per meal (D-06/SCORING.md §2.2): three distinct
/// approved colors. This is a product target, not a medical norm.
const int mealColorTargetPerMeal = 3;

/// Per-meal color reading derived from the stored approved colors.
final class MealColorReading {
  const MealColorReading._({required this.colorCount});

  /// Creates a reading from [meal].
  ///
  /// Missing/empty color tags stay unknown (`null`) and are never treated as
  /// zero colors (ANALYTICS.md §8.3).
  factory MealColorReading.fromMeal(MealLog meal) {
    return MealColorReading._(
      colorCount: meal.colors.isEmpty ? null : meal.colors.length,
    );
  }

  /// Distinct approved colors on the meal, or `null` when color data is
  /// unknown/missing.
  final int? colorCount;

  /// Whether color data was logged for this meal.
  bool get hasColorData => colorCount != null;

  /// Whether the meal reaches the documented three-color target, or `null`
  /// when color data is unknown.
  bool? get meetsThreeColorTarget =>
      colorCount == null ? null : colorCount! >= mealColorTargetPerMeal;
}

/// Processing mix over a set of manual meals.
///
/// Counts and shares follow the M-NUT-03 definition: the denominator is all
/// logged manual meals; unknown processing is its own separate bucket and is
/// never merged into whole/minimally processed. No single numeric processing
/// score is approved in the contracts, so none is invented here.
final class MealProcessingMix {
  /// Creates a processing mix.
  const MealProcessingMix({
    required this.whole,
    required this.minimallyProcessed,
    required this.ultraProcessed,
    required this.unknown,
  });

  /// Counts meals in the supplied manual-meal set by processing level.
  factory MealProcessingMix.fromMeals(Iterable<MealLog> meals) {
    var whole = 0;
    var minimallyProcessed = 0;
    var ultraProcessed = 0;
    var unknown = 0;
    for (final meal in meals) {
      switch (meal.processingLevel) {
        case ProcessingLevel.whole:
          whole++;
        case ProcessingLevel.minimallyProcessed:
          minimallyProcessed++;
        case ProcessingLevel.ultraProcessed:
          ultraProcessed++;
        case null:
          unknown++;
      }
    }
    return MealProcessingMix(
      whole: whole,
      minimallyProcessed: minimallyProcessed,
      ultraProcessed: ultraProcessed,
      unknown: unknown,
    );
  }

  /// Meals tagged whole.
  final int whole;

  /// Meals tagged minimally processed.
  final int minimallyProcessed;

  /// Meals tagged ultra-processed.
  final int ultraProcessed;

  /// Meals with no processing level (unknown, shown separately).
  final int unknown;

  /// Total meals covered by this mix.
  int get totalMeals => whole + minimallyProcessed + ultraProcessed + unknown;

  /// Whether any meal has a known processing level.
  bool get hasKnownProcessing =>
      whole + minimallyProcessed + ultraProcessed > 0;

  /// Count for [level]; a `null` level means the unknown bucket.
  int countFor(ProcessingLevel? level) => switch (level) {
    ProcessingLevel.whole => whole,
    ProcessingLevel.minimallyProcessed => minimallyProcessed,
    ProcessingLevel.ultraProcessed => ultraProcessed,
    null => unknown,
  };

  /// Share of all covered meals for [level], or `null` when there are no
  /// meals. Unknown uses the same denominator and stays a separate share.
  double? shareFor(ProcessingLevel? level) {
    if (totalMeals == 0) return null;
    return countFor(level) / totalMeals;
  }
}

/// Daily meal color/processing summary for one captured local day.
final class MealDaySummary {
  /// Creates a daily summary.
  const MealDaySummary({
    required this.localDate,
    required this.manualMealCount,
    required this.importedMealCount,
    required this.colorTaggedMealCount,
    required this.mealsWithoutColorTags,
    required this.meanColorsPerTaggedMeal,
    required this.mealsWithThreePlusColors,
    required this.processingMix,
  });

  /// Builds the summary for [localDate] from [meals].
  ///
  /// Rows outside [localDate] are ignored defensively. Imported rows are
  /// counted separately and excluded from every primary measure.
  factory MealDaySummary.fromMeals({
    required LocalDate localDate,
    required Iterable<MealLog> meals,
  }) {
    final manual = <MealLog>[];
    var imported = 0;
    for (final meal in meals) {
      if (meal.localDate != localDate) continue;
      if (meal.origin == RecordOrigin.imported) {
        imported++;
      } else {
        manual.add(meal);
      }
    }

    final tagged = [
      for (final meal in manual)
        if (meal.colors.isNotEmpty) meal,
    ];
    final colorsTotal = tagged.fold<int>(
      0,
      (sum, meal) => sum + meal.colors.length,
    );
    final threePlus = tagged
        .where((meal) => meal.colors.length >= mealColorTargetPerMeal)
        .length;

    return MealDaySummary(
      localDate: localDate,
      manualMealCount: manual.length,
      importedMealCount: imported,
      colorTaggedMealCount: tagged.length,
      mealsWithoutColorTags: manual.length - tagged.length,
      meanColorsPerTaggedMeal: tagged.isEmpty
          ? null
          : _roundHalfUpDecimal(colorsTotal / tagged.length, 1),
      mealsWithThreePlusColors: threePlus,
      processingMix: MealProcessingMix.fromMeals(manual),
    );
  }

  /// Captured local day.
  final LocalDate localDate;

  /// Manual meals logged on the day.
  final int manualMealCount;

  /// Imported meals labelled on the day (excluded from primary measures).
  final int importedMealCount;

  /// Manual meals with at least one approved color tag.
  final int colorTaggedMealCount;

  /// Manual meals logged without color tags (unknown, not zero color data).
  final int mealsWithoutColorTags;

  /// Mean distinct approved colors per color-tagged manual meal, rounded
  /// half-up to one decimal (M-NUT-01 definition). `null` when no manual meal
  /// has a color tag; never zero-filled.
  final double? meanColorsPerTaggedMeal;

  /// Count of manual meals with at least three approved colors (M-NUT-02
  /// definition).
  final int mealsWithThreePlusColors;

  /// Processing mix over manual meals (M-NUT-03 ingredients).
  final MealProcessingMix processingMix;

  /// Whether any manual meal was logged on the day.
  bool get hasManualMeals => manualMealCount > 0;

  /// Whether any manual meal has color data.
  bool get hasColorData => colorTaggedMealCount > 0;

  /// Whether imported meals exist on the day (they stay excluded).
  bool get hasImportedMeals => importedMealCount > 0;

  /// Share of color-tagged manual meals with three or more colors, or `null`
  /// when color data is unknown.
  double? get shareWithThreePlusColors => colorTaggedMealCount == 0
      ? null
      : mealsWithThreePlusColors / colorTaggedMealCount;

  /// Share of all manual meals with three or more colors, or `null` when no
  /// manual meal was logged.
  double? get shareOfLoggedMealsWithThreePlusColors =>
      manualMealCount == 0 ? null : mealsWithThreePlusColors / manualMealCount;
}

/// Half-up rounding to [places] decimals, matching the analytics engine's
/// deterministic rounding for displayed nutrition measures.
double _roundHalfUpDecimal(num value, int places) {
  var factor = 1;
  for (var i = 0; i < places; i++) {
    factor *= 10;
  }
  final scaled = value * factor;
  final rounded = scaled >= 0
      ? (scaled + 0.5).floor()
      : -((-scaled + 0.5).floor());
  return rounded / factor;
}
