/// Deterministic v1.0 analytics metric registry (ANALYTICS.md §4).
///
/// The registry is the single source for metric IDs, units/precision, default
/// grains/windows, coverage modes and gates, improvement signs, component
/// keys, target requirements, and provenance/action-ref expectations. It
/// contains prose only for review/documentation; insight objects never embed
/// UI prose.
library;

import '../data/repositories/repositories.dart';
import 'analytics_types.dart';

/// Metadata for one v1.0 metric.
final class AnalyticsMetricSpec {
  /// Creates a metric specification.
  const AnalyticsMetricSpec({
    required this.id,
    required this.family,
    required this.name,
    required this.definition,
    required this.unit,
    required this.storedDecimalPlaces,
    required this.displayDecimalPlaces,
    required this.defaultGrain,
    required this.supportedGrains,
    required this.coverageMode,
    required this.improvementSign,
    required this.requiresBaseline,
    required this.coverageRatioGate,
    required this.minimumValidSessions,
    required this.minimumValidRecords,
    required this.targetRequirement,
    required this.componentKeys,
    required this.actionRefTypes,
  });

  /// Exact contract metric ID.
  final String id;

  /// Metric family/domain token (`workout`, `sleep`, `nutrition`, `hydration`,
  /// `economy`, `goals`, `avatar`, `meta`).
  final String family;

  /// Human-readable dictionary name for docs/review (not UI copy).
  final String name;

  /// Human-readable dictionary definition for docs/review (not UI copy).
  final String definition;

  /// Stable unit token used in insights.
  final String unit;

  /// Decimal places applied to the stored primary value; `null` keeps the raw
  /// computed/domain value (display precision still applies in UI copy).
  final int? storedDecimalPlaces;

  /// Decimal places for display/copy formatting.
  final int displayDecimalPlaces;

  /// Default contract grain.
  final AnalyticsGrain defaultGrain;

  /// Grains the engine accepts for direct queries.
  final Set<AnalyticsGrain> supportedGrains;

  /// Coverage mode.
  final AnalyticsCoverageMode coverageMode;

  /// Per-metric improvement sign.
  final AnalyticsImprovementSign improvementSign;

  /// Whether a baseline (previous equal-length window) is required for `ready`.
  final bool requiresBaseline;

  /// Minimum coverage ratio gate for calendar/records metrics; `null` for
  /// authoritative/meta metrics.
  final double? coverageRatioGate;

  /// Minimum valid sessions for records metrics, when the contract requires
  /// session-level minimum evidence (at least two valid sessions).
  final int? minimumValidSessions;

  /// Minimum valid records for records metrics, when separate from sessions
  /// (M-WRK-04 requires at least one valid load-bearing set).
  final int? minimumValidRecords;

  /// Target requirement encoded by the contract.
  final AnalyticsTargetRequirement targetRequirement;

  /// Expected structured component keys (keys may be augmented by the engine
  /// for downstream domain needs, such as color-tagged meal counts).
  final List<String> componentKeys;

  /// Source row types expected in `action_refs`.
  final List<AnalyticsRefType> actionRefTypes;

  /// Whether this metric's result window comes from the active goal period.
  bool get usesActiveGoalPeriod => id == 'M-GOAL-01';
}

/// The complete v1.0 registry and lookup helpers.
final class AnalyticsMetricRegistry {
  const AnalyticsMetricRegistry._();

  static const Set<AnalyticsGrain> _allGrains = {
    AnalyticsGrain.day,
    AnalyticsGrain.rolling7,
    AnalyticsGrain.week,
    AnalyticsGrain.month,
  };

  /// Canonical 24 muscle group IDs from the accepted P1.12 taxonomy
  /// (docs/MUSCLE_TAXONOMY.md). Consumed as the fixed denominator; analytics
  /// never invents alternate IDs.
  static const List<String> canonicalMuscleGroupIds = [
    'abductors',
    'abs',
    'adductors',
    'biceps',
    'calves',
    'chest',
    'core',
    'deltoids',
    'forearms',
    'glutes',
    'hamstrings',
    'hip-flexors',
    'lower-back',
    'neck',
    'obliques',
    'quadriceps',
    'ribs',
    'rotator-cuff',
    'serratus',
    'shins',
    'tendons',
    'trapezius',
    'triceps',
    'upper-back',
  ];

  /// Set form of [canonicalMuscleGroupIds].
  static final Set<String> canonicalMuscleGroupIdSet = canonicalMuscleGroupIds
      .toSet();

