/// D-06 avatar domain read model and value types.
///
/// The D-06 score model is:
///
/// - four base visual dimensions: Muscle Definition, Posture Lightness,
///   Coat Luster, Mental Vitality (0–100, one decimal, half-up);
/// - Zen Aura = fourth root of (Muscle × Posture × Coat × Mental);
/// - Exercise = sqrt(Muscle × Posture);
/// - Zen Stability = fourth root of (Exercise × Coat × Mental × Hydration);
/// - a stage 1–5 derived from Stability with the approved 20/40/60/80 bands,
///   ±2 hysteresis, and at most one step per local day.
///
/// Unknown state is explicit (`status: unknown`, `score: null`, stable reason)
/// and is never zero-filled. The types in this file are read models produced
/// by the approved domain calculator and persisted in `monkey_state`; they do
/// not contain metric/window formulas themselves.
library;

import '../../data/repositories/avatar_state_repository.dart';
import '../../data/repositories/local_day.dart';

LocalDate? _parseDate(Object? value) {
  if (value is String) return LocalDate.tryParse(value);
  return null;
}

/// Schema version of the persisted `dimension_state_json` contract.
const int avatarDimensionStateSchemaVersion = 1;

/// Canonical 24-group taxonomy IDs used by D-06 Muscle Definition coverage.
///
/// Mirrors `docs/MUSCLE_TAXONOMY.md` and
/// `AnalyticsMetricRegistry.canonicalMuscleGroupIds`. The domain keeps the
/// canonical IDs stable; a test asserts this list matches the analytics
/// registry so the two contracts cannot drift.
abstract final class AvatarMuscleGroups {
  /// Canonical 24 group IDs in the established taxonomy order.
  static const List<String> canonicalIds = [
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

  /// Set form of [canonicalIds].
  static final Set<String> canonicalIdSet = canonicalIds.toSet();
}

/// Exact P1.10/P2.10 metric IDs consumed by the D-06 avatar domain.
abstract final class AvatarMetricIds {
  /// Strength sessions (rolling-7).
  static const strengthSessions = 'M-WRK-01';

  /// Cardio minutes (rolling-7).
  static const cardioMinutes = 'M-WRK-02';

  /// Distinct canonical muscle groups (rolling-7).
  static const muscleGroups = 'M-WRK-03';

  /// Mean distinct colors per color-tagged meal (rolling-7).
  static const mealColorDiversity = 'M-NUT-01';

  /// Color-tagged meals with 3+ colors (rolling-7).
  static const mealsWithThreeColors = 'M-NUT-02';

  /// Nights inside the current sleep target range (rolling-7).
  static const sleepTargetNights = 'M-SLP-01';

  /// Mean recovery score (rolling-7, D-08 domain output consumed).
  static const recoveryMean = 'M-SLP-02';

  /// Hydration target-hit days (rolling-7).
  static const hydrationTargetDays = 'M-HYD-01';

  /// Avatar/Zen Stability analytics metric (consumes D-06 output).
  static const avatarState = 'M-AV-01';

  /// The seven input metrics read for a D-06 recomputation.
  static const List<String> inputMetricIds = [
    strengthSessions,
    cardioMinutes,
    muscleGroups,
    mealColorDiversity,
    mealsWithThreeColors,
    sleepTargetNights,
    recoveryMean,
    hydrationTargetDays,
  ];
}

/// Known/unknown status of one D-06 dimension, pillar, or composite.
enum AvatarScoreStatus { known, unknown }

/// Stable tokens for [AvatarScoreStatus].
extension AvatarScoreStatusToken on AvatarScoreStatus {
  /// `known` or `unknown`.
  String get token => this == AvatarScoreStatus.known ? 'known' : 'unknown';
}

/// Stable unknown reasons exposed by the D-06 domain.
enum AvatarUnknownReason {
  /// A required P2.10 input is not current-reportable (empty/insufficient).
  insufficientCoverage('insufficient_coverage'),

  /// A required profile target is absent or invalid.
  noTarget('no_target'),

  /// Coat Luster needs at least three color-tagged meals in the window.
  insufficientColorTaggedMeals('insufficient_color_tagged_meals'),

