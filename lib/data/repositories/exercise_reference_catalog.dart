/// Approved P1.12 exercise reference data used by the workout module.
///
/// The values here are parsed from accepted local assets only. The structural
/// catalog (`exercise_catalog.json`) supplies canonical IDs, classification,
/// equipment variants, region contributions, and body areas; the accepted
/// muscle wiki supplies EN/ES muscle labels; `exercise_wiki.json` supplies
/// approved summaries/technique prose; and `wiki_terms.json` supplies approved
/// canonical vocabulary labels. Nothing is synthesized or seeded as evidence.
library;

/// One canonical exercise-to-region contribution from the approved catalog.
final class ApprovedMuscleContribution {
  /// Creates a contribution record.
  const ApprovedMuscleContribution({
    required this.regionId,
    required this.contribution,
  });

  /// Canonical region ID (never a group ID).
  final String regionId;

  /// Canonical contribution value: 1.0, 0.6, or 0.3.
  final double contribution;
}

/// One canonical equipment variant of an exercise.
final class ApprovedEquipmentVariant {
  /// Creates an equipment variant record.
  const ApprovedEquipmentVariant({
    required this.subtypeId,
    required this.familyId,
    required this.isPrimary,
    required this.sourceLabel,
  });

  /// Canonical equipment subtype ID.
  final String subtypeId;

  /// Canonical equipment family ID.
  final String familyId;

  /// Whether this is the single primary variant.
  final bool isPrimary;

  /// Source equipment label preserved for provenance.
  final String? sourceLabel;
}

/// One preserved source muscle token.
final class ApprovedSourceToken {
  /// Creates a source-token record.
  const ApprovedSourceToken({
    required this.ordinal,
    required this.token,
    required this.weight,
  });

  /// Stable order within the exercise.
  final int ordinal;

  /// Original source token.
  final String token;

  /// Optional source token weight.
  final double? weight;
}

/// An approved exercise structural record.
final class ApprovedExerciseRecord {
  /// Creates an approved exercise record.
  const ApprovedExerciseRecord({
    required this.id,
    required this.sourceId,
    required this.sourceName,
    required this.sourceRef,
    required this.localizedNames,
    required this.exerciseClassToken,
    required this.trainingCategoryToken,
    required this.movementPatternToken,
    required this.jointActionToken,
    required this.primaryEquipmentSubtypeId,
    required this.primaryEquipmentFamilyId,
    required this.equipmentVariants,
    required this.muscleContributions,
    required this.sourceTokens,
    required this.bodyAreaIds,
    required this.summaryKey,
    required this.techniqueSummaryKey,
    required this.reviewState,
    required this.lastReviewed,
  });

  /// Canonical exercise ID.
  final String id;

  /// Original source exercise ID.
  final String sourceId;

  /// Original source exercise name.
  final String sourceName;

  /// Source provenance reference.
  final String sourceRef;

  /// Approved localized names keyed by locale.
  final Map<String, String> localizedNames;

  /// Canonical exercise-class token.
  final String exerciseClassToken;

  /// Preserved source training-category token.
  final String trainingCategoryToken;

  /// Canonical movement-pattern token.
  final String movementPatternToken;

  /// Canonical joint-action token when the movement pattern is joint action.
  final String? jointActionToken;

  /// Primary equipment subtype ID.
  final String primaryEquipmentSubtypeId;

  /// Primary equipment family ID.
  final String primaryEquipmentFamilyId;

  /// Approved equipment variants; exactly one is primary.
  final List<ApprovedEquipmentVariant> equipmentVariants;

  /// Canonical region contributions.
  final List<ApprovedMuscleContribution> muscleContributions;

  /// Preserved source muscle tokens.
  final List<ApprovedSourceToken> sourceTokens;

  /// Derived body-area tags, including `full_body` when stored by P1.12.
  final List<String> bodyAreaIds;

  /// Localization key for the approved summary.
  final String summaryKey;

  /// Localization key for the approved technique summary.
  final String techniqueSummaryKey;

  /// Review state of the catalog row.
  final String reviewState;

  /// Last review date (`YYYY-MM-DD`) attached to the row.
  final String? lastReviewed;

  /// Canonical variant subtype IDs, preserving order.
  Set<String> get equipmentVariantSubtypeIds => {
    for (final variant in equipmentVariants) variant.subtypeId,
  };
}

