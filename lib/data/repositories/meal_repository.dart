/// Meal color/nutrition-quality logging contract.
///
/// There are no calorie, macro-gram, or calorie-burn fields/APIs here. Color
/// diversity, processing, and quality scores are domain/analytics outputs, not
/// repository formulas.
library;

import 'local_day.dart';
import 'repository_types.dart';

/// The five approved meal color categories (SPEC §4 / P1.11 tokens).
enum MealColor { red, orangeYellow, green, bluePurple, whiteBrown }

/// Meal processing level; unknown stays `null`, never whole/minimally processed.
enum ProcessingLevel { whole, minimallyProcessed, ultraProcessed }

/// Ordinal quality rating used by fiber richness and water content.
enum MealQualityRating { low, medium, high }

/// Ordinal protein-source quality rating; unknown stays `null`.
enum ProteinSourceQuality { low, mixed, high }

/// A logged meal without calorie or gram fields.
final class MealLog {
  /// Creates a meal read model.
  const MealLog({
    required this.id,
    required this.mealType,
    required this.colors,
    required this.processingLevel,
    required this.wholeFoodRatio,
    required this.fiberRichness,
    required this.proteinSourceQuality,
    required this.waterContent,
    required this.notes,
    required this.localDate,
    required this.occurredAtUtc,
    required this.origin,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable local row ID.
  final int id;

  /// Optional meal type label.
  final String? mealType;

  /// Distinct approved color categories; empty is not inferred as a color.
  final Set<MealColor> colors;

  /// Whole / minimally processed / ultra-processed, or `null` unknown.
  final ProcessingLevel? processingLevel;

  /// Optional whole-food ratio in 0–1.
  final double? wholeFoodRatio;

  /// Optional fiber-richness rating; `null` unknown, never zero.
  final MealQualityRating? fiberRichness;

  /// Optional protein-source-quality rating; `null` unknown.
  final ProteinSourceQuality? proteinSourceQuality;

  /// Optional water-content rating (not fluid ounces or a hydration dose).
  final MealQualityRating? waterContent;

  /// Optional user note.
  final String? notes;

  /// Captured local date.
  final LocalDate localDate;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Manual or imported origin; imported rows are excluded from rewards.
  final RecordOrigin origin;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC last-update timestamp.
  final DateTime updatedAtUtc;
}

/// Input for creating or replacing a meal log.
final class MealLogDraft {
  /// Creates a meal log draft.
  const MealLogDraft({
    required this.mealType,
    required this.colors,
    required this.processingLevel,
    required this.wholeFoodRatio,
    required this.fiberRichness,
    required this.proteinSourceQuality,
    required this.waterContent,
    required this.notes,
    required this.localDate,
    required this.occurredAtUtc,
    required this.origin,
  });

  /// Optional meal type label.
  final String? mealType;

  /// Distinct approved color categories; duplicates/unknowns are rejected.
  final Set<MealColor> colors;

  /// Optional processing level.
  final ProcessingLevel? processingLevel;

  /// Optional whole-food ratio, 0–1.
  final double? wholeFoodRatio;

  /// Optional fiber-richness rating.
  final MealQualityRating? fiberRichness;

  /// Optional protein-source-quality rating.
  final ProteinSourceQuality? proteinSourceQuality;

  /// Optional water-content rating.
  final MealQualityRating? waterContent;

  /// Optional user note.
  final String? notes;

  /// Captured local date using the shared D-07 local-day service.
  final LocalDate localDate;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Manual or imported origin.
  final RecordOrigin origin;
}

/// Meal repository (aggregate root: `meal_logs`).
///
/// The repository owns color/quality validation (distinct approved colors,
/// enum values, ratio bounds, valid local date) and reactive date-bounded
/// reads. It never computes meal diversity or whole-food scores; those remain
/// domain/analytics outputs. Source edits/deletes invalidate derived analytics
/// through the invalidation hook.
abstract interface class MealRepository {
  /// Watches meals in an inclusive local-date range.
  Stream<List<MealLog>> watchMeals({required LocalDateRange range});

  /// Reads one meal for editing or provenance follow-up.
  Future<MealLog?> readMeal(int mealId);

  /// Creates a meal log.
  Future<int> logMeal(MealLogDraft draft);

  /// Replaces an existing meal log.
  Future<void> updateMeal(int mealId, MealLogDraft draft);

  /// Deletes a meal log; analytics provenance for this row becomes invalid.
  Future<void> deleteMeal(int mealId);
}
