/// Exercise library read paths used by workout planning/logging and wiki UI.
///
/// Content is local reference data from P1.11/P1.12. Public reads only serve
/// exercises in reviewed/approved review state; localized text resolves
/// requested locale → `en` with an explicit fallback marker. Search/filters are
/// local and locale-aware; there is no full-text index in schema v1 and no
/// exercise-wide evidence-grade filter (D-25).
library;

import 'exercise_taxonomy_repository.dart';
import 'exercise_types.dart';
import 'local_day.dart';
import 'localization_repository.dart';

/// How canonical muscle-group filters match an exercise's roll-up.
///
/// The default is [targetsOnly]: a group matches when at least one of its
/// member regions has contribution 1.0. [targetsAndSupporting] also matches
/// groups whose maximum member contribution is 0.6 or 0.3. Group values are
/// the maximum member contribution, never a sum.
enum MuscleGroupMatch {
  /// Only groups with at least one 1.0 region contribution.
  targetsOnly,

  /// Groups that are targets or supporting (0.6/0.3) in the exercise mapping.
  targetsAndSupporting,
}

/// Local search/filter request for the exercise library.
///
/// Multiple values within one filter are OR; filters across categories are
/// AND. Empty sets mean no restriction. Evidence grade is intentionally not a
/// filter because claims, not exercises, carry grades.
final class ExerciseLibraryQuery {
  /// Creates a library query.
  const ExerciseLibraryQuery({
    required this.locale,
    this.searchText,
    this.classes = const <ExerciseClass>{},
    this.trainingCategories = const <TrainingCategory>{},
    this.bodyAreaIds = const <String>{},
    this.equipmentFamilyIds = const <String>{},
    this.equipmentSubtypeIds = const <String>{},
    this.muscleGroupIds = const <String>{},
    this.muscleGroupMatch = MuscleGroupMatch.targetsOnly,
    this.limit,
  });

  /// Requested UI locale.
  final String locale;

  /// Optional local search text over names/aliases.
  final String? searchText;

  /// Exercise-class filter (compound/isolation/cardio/mobility/balance).
  final Set<ExerciseClass> classes;

  /// Source training-category filter.
  final Set<TrainingCategory> trainingCategories;

  /// Canonical body-area filters.
  final Set<String> bodyAreaIds;

  /// Canonical equipment-family filters.
  final Set<String> equipmentFamilyIds;

  /// Canonical equipment-subtype filters.
  final Set<String> equipmentSubtypeIds;

  /// Canonical 24-group muscle filters (OR within this set).
  ///
  /// Matching uses the P1.12 group roll-up (maximum member-region
  /// contribution). Unknown IDs simply match nothing; callers should only offer
  /// group IDs from the taxonomy catalog.
  final Set<String> muscleGroupIds;

  /// Whether [muscleGroupIds] matches targets only (default) or also groups
  /// whose roll-up is supporting (0.6/0.3).
  final MuscleGroupMatch muscleGroupMatch;

  /// Optional result bound; implementations must not scan unbounded history.
  final int? limit;
}

/// Exercise library list item.
final class ExerciseSummary {
  /// Creates an exercise summary.
  const ExerciseSummary({
    required this.id,
    required this.name,
    required this.summary,
    required this.exerciseClass,
    required this.trainingCategory,
    required this.movementPattern,
    required this.jointAction,
    required this.primaryEquipmentSubtypeId,
    required this.primaryEquipmentFamilyId,
    required this.equipmentSubtypeIds,
    required this.bodyAreaIds,
    required this.targetMuscleGroupIds,
    required this.supportingMuscleGroupIds,
    required this.lastReviewed,
  });

  /// Canonical exercise ID.
  final String id;

  /// Localized exercise name.
  final LocalizedValue name;

  /// Localized readable summary, when available.
  final LocalizedValue? summary;

  /// Exercise class.
  final ExerciseClass exerciseClass;

  /// Preserved source training category.
  final TrainingCategory trainingCategory;

  /// Movement pattern.
  final MovementPattern movementPattern;

  /// Required joint action when [movementPattern] is `jointAction`.
  final JointAction? jointAction;

  /// Primary equipment subtype.
  final String primaryEquipmentSubtypeId;

  /// Primary equipment family (for family color/label/filter).
  final String primaryEquipmentFamilyId;

  /// All equipment variants for this exercise.
  final List<String> equipmentSubtypeIds;

  /// Body-area tags.
  final List<String> bodyAreaIds;

  /// Target muscle groups (at least one 1.0 region contribution).
  final Set<String> targetMuscleGroupIds;

  /// Supporting muscle groups (0.6/0.3 maximum contribution).
  final Set<String> supportingMuscleGroupIds;

  /// Review date of the displayable exercise row.
  final LocalDate? lastReviewed;
}

/// An exercise equipment variant row.
final class ExerciseEquipmentVariant {
  /// Creates an equipment variant.
  const ExerciseEquipmentVariant({
    required this.equipmentSubtypeId,
    required this.isPrimary,
    required this.sourceLabel,
  });

  /// Canonical equipment subtype ID.
  final String equipmentSubtypeId;

  /// Whether this is the single primary variant.
  final bool isPrimary;

  /// Optional original source label for provenance.
  final String? sourceLabel;
}

/// Preserved source muscle token for audit/provenance.
final class ExerciseSourceToken {
  /// Creates a source-token record.
  const ExerciseSourceToken({
    required this.sourceToken,
    required this.sourceTokenWeight,
    required this.ordinal,
  });

  /// Original source token.
  final String sourceToken;

  /// Optional source token weight.
  final double? sourceTokenWeight;

  /// Stable order within the exercise.
  final int ordinal;
}

/// Full exercise-library detail, without wiki evidence claims.
final class ExerciseDetail {
  /// Creates an exercise detail.
  const ExerciseDetail({
    required this.summary,
    required this.techniqueSummary,
    required this.muscleContributions,
    required this.equipmentVariants,
    required this.sourceTokens,
  });

  /// Summary fields.
  final ExerciseSummary summary;

  /// Localized technique summary.
  final LocalizedValue techniqueSummary;

  /// Canonical region contributions (0.3/0.6/1.0).
  final List<ExerciseMuscleContribution> muscleContributions;

  /// Equipment variants with exactly one primary variant.
  final List<ExerciseEquipmentVariant> equipmentVariants;

  /// Original source tokens preserved for provenance.
  final List<ExerciseSourceToken> sourceTokens;
}

/// Exercise library read-only repository (aggregate root: `exercise_entries`).
///
/// Only reviewed/approved entries and displayable localized text are served.
/// It returns canonical IDs/contributions from the taxonomy repository rather
/// than inventing groups from names or free text. No raw personal profile data
/// is exposed through search.
abstract interface class ExerciseLibraryRepository {
  /// Watches exercises matching [query], localized with EN/ES fallback.
  Stream<List<ExerciseSummary>> watchExercises(ExerciseLibraryQuery query);

  /// Reads one displayable exercise with contributions/variants/provenance.
  Future<ExerciseDetail?> readExercise(
    String exerciseId, {
    required String locale,
  });
}
