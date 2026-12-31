/// Approved P2.6 milestone catalogue and stable trigger keys.
///
/// Keys match the accepted P1.8 `milestone_crosswalk` and `milestones.key`.
/// Quote selection is deterministic: each milestone uses the primary
/// recommended quote from the accepted crosswalk. No quote is selected from
/// unapproved content and no milestone awards Zen Coins or changes D-06/D-07
/// formulas.
library;

import '../../analytics/metric_registry.dart';

/// Stable milestone trigger keys (D-49 crosswalk / SPEC §9).
final class MilestoneKeys {
  const MilestoneKeys._();

  /// Seven consecutive local days meeting all four dimension targets.
  static const String sevenConsecutiveFourDimensionTargets =
      'seven_consecutive_four_dimension_targets';

  /// First time all 24 canonical muscle groups are covered.
  static const String firstFullMuscleCoverage = 'first_full_muscle_coverage';

  /// 100 cumulative manual workouts.
  static const String hundredCumulativeWorkouts = 'hundred_cumulative_workouts';

  /// 14 consecutive local sleep-target nights.
  static const String fourteenConsecutiveSleepTargets =
      'fourteen_consecutive_sleep_targets';

  /// 30 consecutive local days with four or more meal colors.
  static const String thirtyConsecutiveDaysFourOrMoreColors =
      'thirty_consecutive_days_with_four_or_more_colors';

  /// All stable keys in catalogue order.
  static const List<String> all = [
    sevenConsecutiveFourDimensionTargets,
    firstFullMuscleCoverage,
    hundredCumulativeWorkouts,
    fourteenConsecutiveSleepTargets,
    thirtyConsecutiveDaysFourOrMoreColors,
  ];
}

/// One approved milestone definition.
final class MilestoneDefinition {
  /// Creates a milestone definition.
  const MilestoneDefinition({
    required this.key,
    required this.title,
    required this.requirement,
    required this.direction,
    required this.primaryQuoteId,
    required this.alternateQuoteIds,
  });

  /// Stable unique milestone key.
  final String key;

  /// Short neutral card heading.
  final String title;

  /// Deterministic local trigger description.
  final String requirement;

  /// Accepted P1.8 crosswalk direction (wisdom tradition).
  final String direction;

  /// Deterministic primary quote (first accepted crosswalk recommendation).
  final String primaryQuoteId;

  /// Accepted alternate quote IDs (provenance/editorial reference only; one
  /// milestone row stores one quote ID).
  final List<String> alternateQuoteIds;

  /// Every accepted recommendation, primary first.
  List<String> get recommendedQuoteIds => [
    primaryQuoteId,
    ...alternateQuoteIds,
  ];
}

/// Approved P2.6 milestone catalogue.
final class MilestoneDefinitions {
  const MilestoneDefinitions._();

  /// Canonical 24 muscle groups from the accepted P1.12 taxonomy (consumed via
  /// the shared metric registry; never re-invented here).
  static const List<String> canonicalMuscleGroups =
      AnalyticsMetricRegistry.canonicalMuscleGroupIds;

  /// Seven balanced days (Laozi / Zhuangzi).
  static const MilestoneDefinition sevenConsecutiveFourDimensionTargets =
      MilestoneDefinition(
        key: MilestoneKeys.sevenConsecutiveFourDimensionTargets,
        title: 'Seven balanced days',
        requirement:
            'Seven consecutive local days meeting the exercise, color, sleep, '
            'and hydration targets.',
        direction: 'Laozi / Zhuangzi — balance, naturalness',
        primaryQuoteId: 'Q-049',
        alternateQuoteIds: ['Q-052', 'Q-048', 'Q-054', 'Q-057', 'Q-060'],
      );

  /// First full muscle coverage (Aristotle).
  static const MilestoneDefinition firstFullMuscleCoverage =
      MilestoneDefinition(
        key: MilestoneKeys.firstFullMuscleCoverage,
        title: 'A whole body of practice',
        requirement:
            'All 24 canonical muscle groups covered by completed manual '
            'exercises.',
        direction: 'Aristotle — whole and parts',
        primaryQuoteId: 'Q-029',
        alternateQuoteIds: ['Q-025', 'Q-024', 'Q-050', 'Q-057'],
      );

  /// Hundred cumulative workouts (Seneca).
  static const MilestoneDefinition hundredCumulativeWorkouts =
      MilestoneDefinition(
        key: MilestoneKeys.hundredCumulativeWorkouts,
        title: 'A hundred practices',
        requirement: '100 completed manual workouts logged in the app.',
        direction: 'Seneca — persistence, time',
        primaryQuoteId: 'Q-033',
        alternateQuoteIds: ['Q-034', 'Q-037', 'Q-026', 'Q-056', 'Q-059'],
      );

  /// Fourteen consecutive sleep targets (Buddha / Zen).
  static const MilestoneDefinition fourteenConsecutiveSleepTargets =
      MilestoneDefinition(
        key: MilestoneKeys.fourteenConsecutiveSleepTargets,
        title: 'Fourteen quiet nights',
        requirement:
            'Fourteen consecutive local nights meeting your sleep target.',
        direction: 'Buddha / Zen — rest, awakening',
        primaryQuoteId: 'Q-008',
        alternateQuoteIds: ['Q-009', 'Q-011', 'Q-051', 'Q-062'],
      );

  /// Thirty consecutive days with four or more colors (Hippocrates). Copy uses
  /// the accepted SPEC §9 direction (food, regimen, and attention), never the
  /// apocryphal "food as medicine" line.
  static const MilestoneDefinition thirtyConsecutiveDaysFourOrMoreColors =
      MilestoneDefinition(
        key: MilestoneKeys.thirtyConsecutiveDaysFourOrMoreColors,
        title: 'Thirty colorful days',
        requirement:
            'Thirty consecutive local days with at least four meal colors '
            'logged across the day.',
        direction: 'Hippocrates — food, regimen, and attention',
        primaryQuoteId: 'Q-032',
        alternateQuoteIds: ['Q-041', 'Q-055', 'Q-011', 'Q-030'],
      );

  /// Catalogue in stable priority order.
  static const List<MilestoneDefinition> all = [
    sevenConsecutiveFourDimensionTargets,
    firstFullMuscleCoverage,
    hundredCumulativeWorkouts,
    fourteenConsecutiveSleepTargets,
    thirtyConsecutiveDaysFourOrMoreColors,
  ];

  /// Definitions keyed by stable milestone key.
  static final Map<String, MilestoneDefinition> byKey = {
    for (final definition in all) definition.key: definition,
  };

  /// Looks up a definition by [key], or returns `null` for an unknown key.
  static MilestoneDefinition? definitionFor(String key) => byKey[key];
}