  /// All 18 confirmed v1.0 metric specs in dictionary order.
  static const List<AnalyticsMetricSpec> metrics = [
    AnalyticsMetricSpec(
      id: 'M-WRK-01',
      family: 'workout',
      name: 'Strength sessions',
      definition:
          'Count of completed strength sessions; a strength session is a '
          'workout_logs row with kind strength and at least one completed '
          'strength set resolving to a canonical exercise.',
      unit: 'sessions',
      storedDecimalPlaces: 0,
      displayDecimalPlaces: 0,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.records,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.8,
      minimumValidSessions: 2,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [],
      actionRefTypes: [AnalyticsRefType.workoutSession],
    ),
    AnalyticsMetricSpec(
      id: 'M-WRK-02',
      family: 'workout',
      name: 'Cardio minutes',
      definition:
          'Sum of cardio duration_min over cardio sessions; sessions with a '
          'valid duration are observed, missing duration counts in expected '
          'coverage only.',
      unit: 'minutes',
      storedDecimalPlaces: 0,
      displayDecimalPlaces: 0,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.records,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.8,
      minimumValidSessions: 2,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: ['session_count'],
      actionRefTypes: [AnalyticsRefType.workoutSession],
    ),
    AnalyticsMetricSpec(
      id: 'M-WRK-03',
      family: 'workout',
      name: 'Muscle-group coverage',
      definition:
          'Number of distinct canonical muscle groups (limit 24) receiving '
          'at least one completed strength exercise in the window, using '
          'target and supporting source mappings; no duplicate group count.',
      unit: 'groups',
      storedDecimalPlaces: 0,
      displayDecimalPlaces: 0,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.records,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.8,
      minimumValidSessions: 2,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'group_ids',
        'target_group_ids',
        'supporting_group_ids',
        'target_count',
        'supporting_count',
        'expected_entries',
        'observed_entries',
        'unresolved_entries',
      ],
      actionRefTypes: [AnalyticsRefType.workoutSet],
    ),
    AnalyticsMetricSpec(
      id: 'M-WRK-04',
      family: 'workout',
      name: 'Strength training volume',
      definition:
          'Sum of reps x effective_load_kg over completed load-bearing sets; '
          'external and added_bodyweight count, lb converts to kg, and '
          'assisted/bodyweight/band/none sets are excluded. Never calories.',
      unit: 'kg',
      storedDecimalPlaces: 0,
      displayDecimalPlaces: 0,
      defaultGrain: AnalyticsGrain.week,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.records,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.8,
      minimumValidSessions: 2,
      minimumValidRecords: 1,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'sets',
        'reps',
        'total_load_kg',
        'volume_kg',
        'excluded_sets',
        'assisted_sets',
        'bodyweight_sets',
        'band_sets',
        'none_load_sets',
        'invalid_load_bearing_sets',
      ],
      actionRefTypes: [AnalyticsRefType.workoutSet],
    ),
    AnalyticsMetricSpec(
      id: 'M-SLP-01',
      family: 'sleep',
      name: 'Nights inside target range',
      definition:
          'Count of local nights with sleep duration inside the current '
          'profile sleep target range; one night per local wake date.',
      unit: 'nights',
      storedDecimalPlaces: 0,
      displayDecimalPlaces: 0,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.calendar,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.5,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.sleepRange,
      componentKeys: [
        'nights_logged',
        'nights_inside_range',
        'duplicate_nights',
      ],
      actionRefTypes: [AnalyticsRefType.sleep],
    ),
    AnalyticsMetricSpec(
      id: 'M-SLP-02',
      family: 'sleep',
      name: 'Average recovery score',
      definition:
          'Mean of the approved D-08 domain recovery score over valid local '
          'nights; analytics consumes the domain output and never recomputes '
          'the formula.',
      unit: 'domain_points',
      storedDecimalPlaces: 1,
      displayDecimalPlaces: 1,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.calendar,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.5,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.sleepRange,
      componentKeys: [
        'nights_with_score',
        'quality_average',
        'nights_logged',
        'duplicate_nights',
      ],
      actionRefTypes: [AnalyticsRefType.sleep],
    ),
    AnalyticsMetricSpec(
      id: 'M-NUT-01',
      family: 'nutrition',
      name: 'Meal color diversity',
      definition:
          'Mean number of distinct approved color categories per color-tagged '
          'meal; meals without color tags are unknown and excluded from the '
          'mean/share, never inferred as a color.',
      unit: 'colors_per_meal',
      storedDecimalPlaces: 1,
      displayDecimalPlaces: 1,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.calendar,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.5,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'meals_logged',
        'color_tagged_meals',
        'meals_without_color_tags',
        'share_with_color_tags',
        'share_red',
        'share_orange_yellow',
        'share_green',
        'share_blue_purple',
        'share_white_brown',
      ],
      actionRefTypes: [AnalyticsRefType.meal],
    ),
    AnalyticsMetricSpec(
      id: 'M-NUT-02',
      family: 'nutrition',
      name: 'Meals with 3+ colors',
      definition:
          'Count of color-tagged meals with at least three approved color '
          'categories; exposes the color-tagged meal share needed for D-06.',
      unit: 'meals',
      storedDecimalPlaces: 0,
      displayDecimalPlaces: 0,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.calendar,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.5,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'meals_logged',
        'color_tagged_meals',
        'meals_with_three_plus_colors',
        'share_with_three_plus_colors',
        'share_of_logged_meals',
      ],
      actionRefTypes: [AnalyticsRefType.meal],
    ),
    AnalyticsMetricSpec(
      id: 'M-NUT-03',
      family: 'nutrition',
      name: 'Processing mix',
      definition:
          'Share of logged meals tagged ultra-processed; whole, minimally '
          'processed, ultra-processed, and unknown counts/shares stay '
          'separate and unknown is never treated as whole/minimally processed.',
      unit: 'ratio',
      storedDecimalPlaces: null,
      displayDecimalPlaces: 1,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.calendar,
      improvementSign: AnalyticsImprovementSign.down,
      requiresBaseline: true,
      coverageRatioGate: 0.5,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'whole',
        'minimally_processed',
        'ultra_processed',
        'unknown',
        'whole_share',
        'minimally_processed_share',
        'ultra_processed_share',
        'unknown_share',
        'meals_logged',
      ],
      actionRefTypes: [AnalyticsRefType.meal],
    ),
    AnalyticsMetricSpec(
      id: 'M-NUT-04a',
      family: 'nutrition',
      name: 'Fiber richness',
      definition:
          'Mean fiber-richness rating over meals with a rating (1 low, 2 '
          'medium, 3 high; null unknown); labels are ordinal, not grams.',
      unit: 'ordinal_average',
      storedDecimalPlaces: 1,
      displayDecimalPlaces: 1,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.calendar,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.5,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'low',
        'medium',
        'high',
        'unknown',
        'rated_meals',
        'meals_logged',
      ],
      actionRefTypes: [AnalyticsRefType.meal],
    ),
    AnalyticsMetricSpec(
      id: 'M-NUT-04b',
      family: 'nutrition',
      name: 'Protein-source quality',
      definition:
          'Mean protein-source-quality rating over meals with a rating (1 '
          'low, 2 mixed, 3 high; null unknown); no gram counting or protein '
          'claims.',
      unit: 'ordinal_average',
      storedDecimalPlaces: 1,
      displayDecimalPlaces: 1,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.calendar,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.5,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'low',
        'mixed',
        'high',
        'unknown',
        'rated_meals',
        'meals_logged',
      ],
      actionRefTypes: [AnalyticsRefType.meal],
    ),
    AnalyticsMetricSpec(
      id: 'M-NUT-04c',
      family: 'nutrition',
      name: 'Water content',
      definition:
          'Mean water-content rating over meals with a rating (1 low, 2 '
          'medium, 3 high; null unknown); not a fluid-ounce or hydration-dose '
          'claim.',
      unit: 'ordinal_average',
      storedDecimalPlaces: 1,
      displayDecimalPlaces: 1,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.calendar,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.5,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'low',
        'medium',
        'high',
        'unknown',
        'rated_meals',
        'meals_logged',
      ],
      actionRefTypes: [AnalyticsRefType.meal],
    ),
    AnalyticsMetricSpec(
      id: 'M-HYD-01',
      family: 'hydration',
      name: 'Hydration target-hit days',
      definition:
          'Count of local days where summed water cups meet or exceed the '
          'current profile water target; unlogged days are coverage, not '
          'target failures.',
      unit: 'days',
      storedDecimalPlaces: 0,
      displayDecimalPlaces: 0,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.calendar,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: 0.5,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.waterCups,
      componentKeys: [
        'cups_total',
        'target_cups',
        'days_logged',
        'days_target_hit',
      ],
      actionRefTypes: [AnalyticsRefType.water],
    ),
    AnalyticsMetricSpec(
      id: 'M-ECO-01',
      family: 'economy',
      name: 'Zen Coin balance',
      definition:
          'Zen Coin balance at window end from the approved D-07 ledger '
          'balance output; earned/spent components come from window ledger '
          'rows; imported history never adds entries.',
      unit: 'coins',
      storedDecimalPlaces: 0,
      displayDecimalPlaces: 0,
      defaultGrain: AnalyticsGrain.week,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.authoritative,
      improvementSign: AnalyticsImprovementSign.neutral,
      requiresBaseline: true,
      coverageRatioGate: null,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'earned_in_window',
        'spent_in_window',
        'net_in_window',
        'entry_count',
      ],
      actionRefTypes: [AnalyticsRefType.zenTransaction],
    ),
    AnalyticsMetricSpec(
      id: 'M-ECO-02',
      family: 'economy',
      name: 'Workout streak',
      definition:
          'Current D-07 workout streak at window end from the approved '
          'scoreboard output; no data is empty, imported history is excluded.',
      unit: 'days',
      storedDecimalPlaces: 0,
      displayDecimalPlaces: 0,
      defaultGrain: AnalyticsGrain.week,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.authoritative,
      improvementSign: AnalyticsImprovementSign.up,
      requiresBaseline: true,
      coverageRatioGate: null,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: ['last_workout_local_date'],
      actionRefTypes: [],
    ),
    AnalyticsMetricSpec(
      id: 'M-GOAL-01',
      family: 'goals',
      name: 'Goal progress',
      definition:
          'Progress ratio toward the active goal from the approved goals '
          'domain; window is the active goal period; analytics never rolls '
          'periods or computes goal current.',
      unit: 'ratio',
      storedDecimalPlaces: null,
      displayDecimalPlaces: 1,
      defaultGrain: AnalyticsGrain.goalPeriod,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.authoritative,
      improvementSign: AnalyticsImprovementSign.towardTarget,
      requiresBaseline: false,
      coverageRatioGate: null,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.goalProgress,
      componentKeys: [
        'goal_type',
        'current',
        'target',
        'period',
        'goal_id',
        'metric_key',
      ],
      actionRefTypes: [AnalyticsRefType.goal],
    ),
    AnalyticsMetricSpec(
      id: 'M-AV-01',
      family: 'avatar',
      name: 'Zen Stability and avatar state',
      definition:
          'Zen Stability and avatar state copied from the approved D-06 '
          'domain service; components include stage, dimensions, Aura, and '
          'four-dimension balance; never recomputed.',
      unit: 'domain_points',
      storedDecimalPlaces: null,
      displayDecimalPlaces: 1,
      defaultGrain: AnalyticsGrain.week,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.authoritative,
      improvementSign: AnalyticsImprovementSign.domainDefined,
      requiresBaseline: false,
      coverageRatioGate: null,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'stage',
        'muscle_definition',
        'posture_lightness',
        'coat_luster',
        'mental_vitality',
        'zen_aura',
        'four_dimension_balance',
      ],
      actionRefTypes: [],
    ),
    AnalyticsMetricSpec(
      id: 'M-COV-01',
      family: 'meta',
      name: 'Coverage across active domains',
      definition:
          'Meta coverage ratio across active domains with per-metric and '
          'per-domain coverage components; report-only and no trend gate. It '
          'never replaces each metric\'s own coverage gate.',
      unit: 'ratio',
      storedDecimalPlaces: null,
      displayDecimalPlaces: 1,
      defaultGrain: AnalyticsGrain.rolling7,
      supportedGrains: _allGrains,
      coverageMode: AnalyticsCoverageMode.meta,
      improvementSign: AnalyticsImprovementSign.neutral,
      requiresBaseline: false,
      coverageRatioGate: null,
      minimumValidSessions: null,
      minimumValidRecords: null,
      targetRequirement: AnalyticsTargetRequirement.none,
      componentKeys: [
        'per_metric_coverage',
        'per_domain_coverage',
        'active_metrics',
        'reportable_metrics',
      ],
      actionRefTypes: [],
    ),
  ];

  /// Registry lookup by exact metric ID.
  static final Map<String, AnalyticsMetricSpec> byId = {
    for (final spec in metrics) spec.id: spec,
  };

  /// All exact metric IDs in dictionary order.
  static List<String> get metricIds =>
      metrics.map((spec) => spec.id).toList(growable: false);

  /// Fixed weekly-recap priority from ANALYTICS.md §6.1.
  static const List<String> weeklyRecapPriority = [
    'M-WRK-04',
    'M-WRK-01',
    'M-SLP-02',
    'M-NUT-02',
    'M-HYD-01',
    'M-ECO-01',
    'M-GOAL-01',
    'M-AV-01',
    'M-WRK-02',
    'M-WRK-03',
    'M-SLP-01',
    'M-NUT-01',
    'M-NUT-03',
    'M-NUT-04a',
    'M-NUT-04b',
    'M-NUT-04c',
    'M-ECO-02',
    'M-COV-01',
  ];

  /// Returns the spec for [metricId] or throws [ArgumentError].
  static AnalyticsMetricSpec requireMetric(String metricId) {
    final spec = byId[metricId];
    if (spec == null) {
      throw ArgumentError.value(
        metricId,
        'metricId',
        'Unknown analytics metric',
      );
    }
    return spec;
  }
}