  /// Mental Vitality needs at least one per-night recovery score.
  noRecoveryScores('no_recovery_scores'),

  /// A required dimension/domain for Aura, Exercise, or Stability is unknown.
  incompleteDimensions('incomplete_dimensions'),

  /// Hydration needs at least one logged water day.
  noWaterDays('no_water_days'),

  /// No derived avatar state exists yet (M-AV-01 consumption).
  noAvatarState('no_avatar_state');

  const AvatarUnknownReason(this.token);

  /// Stable contract token.
  final String token;

  /// Parses a stable token, returning `null` for unknown tokens.
  static AvatarUnknownReason? tryParse(String? token) {
    if (token == null) return null;
    for (final reason in values) {
      if (reason.token == token) return reason;
    }
    return null;
  }
}

/// One D-06 score entry: known 0–100 score or explicit unknown reason.
final class AvatarScore {
  /// Creates a known score (already rounded to one decimal by the domain).
  const AvatarScore.known(double this.score)
    : status = AvatarScoreStatus.known,
      reason = null;

  /// Creates an unknown score with a stable reason; score is never zero-filled.
  const AvatarScore.unknown(AvatarUnknownReason this.reason)
    : status = AvatarScoreStatus.unknown,
      score = null;

  /// Status token.
  final AvatarScoreStatus status;

  /// 0–100 score rounded half-up to one decimal; `null` when unknown.
  final double? score;

  /// Stable unknown reason; `null` when known.
  final AvatarUnknownReason? reason;

  /// Whether the score is known.
  bool get isKnown => status == AvatarScoreStatus.known && score != null;

  /// Visual layer level 1–5 supplied by the domain, or `null` when unknown.
  int? get level {
    final value = score;
    return value == null ? null : AvatarVisualLevels.levelForScore(value);
  }

  /// Contract JSON form (`status`, `score`, `reason`).
  Map<String, Object?> toJson() => {
    'status': status.token,
    'score': score,
    'reason': reason?.token,
  };

  /// Parses the contract JSON form. Throws [FormatException] on invalid data.
  static AvatarScore fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('Avatar score must be a JSON object.');
    }
    final status = json['status'];
    if (status == 'unknown') {
      final reason = AvatarUnknownReason.tryParse(json['reason'] as String?);
      if (reason == null) {
        throw const FormatException('Unknown avatar score reason.');
      }
      return AvatarScore.unknown(reason);
    }
    if (status == 'known') {
      final score = json['score'];
      if (score is! num || !score.isFinite || score < 0 || score > 100) {
        throw const FormatException('Known avatar score must be 0–100.');
      }
      return AvatarScore.known(score.toDouble());
    }
    throw const FormatException('Invalid avatar score status.');
  }

  @override
  bool operator ==(Object other) =>
      other is AvatarScore &&
      other.status == status &&
      other.score == score &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(status, score, reason);

  @override
  String toString() => isKnown
      ? 'AvatarScore.known($score)'
      : 'AvatarScore.unknown(${reason?.token})';
}

/// Layer levels 1–5 for the five visual dimensions.
///
/// The D-06 domain supplies these from the 0–100 scores using
/// `min(5, 1 + floor(score / 20))`; widgets never compute levels themselves.
/// Retained values keep the last confirmed visual on ordinary missing-data
/// gaps, while the score entry remains honestly unknown.
final class AvatarVisualLevels {
  /// Creates retained/current visual levels; `null` means no layer yet.
  const AvatarVisualLevels({
    this.muscleDefinition,
    this.postureLightness,
    this.coatLuster,
    this.mentalVitality,
    this.zenAura,
  });

  /// Muscle Definition layer level 1–5.
  final int? muscleDefinition;

  /// Posture Lightness layer level 1–5.
  final int? postureLightness;

  /// Coat Luster layer level 1–5.
  final int? coatLuster;

  /// Mental Vitality layer level 1–5.
  final int? mentalVitality;

  /// Zen Aura layer level 1–5.
  final int? zenAura;

  /// Maps a 0–100 score to the approved visual band 1–5.
  static int? levelForScore(double? score) {
    if (score == null || !score.isFinite) return null;
    final clamped = score.clamp(0, 100).toDouble();
    final level = 1 + (clamped / 20).floor();
    return level > 5 ? 5 : level;
  }

