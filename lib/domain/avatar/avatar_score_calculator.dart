/// Pure D-06 score calculator.
///
/// This is the single production implementation of the confirmed D-06
/// formulas, rounding, unknown handling, stage bands, hysteresis, and cadence:
///
/// ```text
/// F = 100 × min(S / T_s, 1)
/// C = 100 × G / 24
/// Muscle = 0.5 F + 0.5 C
/// Posture = 100 × min(M_c / 90, 1)
/// V = 100 × min(Cmean / 3, 1)
/// Coat = 0.5 V + 0.5 (100 × S3)
/// Mental = 0.6 Rmean + 0.4 (100 × Hrate)
/// H = 100 × (M-HYD-01 value / coverage.observed)
/// Exercise = sqrt(Muscle × Posture)
/// Aura = (Muscle × Posture × Coat × Mental)^(1/4)
/// Stability = (Exercise × Coat × Mental × Hydration)^(1/4)
/// ```
///
/// Inputs are already-computed P2.10 rolling-7 readings; this file never
/// computes a metric window, coverage gate, or primary value. Scores and
/// composites are rounded half-up to one decimal before storage and stage
/// evaluation. Unknown is `null` with a reason, never zero.
library;

import 'dart:math' as math;

import '../../data/repositories/local_day.dart';
import 'avatar_types.dart';

/// Exact non-negative rational helper for half-up decimal rounding.
final class _Fraction {
  _Fraction(this.numerator, this.denominator)
    : assert(denominator > 0),
      assert(numerator >= 0);

  final int numerator;
  final int denominator;

  _Fraction operator +(_Fraction other) => _Fraction(
    numerator * other.denominator + other.numerator * denominator,
    denominator * other.denominator,
  );

  /// Rounds this fraction half-up to one decimal.
  double toRoundedOneDecimal() {
    final tenths = (20 * numerator + denominator) ~/ (2 * denominator);
    return tenths / 10;
  }
}

/// D-06 stage band, entry/exit hysteresis, and cadence rules.
abstract final class AvatarStageRules {
  /// Minimum stage number.
  static const int minStage = 1;

  /// Maximum stage number.
  static const int maxStage = 5;

  /// Initial band assignment used when a stage is first confirmed.
  ///
  /// Bands: 0–19.9 → 1, 20–39.9 → 2, 40–59.9 → 3, 60–79.9 → 4, 80–100 → 5.
  static int initialStageFor(double stability) {
    final value = stability.clamp(0, 100).toDouble();
    if (value >= 80) return 5;
    if (value >= 60) return 4;
    if (value >= 40) return 3;
    if (value >= 20) return 2;
    return 1;
  }

  /// Entry threshold for promoting into [stage], or `null` for stage 1.
  ///
  /// Stage 2: ≥22.0, stage 3: ≥42.0, stage 4: ≥62.0, stage 5: ≥82.0.
  static double? entryThresholdFor(int stage) => switch (stage) {
    2 => 22.0,
    3 => 42.0,
    4 => 62.0,
    5 => 82.0,
    _ => null,
  };

  /// Exit threshold for leaving [stage] downward, or `null` for stage 1.
  ///
  /// Stage 2: <18.0, stage 3: <38.0, stage 4: <58.0, stage 5: <78.0.
  static double? exitThresholdFor(int stage) => switch (stage) {
    2 => 18.0,
    3 => 38.0,
    4 => 58.0,
    5 => 78.0,
    _ => null,
  };

  /// Resolves stage state for a known, already-rounded [stability] on [today].
  ///
  /// - no confirmed stage: initial band assignment directly (no hysteresis);
  /// - after confirmation: at most one step up/down per local day;
  /// - at most one evaluation per local day (`lastEvalLocalDate == today`
  ///   holds the previous state);
  /// - stage 3 → 4 requires ≥62.0, stage 4 → 3 requires <58.0, and so on.
  static AvatarStageState resolve({
    required AvatarStageState previous,
    required double stability,
    required LocalDate today,
  }) {
    final value = stability.clamp(0, 100).toDouble();
    if (!previous.isConfirmed) {
      final initial = initialStageFor(value);
      return AvatarStageState(
        confirmed: initial,
        lastEvalLocalDate: today,
        lastChangeLocalDate: today,
      );
    }
    final current = previous.confirmed!;
    if (previous.lastEvalLocalDate == today) {
      return previous;
    }

    var next = current;
    if (current < maxStage) {
      final entry = entryThresholdFor(current + 1);
      if (entry != null && value >= entry) {
        next = current + 1;
      }
    }
    if (next == current) {
      final exit = exitThresholdFor(current);
      if (exit != null && value < exit) {
        next = current - 1;
      }
    }
    return AvatarStageState(
      confirmed: next,
      lastEvalLocalDate: today,
      lastChangeLocalDate: next != current
          ? today
          : previous.lastChangeLocalDate,
    );
  }
}

