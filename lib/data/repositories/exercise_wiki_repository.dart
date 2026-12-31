/// Exercise wiki, evidence, citation, term, and hotlink read contract.
///
/// Only reviewed/approved claims, citations, terms, and localized text are
/// served. Evidence grades are claim-level (E1–E4) with no exercise-wide grade
/// or numeric truth score. Citations remain in their source language while
/// takeaways/localized wiki text follow requested locale → `en` fallback.
library;

import 'exercise_library_repository.dart';
import 'exercise_types.dart';
import 'local_day.dart';
import 'localization_repository.dart';

/// Claim-level evidence grades (P1.11 §5).
enum EvidenceGrade { e1, e2, e3, e4 }

/// Claim subject kinds from the accepted schema.
enum WikiSubjectKind {
  exercise,
  muscleRegion,
  muscleGroup,
  equipmentFamily,
  equipmentSubtype,
  glossaryTerm,
  workoutStructure,
}

/// Claim types from the accepted schema.
enum WikiClaimType {
  definition,
  anatomyFunction,
  classification,
  muscleTarget,
  technique,
  equipment,
  trainingEffect,
  safetyConsideration,
}

/// Citation source kinds; E1–E3 claims require a journal and an institutional
/// education source at the application/content-validation layer.
enum CitationSourceKind { journal, institutionalEducation, referenceWork }

/// Kinds of wiki search results.
enum WikiSearchResultType {
  exercise,
  muscleRegion,
  muscleGroup,
  equipmentFamily,
  equipmentSubtype,
  term,
}

/// Kinds of target a curated hotlink alias may resolve to.
///
/// The accepted `wiki_terms.json` registry contains `wiki_term`, `muscle_group`,
/// and `muscle_region` targets. Only single-target, `hotlink_enabled` aliases
/// become hotlinks; multi-target aliases remain search-only.
enum HotlinkTargetKind { wikiTerm, muscleGroup, muscleRegion }

/// A displayable claim for a subject.
final class WikiClaim {
  /// Creates a claim read model.
  const WikiClaim({
    required this.id,
    required this.subjectKind,
    required this.subjectId,
    required this.claimType,
    required this.text,
    required this.evidenceGrade,
    required this.caveat,
    required this.lastReviewed,
    this.stableId,
    this.reviewState,
  });

  /// Stable claim ID.
  final int id;

  /// Stable string claim ID from the accepted asset when not database-backed.
  final String? stableId;

  /// Review state (`reviewed`/`approved` for displayable content).
  final String? reviewState;

  /// Subject kind.
  final WikiSubjectKind subjectKind;

  /// Stable subject ID.
  final String subjectId;

  /// Claim type.
  final WikiClaimType claimType;

  /// Localized claim text.
  final LocalizedValue text;

  /// Claim-level grade; never aggregated into an exercise-wide grade.
  final EvidenceGrade evidenceGrade;

  /// Optional localized caveat/limitation.
  final LocalizedValue? caveat;

  /// Review date required for displayable content.
  final LocalDate? lastReviewed;
}

/// A verified citation; bibliographic fields do not translate.
final class WikiCitation {
  /// Creates a citation read model.
  const WikiCitation({
    required this.id,
    required this.title,
    required this.authorsOrOrg,
    required this.year,
    required this.venue,
    required this.doiOrPmid,
    required this.url,
    required this.sourceKind,
    required this.language,
    required this.takeaway,
    required this.lastVerified,
    this.stableId,
  });

  /// Stable citation ID.
  final int id;

  /// Stable string citation ID from the accepted asset when not database-backed.
  final String? stableId;

  /// Citation title in its source language.
  final String title;

  /// Authors or institution in the source language.
  final String authorsOrOrg;

  /// Publication year.
  final int year;

  /// Venue in the source language.
  final String venue;

  /// Optional DOI/PMID.
  final String? doiOrPmid;

  /// Optional verified URL for explicit system-browser hand-off.
  final String? url;

  /// Journal, institutional education, or reference work.
  final CitationSourceKind sourceKind;

  /// Source language; citations are not translated.
  final String language;