  /// Whether no dimension has a retained level yet.
  bool get isEmpty =>
      muscleDefinition == null &&
      postureLightness == null &&
      coatLuster == null &&
      mentalVitality == null &&
      zenAura == null;

  /// JSON form with stable snake_case layer keys.
  Map<String, Object?> toJson() => {
    'muscle_definition': muscleDefinition,
    'posture_lightness': postureLightness,
    'coat_luster': coatLuster,
    'mental_vitality': mentalVitality,
    'zen_aura': zenAura,
  };

  /// Parses a JSON map; missing keys stay `null`.
  static AvatarVisualLevels fromJson(Object? json) {
    if (json is! Map) return const AvatarVisualLevels();
    int? level(String key) {
      final value = json[key];
      if (value is int && value >= 1 && value <= 5) return value;
      return null;
    }

    return AvatarVisualLevels(
      muscleDefinition: level('muscle_definition'),
      postureLightness: level('posture_lightness'),
      coatLuster: level('coat_luster'),
      mentalVitality: level('mental_vitality'),
      zenAura: level('zen_aura'),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AvatarVisualLevels &&
      other.muscleDefinition == muscleDefinition &&
      other.postureLightness == postureLightness &&
      other.coatLuster == coatLuster &&
      other.mentalVitality == mentalVitality &&
      other.zenAura == zenAura;

  @override
  int get hashCode => Object.hash(
    muscleDefinition,
    postureLightness,
    coatLuster,
    mentalVitality,
    zenAura,
  );
}

/// Persistent stage metadata for the D-06 cadence and hysteresis rules.
final class AvatarStageState {
  /// Creates a stage state; [confirmed] is 1–5 or `null`.
  const AvatarStageState({
    this.confirmed,
    this.lastEvalLocalDate,
    this.lastChangeLocalDate,
  });

  /// Last confirmed stage 1–5, or `null` when never confirmed/cleared.
  final int? confirmed;

  /// Local date of the last stage evaluation that changed/evaluated a known
  /// Stability; at most one evaluation per local day after confirmation.
  final LocalDate? lastEvalLocalDate;

  /// Local date the confirmed stage last changed.
  final LocalDate? lastChangeLocalDate;

  /// Whether a stage is confirmed.
  bool get isConfirmed =>
      confirmed != null && confirmed! >= 1 && confirmed! <= 5;

  /// JSON form matching the D-06 stage contract.
  Map<String, Object?> toJson() => {
    'confirmed': confirmed,
    'last_eval_local_date': lastEvalLocalDate?.iso8601,
    'last_change_local_date': lastChangeLocalDate?.iso8601,
  };

  /// Parses stage metadata; invalid/missing values become `null`.
  static AvatarStageState fromJson(Object? json) {
    if (json is! Map) return const AvatarStageState();
    final rawConfirmed = json['confirmed'];
    final confirmed =
        rawConfirmed is int && rawConfirmed >= 1 && rawConfirmed <= 5
        ? rawConfirmed
        : null;
    return AvatarStageState(
      confirmed: confirmed,
      lastEvalLocalDate: _parseDate(json['last_eval_local_date']),
      lastChangeLocalDate: _parseDate(json['last_change_local_date']),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AvatarStageState &&
      other.confirmed == confirmed &&
      other.lastEvalLocalDate == lastEvalLocalDate &&
      other.lastChangeLocalDate == lastChangeLocalDate;

  @override
  int get hashCode =>
      Object.hash(confirmed, lastEvalLocalDate, lastChangeLocalDate);
}

/// Current D-06 target snapshot carried with a computed state.
///
/// Targets are current values (no target-history table). Strength sessions
/// have the approved product default of 3/week when no valid active-plan
/// target exists; cardio uses the fixed 90-minute product default and color
/// uses the fixed 3-color target. Sleep and water targets come from the
/// current profile and are never defaulted by D-06.
final class AvatarTargets {
  /// Creates a target snapshot.
  const AvatarTargets({
    required this.strengthSessionsTarget,
    required this.strengthSessionsSource,
    this.sleepTargetMin,
    this.sleepTargetMax,
    this.waterTargetCups,
  });

  /// Strength-session target per rolling 7 days (`>= 1`).
  final int strengthSessionsTarget;

  /// `default` or the active plan ID source token.
  final String strengthSessionsSource;

  /// Current profile sleep target lower bound (minutes), when valid.
  final int? sleepTargetMin;

  /// Current profile sleep target upper bound (minutes), when valid.
  final int? sleepTargetMax;

  /// Current profile water target (cups), when valid.
  final int? waterTargetCups;

  /// Approved fixed cardio target: 90 minutes per rolling 7 days.
  static const int cardioMinutesTarget = 90;

  /// Approved fixed color target: 3 distinct colors per meal.
  static const int colorTarget = 3;

  /// Whether both sleep bounds are present and valid.
  bool get hasValidSleepTarget =>
      sleepTargetMin != null &&
      sleepTargetMax != null &&
      sleepTargetMin! > 0 &&
      sleepTargetMax! >= sleepTargetMin!;

  /// Whether the water target is present and positive.
  bool get hasValidWaterTarget =>
      waterTargetCups != null && waterTargetCups! > 0;

  /// JSON target snapshot.
  Map<String, Object?> toJson() => {
    'strength_sessions': strengthSessionsTarget,
    'strength_sessions_source': strengthSessionsSource,
    'cardio_minutes': cardioMinutesTarget,
    'colors_per_meal': colorTarget,
    'sleep_minutes': hasValidSleepTarget
        ? {'min': sleepTargetMin, 'max': sleepTargetMax}
        : null,
    'water_cups': hasValidWaterTarget ? waterTargetCups : null,
  };

  /// Parses a target snapshot, falling back to approved defaults.
  static AvatarTargets fromJson(Object? json) {
    if (json is! Map) {
      return const AvatarTargets(
        strengthSessionsTarget: 3,
        strengthSessionsSource: 'default',
      );
    }
    final strength = json['strength_sessions'];
    final source = json['strength_sessions_source'];
    final sleep = json['sleep_minutes'];
    int? sleepMin;
    int? sleepMax;
    if (sleep is Map) {
      final min = sleep['min'];
      final max = sleep['max'];
      if (min is int && max is int) {
        sleepMin = min;
        sleepMax = max;
      }
    }
    final water = json['water_cups'];
    return AvatarTargets(
      strengthSessionsTarget: strength is int && strength > 0 ? strength : 3,
      strengthSessionsSource: source is String && source.isNotEmpty
          ? source
          : 'default',
      sleepTargetMin: sleepMin,
      sleepTargetMax: sleepMax,
      waterTargetCups: water is int && water > 0 ? water : null,
    );
  }
}

/// One extracted P2.10 metric reading consumed by D-06.
///
/// This is the adapter boundary between the analytics engine and the avatar
/// domain. It carries the engine's approved value, reportability, coverage,
/// components, reason, and rolling-7 window; D-06 never recomputes windows or
/// metric formulas.
final class AvatarMetricReading {
  /// Creates a metric reading snapshot.
  const AvatarMetricReading({
    required this.metricId,
    required this.value,
    required this.reportable,
    required this.coverageObserved,
    required this.coverageExpected,
    required this.coverageRatio,
    required this.coverageStatus,
    required this.coverageMinimumMet,
    required this.components,
    required this.windowStart,
    required this.windowEnd,
    this.reasonCode,
    this.displayState,
  });

  /// Exact P1.10 metric ID.
  final String metricId;

  /// Approved P2.10 primary value, or `null` when unknown/insufficient.
  final num? value;

  /// Whether the engine marked the current value as reportable.
  final bool reportable;

  /// Coverage observed units/records.
  final int? coverageObserved;

  /// Coverage expected units/records.
  final int? coverageExpected;

  /// Coverage ratio when applicable.
  final double? coverageRatio;

  /// Coverage status token (`complete`, `partial`, `insufficient`, `empty`,
  /// `not_applicable`).
  final String? coverageStatus;

  /// Whether the coverage gate is met.
  final bool coverageMinimumMet;

  /// Stable reason code from P2.10, when any.
  final String? reasonCode;

  /// Display state token (`ready`, `no_baseline`, `insufficient_data`,
  /// `empty`).
  final String? displayState;

  /// Structured engine components (never prose).
  final Map<String, Object?> components;

  /// Rolling-7 inclusive window start.
  final LocalDate windowStart;

  /// Rolling-7 inclusive window end.
  final LocalDate windowEnd;

  /// Reads an integer component when present.
  int? intComponent(String key) {
    final value = components[key];
    if (value is int) return value;
    if (value is num && value.isFinite && value == value.roundToDouble()) {
      return value.toInt();
    }
    return null;
  }

  /// Reads a numeric component when present.
  double? doubleComponent(String key) {
    final value = components[key];
    if (value is num && value.isFinite) return value.toDouble();
    return null;
  }

  /// Reads the component as a list of strings when present.
  List<String>? stringListComponent(String key) {
    final value = components[key];
    if (value is List) {
      return [
        for (final item in value)
          if (item is String) item,
      ];
    }
    return null;
  }
}

/// Rolling-7 input bundle returned by an avatar metric reader.
final class AvatarMetricInputs {
  /// Creates a metric input bundle.
  const AvatarMetricInputs({
    required this.windowStart,
    required this.windowEnd,
    required this.metrics,
  });

  /// Rolling-7 inclusive window start.
  final LocalDate windowStart;

  /// Rolling-7 inclusive window end.
  final LocalDate windowEnd;

  /// Metric readings keyed by exact P1.10 metric ID.
  final Map<String, AvatarMetricReading> metrics;
}

/// Complete derived D-06 avatar read model.
final class AvatarDerivedState {
  /// Creates a derived avatar state.
  const AvatarDerivedState({
    required this.asOfLocalDate,
    required this.windowStart,
    required this.windowEnd,
    required this.muscleDefinition,
    required this.postureLightness,
    required this.coatLuster,
    required this.mentalVitality,
    required this.hydration,
    required this.exercise,
    required this.zenAura,
    required this.zenStability,
    required this.stage,
    required this.visualLevels,
    required this.targets,
    required this.muscleGroupCoverage,
  });

  /// Local date as of which the state was evaluated.
  final LocalDate asOfLocalDate;

  /// Rolling-7 inclusive window start.
  final LocalDate windowStart;

  /// Rolling-7 inclusive window end.
  final LocalDate windowEnd;

  /// Muscle Definition base visual dimension.
  final AvatarScore muscleDefinition;

  /// Posture Lightness base visual dimension.
  final AvatarScore postureLightness;

  /// Coat Luster base visual dimension.
  final AvatarScore coatLuster;

  /// Mental Vitality base visual dimension.
  final AvatarScore mentalVitality;

  /// Hydration pillar (not a visual layer; used by Stability).
  final AvatarScore hydration;

  /// Exercise domain = GM(Muscle, Posture); used by Stability.
  final AvatarScore exercise;

  /// Zen Aura = GM of the four base visual dimensions.
  final AvatarScore zenAura;

  /// Zen Stability = GM(Exercise, Coat, Mental, Hydration); drives stages.
  final AvatarScore zenStability;

  /// Last confirmed stage and cadence metadata.
  final AvatarStageState stage;

  /// Last-confirmed/current visual layer levels 1–5 (domain supplied).
  final AvatarVisualLevels visualLevels;

  /// Current target snapshot used for this computation.
  final AvatarTargets targets;

  /// Per-group canonical coverage map for the 24 groups; empty when unknown.
  final Map<String, double> muscleGroupCoverage;

  /// Whether all four base visual dimensions are currently known.
  bool get hasAllBaseDimensions =>
      muscleDefinition.isKnown &&
      postureLightness.isKnown &&
      coatLuster.isKnown &&
      mentalVitality.isKnown;

  /// Whether Aura can be computed.
  bool get hasCompleteAura => zenAura.isKnown;

  /// Whether Stability can be computed.
  bool get hasCompleteStability => zenStability.isKnown;

  /// Stage number to display, including the neutral Stage 1 base when no
  /// stage is confirmed (the stage name/status text is rendered outside the
  /// avatar art).
  int get displayStageNumber => stage.confirmed ?? 1;

  /// Whether the displayed stage is confirmed from derived history.
  bool get hasConfirmedStage => stage.confirmed != null;

  /// Whether any detail requires more data.
  bool get hasUnknownDetails =>
      !muscleDefinition.isKnown ||
      !postureLightness.isKnown ||
      !coatLuster.isKnown ||
      !mentalVitality.isKnown ||
      !hydration.isKnown ||
      !zenAura.isKnown ||
      !zenStability.isKnown;

  /// Persisted `dimension_state_json` contract map.
  Map<String, Object?> toDimensionStateJson() => {
    'schema_version': avatarDimensionStateSchemaVersion,
    'as_of_local_date': asOfLocalDate.iso8601,
    'window': {
      'grain': 'rolling-7',
      'start': windowStart.iso8601,
      'end': windowEnd.iso8601,
    },
    'dimensions': {
      'muscle_definition': muscleDefinition.toJson(),
      'posture_lightness': postureLightness.toJson(),
      'coat_luster': coatLuster.toJson(),
      'mental_vitality': mentalVitality.toJson(),
    },
    'hydration': hydration.toJson(),
    'exercise': exercise.toJson(),
    'zen_aura': zenAura.toJson(),
    'zen_stability': zenStability.toJson(),
    'stage': stage.toJson(),
    'visual_levels': visualLevels.toJson(),
    'targets': targets.toJson(),
  };

  /// Converts to the repository persistence DTO.
  AvatarState toRepositoryState(DateTime computedAtUtc) {
    return AvatarState(
      stage: stage.confirmed,
      muscleProfile: Map.unmodifiable(muscleGroupCoverage),
      coatQuality: coatLuster.score,
      postureScore: postureLightness.score,
      auraLevel: zenAura.score,
      zenStability: zenStability.score,
      dimensionState: toDimensionStateJson(),
      lastComputedAtUtc: computedAtUtc.toUtc(),
    );
  }

  /// Parses the full derived state from a persisted [AvatarState].
  ///
  /// Returns `null` when the persisted dimension state does not carry the
  /// versioned D-06 contract (the caller treats that as no derived state
  /// rather than inventing scores).
  static AvatarDerivedState? fromRepositoryState(AvatarState state) {
    final json = state.dimensionState;
    if (json['schema_version'] != avatarDimensionStateSchemaVersion) {
      return null;
    }
    final asOf = _parseDate(json['as_of_local_date']);
    if (asOf == null) return null;
    final window = json['window'];
    if (window is! Map) return null;
    final windowStart = _parseDate(window['start']);
    final windowEnd = _parseDate(window['end']);
    if (windowStart == null || windowEnd == null) return null;
    final dimensions = json['dimensions'];
    if (dimensions is! Map) return null;
    try {
      final muscle = AvatarScore.fromJson(dimensions['muscle_definition']);
      final posture = AvatarScore.fromJson(dimensions['posture_lightness']);
      final coat = AvatarScore.fromJson(dimensions['coat_luster']);
      final mental = AvatarScore.fromJson(dimensions['mental_vitality']);
      final hydration = AvatarScore.fromJson(json['hydration']);
      final aura = AvatarScore.fromJson(json['zen_aura']);
      final stability = AvatarScore.fromJson(json['zen_stability']);
      final exercise = json.containsKey('exercise')
          ? AvatarScore.fromJson(json['exercise'])
          : const AvatarScore.unknown(AvatarUnknownReason.incompleteDimensions);
      return AvatarDerivedState(
        asOfLocalDate: asOf,
        windowStart: windowStart,
        windowEnd: windowEnd,
        muscleDefinition: muscle,
        postureLightness: posture,
        coatLuster: coat,
        mentalVitality: mental,
        hydration: hydration,
        exercise: exercise,
        zenAura: aura,
        zenStability: stability,
        stage: AvatarStageState.fromJson(json['stage']),
        visualLevels: AvatarVisualLevels.fromJson(json['visual_levels']),
        targets: AvatarTargets.fromJson(json['targets']),
        muscleGroupCoverage: Map.unmodifiable(state.muscleProfile),
      );
    } on FormatException {
      return null;
    }
  }
}
