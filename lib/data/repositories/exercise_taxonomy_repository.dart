/// Canonical exercise taxonomy and equipment read contract.
///
/// Canonical IDs and roll-up semantics come from the Exercise Scientist
/// (P1.11 / MUSCLE_TAXONOMY): 24 muscle groups, 63 muscle/tendon regions, 7
/// equipment families and their subtypes. A group is displayed as target when
/// at least one member region has contribution 1.0; 0.6/0.3 are supporting.
/// Group contribution is the maximum member contribution, never a sum.
library;

import 'exercise_types.dart';
import 'localization_repository.dart';

/// A canonical muscle group.
final class MuscleGroup {
  /// Creates a muscle group.
  const MuscleGroup({
    required this.id,
    required this.displayName,
    required this.sortOrder,
  });

  /// Stable canonical group ID.
  final String id;

  /// Localized display name (EN/ES with fallback).
  final LocalizedValue displayName;

  /// Stable display/filter order.
  final int sortOrder;
}

/// A canonical muscle/tendon region.
final class MuscleRegion {
  /// Creates a muscle region.
  const MuscleRegion({
    required this.id,
    required this.tissueType,
    required this.canonicalName,
    required this.shortName,
    required this.primaryGroupId,
    required this.sortOrder,
  });

  /// Stable canonical region ID.
  final String id;

  /// Muscle or tendon; tendons are never muscles.
  final MuscleTissueType tissueType;

  /// Localized anatomical canonical name.
  final LocalizedValue canonicalName;

  /// Localized short/common name.
  final LocalizedValue shortName;

  /// Compact display/filter primary group.
  final String primaryGroupId;

  /// Stable display order.
  final int sortOrder;
}

/// A canonical body-area tag.
final class BodyArea {
  /// Creates a body area.
  const BodyArea({
    required this.id,
    required this.displayName,
    required this.sortOrder,
  });

  /// Stable canonical body-area ID.
  final String id;

  /// Localized display name.
  final LocalizedValue displayName;

  /// Stable display/filter order.
  final int sortOrder;
}

/// A canonical equipment family.
final class EquipmentFamily {
  /// Creates an equipment family.
  const EquipmentFamily({
    required this.id,
    required this.displayName,
    required this.sortOrder,
  });

  /// Stable canonical family ID.
  final String id;

  /// Localized family label.
  final LocalizedValue displayName;

  /// Stable display/filter order.
  final int sortOrder;
}

/// A canonical equipment subtype.
final class EquipmentSubtype {
  /// Creates an equipment subtype.
  const EquipmentSubtype({
    required this.id,
    required this.familyId,
    required this.displayName,
    required this.iconKey,
    required this.sortOrder,
  });

  /// Stable canonical subtype ID.
  final String id;

  /// Owning equipment family ID.
  final String familyId;

  /// Localized subtype label.
  final LocalizedValue displayName;

  /// Optional design-owned icon key.
  final String? iconKey;

  /// Stable display/filter order.
  final int sortOrder;
}

/// One exercise→region contribution; values are 0.3, 0.6, or 1.0.
final class ExerciseMuscleContribution {
  /// Creates a contribution.
  const ExerciseMuscleContribution({
    required this.regionId,
    required this.contribution,
  });

  /// Canonical region ID (never a group ID).
  final String regionId;

  /// Source contribution level: 1.0 target, 0.6 supporting, 0.3 light supporting.
  final double contribution;
}

/// Canonical read model for one exercise's taxonomy mapping.
final class ExerciseTaxonomyMapping {
  /// Creates an exercise taxonomy mapping.
  const ExerciseTaxonomyMapping({
    required this.exerciseId,
    required this.regionContributions,
    required this.targetGroupIds,
    required this.supportingGroupIds,
    required this.bodyAreaIds,
  });

  /// Canonical exercise ID.
  final String exerciseId;

  /// Region contributions used for display/analytics roll-ups.
  final List<ExerciseMuscleContribution> regionContributions;

  /// Groups with at least one 1.0 member region.
  final Set<String> targetGroupIds;

  /// Groups whose maximum member contribution is 0.6 or 0.3.
  final Set<String> supportingGroupIds;

  /// Derived/materialized body-area tags; `full_body` remains a derived rule.
  final Set<String> bodyAreaIds;
}

/// Full canonical taxonomy catalog for labels, filters, and mapping rules.
final class TaxonomyCatalog {
  /// Creates a taxonomy catalog.
  const TaxonomyCatalog({
    required this.muscleGroups,
    required this.muscleRegions,
    required this.regionIdsByGroupId,
    required this.bodyAreas,
    required this.bodyAreaIdsByGroupId,
    required this.equipmentFamilies,
    required this.equipmentSubtypes,
  });

  /// The 24 canonical muscle groups.
  final List<MuscleGroup> muscleGroups;

  /// The 63 canonical muscle/tendon regions.
  final List<MuscleRegion> muscleRegions;

  /// Group→member region IDs, preserving membership order.
  final Map<String, List<String>> regionIdsByGroupId;

  /// Canonical body areas.
  final List<BodyArea> bodyAreas;

  /// Derived group→body-area crosswalk.
  final Map<String, Set<String>> bodyAreaIdsByGroupId;

  /// Canonical equipment families.
  final List<EquipmentFamily> equipmentFamilies;

  /// Canonical equipment subtypes.
  final List<EquipmentSubtype> equipmentSubtypes;
}

/// Canonical taxonomy/equipment repository (read-only reference data).
///
/// Content is seeded from the accepted P1.11/P1.12 contract; this interface
/// exposes only displayable canonical content and localized labels. It does not
/// redefine taxonomy IDs, and analytics consumes [ExerciseTaxonomyMapping]
/// rather than deriving group IDs from exercise names or free text.
abstract interface class ExerciseTaxonomyRepository {
  /// Reads the canonical catalog with localized labels for [locale].
  Future<TaxonomyCatalog> readCatalog({required String locale});

  /// Reads one exercise's region contributions and group/body-area roll-up.
  Future<ExerciseTaxonomyMapping?> readExerciseMapping(String exerciseId);
}