  /// Localized readable takeaway (requested locale → EN fallback).
  final LocalizedValue takeaway;

  /// Required verification date.
  final LocalDate lastVerified;
}

/// A claim with its linked citations.
final class WikiEvidenceClaim {
  /// Creates an evidence claim bundle.
  const WikiEvidenceClaim({
    required this.claim,
    required this.citations,
    this.indirectCitations = const <WikiCitation>[],
    this.indirectCitationNote,
  });

  /// Claim.
  final WikiClaim claim;

  /// Direct citations supporting this claim (may be empty only for E4).
  final List<WikiCitation> citations;

  /// Optional general-context citations that are not claim-specific evidence.
  final List<WikiCitation> indirectCitations;

  /// Localized note explaining the indirect-citation limitation.
  final LocalizedValue? indirectCitationNote;
}

/// Full exercise wiki entry: library detail plus evidence claims.
final class ExerciseWikiEntry {
  /// Creates an exercise wiki entry.
  const ExerciseWikiEntry({
    required this.exercise,
    required this.claims,
    this.sourceName,
    this.sourceRef,
    this.reviewState,
  });

  /// Localized exercise detail from the library contract.
  final ExerciseDetail exercise;

  /// Displayable claim-level evidence.
  final List<WikiEvidenceClaim> claims;

  /// Original source exercise name, when the displayable wiki row carries it.
  final String? sourceName;

  /// Source provenance reference, when the displayable wiki row carries it.
  final String? sourceRef;

  /// Exercise wiki review state (`reviewed`/`approved`).
  final String? reviewState;
}

/// A localized wiki term alias row.
final class WikiTermAlias {
  /// Creates a term alias.
  const WikiTermAlias({
    required this.termId,
    required this.locale,
    required this.alias,
    required this.normalizedAlias,
    required this.hotlinkEnabled,
    required this.sortOrder,
  });

  /// Owning term ID.
  final String termId;

  /// Locale of this alias row.
  final String locale;

  /// Display alias text.
  final String alias;

  /// Normalized lookup form used for accent/case-insensitive matching.
  final String normalizedAlias;

  /// Whether this alias may be hotlinked in the locale.
  final bool hotlinkEnabled;

  /// Stable alias order (longest approved alias first is applied by the UI).
  final int sortOrder;
}

/// A localized glossary/term entry.
final class WikiTerm {
  /// Creates a wiki term.
  const WikiTerm({
    required this.id,
    required this.termType,
    required this.label,
    required this.summary,
    required this.aliases,
    required this.lastReviewed,
    this.relatedTermIds = const <String>[],
    this.claimIds = const <String>[],
    this.claims = const <WikiEvidenceClaim>[],
    this.equipmentFamilyId,
    this.equipmentSubtypeId,
    this.reviewState,
  });

  /// Stable `term.*` ID.
  final String id;

  /// Term type token (schema does not constrain a closed list).
  final String termType;

  /// Localized label.
  final LocalizedValue label;

  /// Localized summary.
  final LocalizedValue summary;

  /// Aliases for the requested locale (with EN fallback when needed).
  final List<WikiTermAlias> aliases;

  /// Review date.
  final LocalDate? lastReviewed;

  /// Related term IDs, when the accepted registry provides them.
  final List<String> relatedTermIds;

  /// Stable claim IDs for this term.
  final List<String> claimIds;

  /// Displayable claim-level evidence attached to this term.
  final List<WikiEvidenceClaim> claims;

  /// Canonical equipment family ID for equipment terms.
  final String? equipmentFamilyId;

  /// Canonical equipment subtype ID for equipment subtype terms.
  final String? equipmentSubtypeId;

  /// Term review state (`reviewed`/`approved`).
  final String? reviewState;
}

/// A hotlink-enabled alias resolved for the requested locale.
final class HotlinkAlias {
  /// Creates a hotlink alias.
  const HotlinkAlias({
    required this.termId,
    required this.label,
    required this.alias,
    required this.normalizedAlias,
    required this.requestedLocale,
    required this.sourceLocale,
    required this.usedFallback,
    required this.sortOrder,
    this.targetKind = HotlinkTargetKind.wikiTerm,
    String? targetId,
  }) : targetId = targetId ?? termId;