/// Approved summary/technique prose for one exercise.
final class ApprovedExerciseProse {
  /// Creates approved prose.
  const ApprovedExerciseProse({
    required this.summaryLabels,
    required this.techniqueLabels,
    required this.reviewState,
    required this.lastReviewed,
  });

  /// Localized summary text keyed by locale.
  final Map<String, String> summaryLabels;

  /// Localized technique-summary text keyed by locale.
  final Map<String, String> techniqueLabels;

  /// Review state of the prose row.
  final String reviewState;

  /// Last review date (`YYYY-MM-DD`) attached to the row.
  final String? lastReviewed;
}

/// Approved muscle-group taxonomy row.
final class ApprovedTaxonomyGroup {
  /// Creates a group row.
  const ApprovedTaxonomyGroup({
    required this.id,
    required this.labels,
    required this.sortOrder,
    required this.memberRegionIds,
    required this.bodyAreaIds,
  });

  /// Canonical group ID.
  final String id;

  /// Approved localized labels keyed by locale.
  final Map<String, String> labels;

  /// Stable display order.
  final int sortOrder;

  /// Member region IDs in membership order.
  final List<String> memberRegionIds;

  /// Derived body-area IDs for this group.
  final List<String> bodyAreaIds;
}

/// Approved muscle/tendon region taxonomy row.
final class ApprovedTaxonomyRegion {
  /// Creates a region row.
  const ApprovedTaxonomyRegion({
    required this.id,
    required this.tissueType,
    required this.canonicalLabels,
    required this.shortLabels,
    required this.primaryGroupId,
    required this.groupIds,
    required this.bodyAreaIds,
    required this.sortOrder,
  });

  /// Canonical region ID.
  final String id;

  /// `muscle` or `tendon`.
  final String tissueType;

  /// Approved localized canonical anatomical names.
  final Map<String, String> canonicalLabels;

  /// Approved localized short names.
  final Map<String, String> shortLabels;

  /// Primary group ID.
  final String primaryGroupId;

  /// All groups that include this region.
  final List<String> groupIds;

  /// Derived body-area IDs for this region.
  final List<String> bodyAreaIds;

  /// Stable display order.
  final int sortOrder;
}

/// Approved body-area row.
final class ApprovedBodyArea {
  /// Creates a body-area row.
  const ApprovedBodyArea({
    required this.id,
    required this.labels,
    required this.sortOrder,
  });

  /// Canonical body-area ID.
  final String id;

  /// Approved localized labels keyed by locale.
  final Map<String, String> labels;

  /// Stable display order.
  final int sortOrder;
}

/// Approved equipment-family row.
final class ApprovedEquipmentFamily {
  /// Creates an equipment-family row.
  const ApprovedEquipmentFamily({
    required this.id,
    required this.labels,
    required this.sortOrder,
  });

  /// Canonical family ID.
  final String id;

  /// Approved localized labels keyed by locale.
  final Map<String, String> labels;

  /// Stable display order.
  final int sortOrder;
}

/// Approved equipment-subtype row.
final class ApprovedEquipmentSubtype {
  /// Creates an equipment-subtype row.
  const ApprovedEquipmentSubtype({
    required this.id,
    required this.familyId,
    required this.labels,
    required this.sortOrder,
  });

  /// Canonical subtype ID.
  final String id;

  /// Owning family ID.
  final String familyId;

  /// Approved localized labels keyed by locale.
  final Map<String, String> labels;

  /// Stable display order.
  final int sortOrder;
}

/// Approved canonical taxonomy/equipment catalog.
final class ApprovedExerciseTaxonomy {
  /// Creates the taxonomy snapshot.
  const ApprovedExerciseTaxonomy({
    required this.groups,
    required this.regions,
    required this.bodyAreas,
    required this.equipmentFamilies,
    required this.equipmentSubtypes,
  });

  /// Canonical 24 muscle groups.
  final List<ApprovedTaxonomyGroup> groups;

  /// Canonical 63 muscle/tendon regions.
  final List<ApprovedTaxonomyRegion> regions;

  /// Canonical body areas including the derived `full_body` tag.
  final List<ApprovedBodyArea> bodyAreas;

  /// Canonical equipment families.
  final List<ApprovedEquipmentFamily> equipmentFamilies;