/// Pure D-06 calculator over P2.10 readings and current targets.
final class AvatarScoreCalculator {
  /// Creates the stateless calculator.
  const AvatarScoreCalculator();

  /// Computes the complete derived avatar state.
  ///
  /// [metrics] carries already-gated P2.10 rolling-7 readings. [previousStage]
  /// and [previousVisualLevels] come from the persisted derived cache.
  /// [evidenceRemoved] is supplied by the caller after an explicit source
  /// edit/delete so a confirmed stage whose supporting evidence was removed is
  /// cleared rather than retained. Ordinary missing-data gaps do not set it.
  AvatarDerivedState compute({
    required LocalDate asOfLocalDate,
    required AvatarMetricInputs inputs,
    required AvatarTargets targets,
    required AvatarStageState previousStage,
    required AvatarVisualLevels previousVisualLevels,
    required bool evidenceRemoved,
  }) {
    final muscleDefinition = _muscleDefinition(inputs, targets);
    final postureLightness = _postureLightness(inputs);
    final coatLuster = _coatLuster(inputs);
    final mentalVitality = _mentalVitality(inputs, targets);
    final hydration = _hydration(inputs, targets);

    final exercise = muscleDefinition.isKnown && postureLightness.isKnown
        ? AvatarScore.known(
            _roundDoubleTenths(
              math.sqrt((muscleDefinition.score! * postureLightness.score!)),
            ),
          )
        : const AvatarScore.unknown(AvatarUnknownReason.incompleteDimensions);

    final zenAura =
        muscleDefinition.isKnown &&
            postureLightness.isKnown &&
            coatLuster.isKnown &&
            mentalVitality.isKnown
        ? AvatarScore.known(
            _roundDoubleTenths(
              _geometricMean4([
                muscleDefinition.score!,
                postureLightness.score!,
                coatLuster.score!,
                mentalVitality.score!,
              ]),
            ),
          )
        : const AvatarScore.unknown(AvatarUnknownReason.incompleteDimensions);

    final zenStability =
        exercise.isKnown &&
            coatLuster.isKnown &&
            mentalVitality.isKnown &&
            hydration.isKnown
        ? AvatarScore.known(
            _roundDoubleTenths(
              _geometricMean4([
                exercise.score!,
                coatLuster.score!,
                mentalVitality.score!,
                hydration.score!,
              ]),
            ),
          )
        : const AvatarScore.unknown(AvatarUnknownReason.incompleteDimensions);

    final stabilityKnown = zenStability.isKnown;
    late final AvatarStageState stage;
    late final AvatarVisualLevels visualLevels;
    if (evidenceRemoved && !stabilityKnown) {
      // D-06: do not retain a stage whose evidence was explicitly removed.
      stage = const AvatarStageState();
      visualLevels = const AvatarVisualLevels();
    } else if (stabilityKnown) {
      stage = AvatarStageRules.resolve(
        previous: previousStage,
        stability: zenStability.score!,
        today: asOfLocalDate,
      );
      visualLevels = _currentVisualLevels(
        muscle: muscleDefinition,
        posture: postureLightness,
        coat: coatLuster,
        mental: mentalVitality,
        aura: zenAura,
        previous: previousVisualLevels,
      );
    } else {
      // Ordinary gap: retain the last confirmed stage and layers, update any
      // dimensions that are still known, and keep the detail view honest.
      stage = previousStage;
      visualLevels = _currentVisualLevels(
        muscle: muscleDefinition,
        posture: postureLightness,
        coat: coatLuster,
        mental: mentalVitality,
        aura: zenAura,
        previous: previousVisualLevels,
      );
    }

    return AvatarDerivedState(
      asOfLocalDate: asOfLocalDate,
      windowStart: inputs.windowStart,
      windowEnd: inputs.windowEnd,
      muscleDefinition: muscleDefinition,
      postureLightness: postureLightness,
      coatLuster: coatLuster,
      mentalVitality: mentalVitality,
      hydration: hydration,
      exercise: exercise,
      zenAura: zenAura,
      zenStability: zenStability,
      stage: stage,
      visualLevels: visualLevels,
      targets: targets,
      muscleGroupCoverage: _muscleGroupCoverage(inputs),
    );
  }