  /// Owning term ID (for muscle targets this mirrors [targetId]).
  final String termId;

  /// Canonical target kind resolved by this alias.
  final HotlinkTargetKind targetKind;

  /// Canonical target ID (term ID, group ID, or region ID).
  final String targetId;

  /// Localized term label for display.
  final LocalizedValue label;

  /// Approved alias text.
  final String alias;

  /// Normalized alias for local matching.
  final String normalizedAlias;

  /// Requested UI locale.
  final String requestedLocale;

  /// Locale of the returned alias row.
  final String sourceLocale;

  /// True when the alias came from the EN fallback.
  final bool usedFallback;

  /// Stable sort order; callers prefer longest approved alias first.
  final int sortOrder;
}

/// Local wiki search/filter query.
///
/// Filter semantics follow D-29: OR within a filter, AND across filters. There
/// is no exercise-wide evidence-grade filter. Search is local, locale-aware,
/// and accent-insensitive for Spanish; no network search or raw profile data.
final class WikiSearchQuery {
  /// Creates a wiki search query.
  const WikiSearchQuery({
    required this.locale,
    required this.searchText,
    this.types = const <WikiSearchResultType>{},
    this.classes = const <ExerciseClass>{},
    this.trainingCategories = const <TrainingCategory>{},
    this.bodyAreaIds = const <String>{},
    this.equipmentFamilyIds = const <String>{},
    this.equipmentSubtypeIds = const <String>{},
    this.limit,
  });

  /// Requested UI locale.
  final String locale;

  /// Local search text (may be empty for filter-only browsing).
  final String searchText;

  /// Result entity types to include; empty means all types.
  final Set<WikiSearchResultType> types;

  /// Exercise-class filter.
  final Set<ExerciseClass> classes;

  /// Training-category filter.
  final Set<TrainingCategory> trainingCategories;

  /// Body-area filter.
  final Set<String> bodyAreaIds;

  /// Equipment-family filter.
  final Set<String> equipmentFamilyIds;

  /// Equipment-subtype filter.
  final Set<String> equipmentSubtypeIds;

  /// Optional result bound.
  final int? limit;
}

/// A canonical muscle-group wiki entry.
final class MuscleGroupWikiEntry {
  /// Creates a muscle-group wiki entry.
  const MuscleGroupWikiEntry({
    required this.id,
    required this.name,
    required this.anatomicalName,
    required this.commonNames,
    required this.summary,
    required this.members,
    required this.bodyAreaIds,
    required this.claims,
    required this.lastReviewed,
    required this.reviewState,
  });

  /// Canonical group ID.
  final String id;

  /// Localized display name.
  final LocalizedValue name;

  /// Localized anatomical name, when available.
  final LocalizedValue? anatomicalName;

  /// Recognized common names for the requested locale.
  final List<String> commonNames;

  /// Localized readable summary; null when unavailable.
  final LocalizedValue? summary;

  /// Canonical member regions with localized display names.
  final List<WikiMuscleRegionRef> members;

  /// Derived body-area IDs.
  final List<String> bodyAreaIds;

  /// Displayable claim-level evidence.
  final List<WikiEvidenceClaim> claims;

  /// Review date.
  final LocalDate? lastReviewed;

  /// Review state (`reviewed`/`approved`).
  final String reviewState;
}

/// A lightweight canonical muscle-region reference.
final class WikiMuscleRegionRef {
  /// Creates a region reference.
  const WikiMuscleRegionRef({
    required this.id,
    required this.name,
    required this.tissueType,
  });

  /// Canonical region ID.
  final String id;

  /// Localized short name (or ID fallback when the row is unavailable).
  final LocalizedValue name;

  /// Muscle or tendon.
  final MuscleTissueType tissueType;
}

/// A lightweight canonical muscle-group reference.
final class WikiMuscleGroupRef {
  /// Creates a group reference.
  const WikiMuscleGroupRef({required this.id, required this.name});

  /// Canonical group ID.
  final String id;

