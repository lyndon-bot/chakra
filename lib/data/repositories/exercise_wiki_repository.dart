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
  });

  /// Stable claim ID.
  final int id;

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
  });

  /// Stable citation ID.
  final int id;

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
  const WikiEvidenceClaim({required this.claim, required this.citations});

  /// Claim.
  final WikiClaim claim;

  /// Citations supporting this claim (may be empty only for E4).
  final List<WikiCitation> citations;
}

/// Full exercise wiki entry: library detail plus evidence claims.
final class ExerciseWikiEntry {
  /// Creates an exercise wiki entry.
  const ExerciseWikiEntry({required this.exercise, required this.claims});

  /// Localized exercise detail from the library contract.
  final ExerciseDetail exercise;

  /// Displayable claim-level evidence.
  final List<WikiEvidenceClaim> claims;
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
  });

  /// Owning term ID.
  final String termId;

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

  /// Searches and filters exercises, taxonomy entities, equipment, and terms.
  Future<List<WikiSearchResult>> search(WikiSearchQuery query);
}