  AvatarScore _muscleDefinition(
    AvatarMetricInputs inputs,
    AvatarTargets targets,
  ) {
    final sessions = inputs.metrics[AvatarMetricIds.strengthSessions];
    final groups = inputs.metrics[AvatarMetricIds.muscleGroups];
    if (sessions == null ||
        !sessions.reportable ||
        sessions.value == null ||
        groups == null ||
        !groups.reportable ||
        groups.value == null) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    final target = targets.strengthSessionsTarget;
    if (target <= 0) {
      return const AvatarScore.unknown(AvatarUnknownReason.noTarget);
    }
    final sTenths = _toTenths(sessions.value);
    final gTenths = _toTenths(groups.value);
    if (sTenths == null || gTenths == null || sTenths < 0 || gTenths < 0) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    final targetTenths = target * 10;
    final fTerm = sTenths >= targetTenths
        ? _Fraction(50, 1)
        : _Fraction(50 * sTenths, targetTenths);
    final cappedGroupTenths = gTenths > 240 ? 240 : gTenths;
    final cTerm = _Fraction(5 * cappedGroupTenths, 24);
    return AvatarScore.known((fTerm + cTerm).toRoundedOneDecimal());
  }

  AvatarScore _postureLightness(AvatarMetricInputs inputs) {
    final cardio = inputs.metrics[AvatarMetricIds.cardioMinutes];
    if (cardio == null || !cardio.reportable || cardio.value == null) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    final minutesTenths = _toTenths(cardio.value);
    if (minutesTenths == null || minutesTenths < 0) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    final targetTenths = AvatarTargets.cardioMinutesTarget * 10;
    final capped = minutesTenths > targetTenths ? targetTenths : minutesTenths;
    return AvatarScore.known(_Fraction(capped, 9).toRoundedOneDecimal());
  }