  /// Localized display name (or ID fallback when the row is unavailable).
  final LocalizedValue name;
}

/// A canonical muscle/tendon region wiki entry.
final class MuscleRegionWikiEntry {
  /// Creates a muscle-region wiki entry.
  const MuscleRegionWikiEntry({
    required this.id,
    required this.tissueType,
    required this.canonicalName,
    required this.shortName,
    required this.anatomicalName,
    required this.commonNames,
    required this.summary,
    required this.primaryGroupId,
    required this.groups,
    required this.bodyAreaIds,
    required this.claims,
    required this.lastReviewed,
    required this.reviewState,
  });

  /// Canonical region ID.
  final String id;

  /// Muscle or tendon; tendons are never muscles.
  final MuscleTissueType tissueType;

  /// Localized anatomical canonical name.
  final LocalizedValue canonicalName;

  /// Localized short/common name.
  final LocalizedValue shortName;

  /// Localized anatomical name, when available.
  final LocalizedValue? anatomicalName;

  /// Recognized common names for the requested locale.
  final List<String> commonNames;

  /// Localized readable summary; null when unavailable.
  final LocalizedValue? summary;

  /// Primary group ID.
  final String primaryGroupId;

  /// All groups that include this region.
  final List<WikiMuscleGroupRef> groups;

  /// Derived body-area IDs.
  final List<String> bodyAreaIds;

  /// Displayable claim-level evidence.
  final List<WikiEvidenceClaim> claims;

  /// Review date.
  final LocalDate? lastReviewed;

  /// Review state (`reviewed`/`approved`).
  final String reviewState;
}

/// One local wiki search result.
final class WikiSearchResult {
  /// Creates a search result.
  const WikiSearchResult({
    required this.type,
    required this.id,
    required this.label,
    required this.shortDescription,
    required this.matchedAlias,
  });

  /// Entity type.
  final WikiSearchResultType type;

  /// Stable entity ID.
  final String id;

  /// Localized label.
  final LocalizedValue label;

  /// Optional localized short description.
  final LocalizedValue? shortDescription;

  /// Alias/key that matched the query, when applicable.
  final String? matchedAlias;
}

/// Exercise wiki repository (aggregate roots: wiki content/taxonomy/terms).
///
/// All reads are local and displayable-only (reviewed/approved). It never
/// fabricates citations, grades, or localized text; missing requested/fallback
/// text omits that value. E1–E3 citation-completeness validation is a content
/// gate (P1.12/P3), not something the repository invents at read time.
/// Hotlinks only expose aliases explicitly flagged `hotlink_enabled`; there is
/// no broad auto-link or tracking of wiki reads.
abstract interface class ExerciseWikiRepository {
  /// Reads an exercise's displayable wiki entry and claim-level evidence.
  Future<ExerciseWikiEntry?> readExerciseWiki(
    String exerciseId, {
    required String locale,
  });

  /// Reads displayable claims/citations for one subject (muscle, equipment,
  /// glossary term, workout structure, etc.).
  Future<List<WikiEvidenceClaim>> readClaims({
    required WikiSubjectKind subjectKind,
    required String subjectId,
    required String locale,
  });

  /// Reads localized terms, optionally by term type.
  Future<List<WikiTerm>> readTerms({required String locale, String? termType});

  /// Reads one localized term.
  Future<WikiTerm?> readTerm(String termId, {required String locale});

  /// Reads hotlink-enabled aliases for [locale] with EN fallback markers.
  Future<List<HotlinkAlias>> readHotlinkAliases({required String locale});

  /// Reads one canonical muscle-group wiki entry with claims/citations.
  Future<MuscleGroupWikiEntry?> readMuscleGroup(
    String groupId, {
    required String locale,
  });

  /// Reads one canonical muscle/tendon-region wiki entry with claims.
  Future<MuscleRegionWikiEntry?> readMuscleRegion(
    String regionId, {
    required String locale,
  });

  /// Searches and filters exercises, taxonomy entities, equipment, and terms.
  Future<List<WikiSearchResult>> search(WikiSearchQuery query);
}