  /// Canonical equipment subtypes.
  final List<ApprovedEquipmentSubtype> equipmentSubtypes;
}

/// Approved canonical vocabulary term (labels/summaries only).
final class ApprovedTerm {
  /// Creates a vocabulary term.
  const ApprovedTerm({
    required this.id,
    required this.termType,
    required this.labelKey,
    required this.summaryKey,
    required this.labels,
    required this.summaryLabels,
    required this.reviewState,
  });

  /// Stable term ID.
  final String id;

  /// Term type token.
  final String termType;

  /// Localization key for the label.
  final String labelKey;

  /// Localization key for the summary.
  final String summaryKey;

  /// Approved localized labels.
  final Map<String, String> labels;

  /// Approved localized summaries.
  final Map<String, String> summaryLabels;

  /// Review state of the term.
  final String reviewState;
}

/// Fully loaded approved reference data.
final class ApprovedExerciseCatalogData {
  /// Creates a catalog snapshot.
  ApprovedExerciseCatalogData({
    required this.exercises,
    required this.proseByExerciseId,
    required this.taxonomy,
    required this.terms,
  }) : exercisesById = {
         for (final exercise in exercises) exercise.id: exercise,
       },
       termsById = {for (final term in terms) term.id: term},
       groupsById = {for (final group in taxonomy.groups) group.id: group},
       regionsById = {for (final region in taxonomy.regions) region.id: region},
       bodyAreasById = {for (final area in taxonomy.bodyAreas) area.id: area},
       familiesById = {
         for (final family in taxonomy.equipmentFamilies) family.id: family,
       },
       subtypesById = {
         for (final subtype in taxonomy.equipmentSubtypes) subtype.id: subtype,
       };

  /// Approved exercises in source order.
  final List<ApprovedExerciseRecord> exercises;

  /// Approved exercises keyed by canonical ID.
  final Map<String, ApprovedExerciseRecord> exercisesById;

  /// Approved prose keyed by canonical exercise ID.
  final Map<String, ApprovedExerciseProse> proseByExerciseId;

  /// Approved taxonomy/equipment catalog.
  final ApprovedExerciseTaxonomy taxonomy;

  /// Approved vocabulary terms.
  final List<ApprovedTerm> terms;

  /// Approved terms keyed by term ID.
  final Map<String, ApprovedTerm> termsById;

  /// Groups keyed by canonical ID.
  final Map<String, ApprovedTaxonomyGroup> groupsById;

  /// Regions keyed by canonical ID.
  final Map<String, ApprovedTaxonomyRegion> regionsById;

  /// Body areas keyed by canonical ID.
  final Map<String, ApprovedBodyArea> bodyAreasById;

  /// Equipment families keyed by canonical ID.
  final Map<String, ApprovedEquipmentFamily> familiesById;

  /// Equipment subtypes keyed by canonical ID.
  final Map<String, ApprovedEquipmentSubtype> subtypesById;

  /// Group contribution is the maximum member-region contribution, never a
  /// sum (EXERCISE_WIKI §3.3/§6.3).
  Map<String, double> groupContributionsFor(ApprovedExerciseRecord record) {
    final regionValues = {
      for (final contribution in record.muscleContributions)
        contribution.regionId: contribution.contribution,
    };
    final result = <String, double>{};
    for (final group in taxonomy.groups) {
      var maximum = 0.0;
      for (final regionId in group.memberRegionIds) {
        final value = regionValues[regionId];
        if (value != null && value > maximum) maximum = value;
      }
      if (maximum > 0) result[group.id] = maximum;
    }
    return result;
  }

  /// Groups with at least one 1.0 member region.
  Set<String> targetGroupIdsFor(ApprovedExerciseRecord record) => {
    for (final entry in groupContributionsFor(record).entries)
      if (entry.value == 1.0) entry.key,
  };

  /// Groups whose maximum member contribution is 0.6 or 0.3.
  Set<String> supportingGroupIdsFor(ApprovedExerciseRecord record) => {
    for (final entry in groupContributionsFor(record).entries)
      if (entry.value < 1.0) entry.key,
  };
}

/// Loads approved exercise reference data for repositories and seeding.
abstract interface class ExerciseReferenceCatalog {
  /// Loads (and caches) the approved local reference catalog.
  Future<ApprovedExerciseCatalogData> load();
}