  AvatarScore _coatLuster(AvatarMetricInputs inputs) {
    final diversity = inputs.metrics[AvatarMetricIds.mealColorDiversity];
    final threePlus = inputs.metrics[AvatarMetricIds.mealsWithThreeColors];
    if (diversity == null ||
        !diversity.reportable ||
        diversity.value == null ||
        threePlus == null ||
        !threePlus.reportable ||
        threePlus.value == null) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    final cmeanTenths = _toTenths(diversity.value);
    final count3Tenths = _toTenths(threePlus.value);
    final tagged =
        diversity.intComponent('color_tagged_meals') ??
        threePlus.intComponent('color_tagged_meals');
    if (cmeanTenths == null ||
        cmeanTenths < 0 ||
        count3Tenths == null ||
        count3Tenths < 0) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    if (tagged == null || tagged < 3) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientColorTaggedMeals,
      );
    }
    final cappedCmeanTenths = cmeanTenths > 30 ? 30 : cmeanTenths;
    final vTerm = _Fraction(5 * cappedCmeanTenths, 3);
    final maxCountTenths = tagged * 10;
    final cappedCountTenths = count3Tenths > maxCountTenths
        ? maxCountTenths
        : count3Tenths;
    final sTerm = _Fraction(50 * cappedCountTenths, maxCountTenths);
    return AvatarScore.known((vTerm + sTerm).toRoundedOneDecimal());
  }

  AvatarScore _mentalVitality(
    AvatarMetricInputs inputs,
    AvatarTargets targets,
  ) {
    if (!targets.hasValidSleepTarget) {
      return const AvatarScore.unknown(AvatarUnknownReason.noTarget);
    }
    final sleepTarget = inputs.metrics[AvatarMetricIds.sleepTargetNights];
    final recovery = inputs.metrics[AvatarMetricIds.recoveryMean];
    if (sleepTarget == null ||
        !sleepTarget.reportable ||
        sleepTarget.value == null ||
        recovery == null ||
        !recovery.reportable ||
        recovery.value == null) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    final nightsWithScore = recovery.intComponent('nights_with_score');
    if (nightsWithScore != null && nightsWithScore <= 0) {
      return const AvatarScore.unknown(AvatarUnknownReason.noRecoveryScores);
    }
    final nightsLogged = sleepTarget.intComponent('nights_logged');
    if (nightsLogged == null || nightsLogged <= 0) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    final rmeanTenths = _toTenths(recovery.value);
    final insideTenths = _toTenths(sleepTarget.value);
    if (rmeanTenths == null ||
        rmeanTenths < 0 ||
        insideTenths == null ||
        insideTenths < 0) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    final cappedInsideTenths = insideTenths > nightsLogged * 10
        ? nightsLogged * 10
        : insideTenths;
    final rmeanTerm = _Fraction(3 * rmeanTenths, 50);
    final hitTerm = _Fraction(4 * cappedInsideTenths, nightsLogged);
    return AvatarScore.known((rmeanTerm + hitTerm).toRoundedOneDecimal());
  }

  AvatarScore _hydration(AvatarMetricInputs inputs, AvatarTargets targets) {
    if (!targets.hasValidWaterTarget) {
      return const AvatarScore.unknown(AvatarUnknownReason.noTarget);
    }
    final hydration = inputs.metrics[AvatarMetricIds.hydrationTargetDays];
    if (hydration == null || !hydration.reportable || hydration.value == null) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    final observed =
        hydration.coverageObserved ?? hydration.intComponent('days_logged');
    if (observed == null || observed <= 0) {
      return const AvatarScore.unknown(AvatarUnknownReason.noWaterDays);
    }
    final hitTenths = _toTenths(hydration.value);
    if (hitTenths == null || hitTenths < 0) {
      return const AvatarScore.unknown(
        AvatarUnknownReason.insufficientCoverage,
      );
    }
    final maxHitTenths = observed * 10;
    final cappedHitTenths = hitTenths > maxHitTenths ? maxHitTenths : hitTenths;
    return AvatarScore.known(
      _Fraction(10 * cappedHitTenths, observed).toRoundedOneDecimal(),
    );
  }

  Map<String, double> _muscleGroupCoverage(AvatarMetricInputs inputs) {
    final groups = inputs.metrics[AvatarMetricIds.muscleGroups];
    if (groups == null || !groups.reportable || groups.value == null) {
      return const {};
    }
    final covered = groups.stringListComponent('group_ids');
    if (covered == null) return const {};
    final coveredSet = covered.toSet();
    return {
      for (final id in AvatarMuscleGroups.canonicalIds)
        id: coveredSet.contains(id) ? 1.0 : 0.0,
    };
  }

  AvatarVisualLevels _currentVisualLevels({
    required AvatarScore muscle,
    required AvatarScore posture,
    required AvatarScore coat,
    required AvatarScore mental,
    required AvatarScore aura,
    required AvatarVisualLevels previous,
  }) {
    return AvatarVisualLevels(
      muscleDefinition: muscle.isKnown
          ? muscle.level
          : previous.muscleDefinition,
      postureLightness: posture.isKnown
          ? posture.level
          : previous.postureLightness,
      coatLuster: coat.isKnown ? coat.level : previous.coatLuster,
      mentalVitality: mental.isKnown ? mental.level : previous.mentalVitality,
      zenAura: aura.isKnown ? aura.level : previous.zenAura,
    );
  }

  double _geometricMean4(List<double> values) {
    var product = 1.0;
    for (final value in values) {
      product *= value;
    }
    return math.sqrt(math.sqrt(product));
  }

  double _roundDoubleTenths(double value) {
    if (!value.isFinite || value <= 0) return 0;
    final clamped = value > 100 ? 100.0 : value;
    return ((clamped * 10 + 0.5 + 1e-9).floor()) / 10;
  }

  int? _toTenths(num? value) {
    if (value == null) return null;
    if (value is int) return value * 10;
    final asDouble = value.toDouble();
    if (!asDouble.isFinite) return null;
    return (asDouble * 10).round();
  }
}
