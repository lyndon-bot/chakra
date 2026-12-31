import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/domain/avatar/avatar.dart';

import 'avatar_test_support.dart';

AvatarDerivedState _compute({
  AvatarMetricInputs? inputs,
  AvatarTargets? targets,
  AvatarStageState previousStage = const AvatarStageState(),
  AvatarVisualLevels previousVisual = const AvatarVisualLevels(),
  bool evidenceRemoved = false,
}) {
  return avatarStateFromInputs(
    inputs: inputs ?? avatarInputs(),
    targets: targets ?? avatarTargets(),
    previousStage: previousStage,
    previousVisual: previousVisual,
    evidenceRemoved: evidenceRemoved,
  );
}

void main() {
  group('D-06 dimensions and composites', () {
    test(
      'complete balance produces 75.0 dimensions, Aura, Stability, Stage 4',
      () {
        final state = _compute();

        expect(state.muscleDefinition.score, 75.0);
        expect(state.postureLightness.score, 75.0);
        expect(state.coatLuster.score, 75.0);
        expect(state.mentalVitality.score, 75.0);
        expect(state.hydration.score, 75.0);
        expect(state.exercise.score, 75.0);
        expect(state.zenAura.score, 75.0);
        expect(state.zenStability.score, 75.0);

        expect(state.stage.confirmed, 4);
        expect(state.stage.lastEvalLocalDate, testAvatarDate);
        expect(state.stage.lastChangeLocalDate, testAvatarDate);
        expect(state.asOfLocalDate, testAvatarDate);
        expect(state.windowStart, LocalDate(2026, 12, 24));
        expect(state.windowEnd, testAvatarDate);

        expect(state.muscleDefinition.level, 4);
        expect(state.postureLightness.level, 4);
        expect(state.coatLuster.level, 4);
        expect(state.mentalVitality.level, 4);
        expect(state.zenAura.level, 4);
        expect(state.visualLevels.muscleDefinition, 4);
        expect(state.visualLevels.zenAura, 4);

        expect(state.muscleGroupCoverage.length, 24);
        expect(state.muscleGroupCoverage['chest'], 1.0);
        expect(state.muscleGroupCoverage['upper-back'], 0.0);
      },
    );

    test(
      'muscle formula uses strength target and canonical 24-group coverage',
      () {
        final state = _compute(
          targets: avatarTargets(
            strengthSessionsTarget: 5,
            strengthSessionsSource: 'plan:9',
          ),
        );
        // F = 100 * min(3/5, 1) = 60; C = 100 * 12/24 = 50; Muscle = 55.0.
        expect(state.muscleDefinition.score, 55.0);

        final capped = _compute(
          inputs: avatarInputs(
            strengthSessions: 8,
            muscleGroups: 24,
            groupIds: AvatarMuscleGroups.canonicalIds,
          ),
          targets: avatarTargets(strengthSessionsTarget: 5),
        );
        expect(capped.muscleDefinition.score, 100.0);
      },
    );

    test('posture formula caps cardio at the 90-minute default', () {
      final defaultState = _compute();
      expect(defaultState.postureLightness.score, 75.0);
      final capped = _compute(inputs: avatarInputs(cardioMinutes: 120));
      expect(capped.postureLightness.score, 100.0);
    });

    test('coat formula excludes untagged meals and needs 3 tagged meals', () {
      final state = _compute(
        inputs: avatarInputs(
          colorMean: 2.4,
          colorTaggedMeals: 4,
          mealsThreePlus: 2,
        ),
      );
      // V = 100 * min(2.4/3, 1) = 80; S3 = 2/4 = 0.5 -> 0.5*80 + 0.5*50.
      expect(state.coatLuster.score, 65.0);

      final tooFew = _compute(
        inputs: avatarInputs(
          colorMean: 3.0,
          colorTaggedMeals: 2,
          mealsThreePlus: 2,
        ),
      );
      expect(tooFew.coatLuster.isKnown, isFalse);
      expect(
        tooFew.coatLuster.reason,
        AvatarUnknownReason.insufficientColorTaggedMeals,
      );
      expect(tooFew.zenAura.isKnown, isFalse);
      expect(tooFew.zenStability.isKnown, isFalse);
    });

    test('mental formula uses recovery mean and target-hit rate', () {
      final state = _compute(
        inputs: avatarInputs(
          recoveryMean: 82.3,
          nightsInside: 3,
          nightsLogged: 4,
          nightsWithScore: 4,
        ),
      );
      // 0.6 * 82.3 + 0.4 * (100 * 3/4) = 49.38 + 30 = 79.38 -> 79.4.
      expect(state.mentalVitality.score, 79.4);
    });

    test('hydration uses target-hit days over observed logged water days', () {
      final state = _compute(
        inputs: avatarInputs(hydrationHits: 1, hydrationObserved: 4),
      );
      expect(state.hydration.score, 25.0);
    });

    test('geometric balance prevents high dimensions hiding a low one', () {
      final state = _compute(
        inputs: avatarInputs(
          strengthSessions: 3,
          muscleGroups: 24,
          groupIds: AvatarMuscleGroups.canonicalIds,
          cardioMinutes: 90,
          colorMean: 3.0,
          colorTaggedMeals: 3,
          mealsThreePlus: 3,
          recoveryMean: 25.0,
          nightsInside: 1,
          nightsLogged: 4,
          nightsWithScore: 4,
          hydrationHits: 1,
          hydrationObserved: 4,
        ),
      );
      expect(state.muscleDefinition.score, 100.0);
      expect(state.postureLightness.score, 100.0);
      expect(state.coatLuster.score, 100.0);
      expect(state.mentalVitality.score, 25.0);
      expect(state.hydration.score, 25.0);
      expect(state.zenAura.score, 70.7);
      expect(state.exercise.score, 100.0);
      expect(state.zenStability.score, 50.0);
      expect(state.stage.confirmed, 3);
    });
  });

  group('D-06 unknown, retention, and deletion behavior', () {
    test('all missing produces unknown scores and no stage, never zero', () {
      final state = _compute(inputs: missingAvatarInputs());
      for (final score in [
        state.muscleDefinition,
        state.postureLightness,
        state.coatLuster,
        state.mentalVitality,
        state.hydration,
        state.exercise,
        state.zenAura,
        state.zenStability,
      ]) {
        expect(score.isKnown, isFalse);
        expect(score.score, isNull);
        expect(score.reason, isNotNull);
      }
      expect(state.stage.confirmed, isNull);
      expect(state.visualLevels.isEmpty, isTrue);
      expect(state.muscleGroupCoverage, isEmpty);
      expect(state.hasUnknownDetails, isTrue);
    });

    test(
      'one missing dimension makes Aura/Stability unknown and keeps stage',
      () {
        final previousStage = AvatarStageState(
          confirmed: 3,
          lastEvalLocalDate: LocalDate(2026, 12, 29),
          lastChangeLocalDate: LocalDate(2026, 12, 20),
        );
        const previousVisual = AvatarVisualLevels(
          muscleDefinition: 3,
          postureLightness: 3,
          coatLuster: 4,
          mentalVitality: 4,
          zenAura: 4,
        );
        final state = _compute(
          inputs: avatarInputs(
            diversityReportable: false,
            threePlusReportable: false,
          ),
          previousStage: previousStage,
          previousVisual: previousVisual,
        );

        expect(state.muscleDefinition.score, 75.0);
        expect(state.coatLuster.isKnown, isFalse);
        expect(
          state.coatLuster.reason,
          AvatarUnknownReason.insufficientCoverage,
        );
        expect(state.zenAura.isKnown, isFalse);
        expect(state.zenStability.isKnown, isFalse);
        expect(state.zenAura.reason, AvatarUnknownReason.incompleteDimensions);
        expect(
          state.zenStability.reason,
          AvatarUnknownReason.incompleteDimensions,
        );
        expect(state.exercise.score, 75.0);

        // Stage is retained without evaluation; last dates are unchanged.
        expect(state.stage.confirmed, 3);
        expect(state.stage.lastEvalLocalDate, LocalDate(2026, 12, 29));
        expect(state.stage.lastChangeLocalDate, LocalDate(2026, 12, 20));

        // Known dimensions update; unknown Coat/Aura keep the last visual.
        expect(state.visualLevels.muscleDefinition, 4);
        expect(state.visualLevels.coatLuster, 4);
        expect(state.visualLevels.mentalVitality, 4);
        expect(state.visualLevels.zenAura, 4);
      },
    );

    test('rest week retains stage 3 and its visual, with null score', () {
      final previousStage = AvatarStageState(
        confirmed: 3,
        lastEvalLocalDate: LocalDate(2026, 12, 29),
        lastChangeLocalDate: LocalDate(2026, 12, 20),
      );
      const previousVisual = AvatarVisualLevels(
        muscleDefinition: 4,
        postureLightness: 4,
        coatLuster: 4,
        mentalVitality: 4,
        zenAura: 4,
      );
      final state = _compute(
        inputs: avatarInputs(
          strengthReportable: false,
          groupsReportable: false,
        ),
        previousStage: previousStage,
        previousVisual: previousVisual,
      );
      expect(state.muscleDefinition.isKnown, isFalse);
      expect(state.muscleDefinition.score, isNull);
      expect(
        state.muscleDefinition.reason,
        AvatarUnknownReason.insufficientCoverage,
      );
      expect(state.stage.confirmed, 3);
      expect(state.stage.lastEvalLocalDate, LocalDate(2026, 12, 29));
      expect(state.visualLevels.muscleDefinition, 4);
      expect(state.muscleGroupCoverage, isEmpty);
      expect(state.zenAura.isKnown, isFalse);
      expect(state.zenStability.isKnown, isFalse);
    });

    test(
      'target removal produces no_target and keeps the last stage/visual',
      () {
        final previousStage = AvatarStageState(
          confirmed: 3,
          lastEvalLocalDate: LocalDate(2026, 12, 29),
          lastChangeLocalDate: LocalDate(2026, 12, 20),
        );
        const previousVisual = AvatarVisualLevels(
          muscleDefinition: 4,
          postureLightness: 4,
          coatLuster: 4,
          mentalVitality: 1,
          zenAura: 2,
        );
        final state = _compute(
          targets: avatarTargets(sleepTargetMin: null, sleepTargetMax: null),
          previousStage: previousStage,
          previousVisual: previousVisual,
        );
        expect(state.mentalVitality.isKnown, isFalse);
        expect(state.mentalVitality.reason, AvatarUnknownReason.noTarget);
        expect(state.zenAura.isKnown, isFalse);
        expect(state.zenStability.isKnown, isFalse);
        expect(state.hydration.score, 75.0);
        expect(state.exercise.score, 75.0);
        expect(state.stage.confirmed, 3);
        expect(state.stage.lastEvalLocalDate, LocalDate(2026, 12, 29));
        expect(state.visualLevels.mentalVitality, 1);
        expect(state.visualLevels.zenAura, 2);
      },
    );

    test('water target removal leaves Aura known but Stability unknown', () {
      final previousStage = AvatarStageState(
        confirmed: 3,
        lastEvalLocalDate: LocalDate(2026, 12, 29),
        lastChangeLocalDate: LocalDate(2026, 12, 20),
      );
      final state = _compute(
        targets: avatarTargets(waterTargetCups: null),
        previousStage: previousStage,
      );
      expect(state.hydration.isKnown, isFalse);
      expect(state.hydration.reason, AvatarUnknownReason.noTarget);
      expect(state.zenAura.score, 75.0);
      expect(state.zenStability.isKnown, isFalse);
      expect(
        state.zenStability.reason,
        AvatarUnknownReason.incompleteDimensions,
      );
      expect(state.stage.confirmed, 3);
      expect(state.stage.lastEvalLocalDate, LocalDate(2026, 12, 29));
    });

    test(
      'water metric below coverage keeps Aura known and Stability unknown',
      () {
        final state = _compute(
          inputs: avatarInputs(hydrationReportable: false),
        );
        expect(state.hydration.isKnown, isFalse);
        expect(
          state.hydration.reason,
          AvatarUnknownReason.insufficientCoverage,
        );
        expect(state.zenAura.score, 75.0);
        expect(state.zenStability.isKnown, isFalse);
      },
    );

    test('deleted evidence clears confirmed stage and visual state', () {
      final previousStage = AvatarStageState(
        confirmed: 3,
        lastEvalLocalDate: LocalDate(2026, 12, 29),
        lastChangeLocalDate: LocalDate(2026, 12, 20),
      );
      const previousVisual = AvatarVisualLevels(
        muscleDefinition: 4,
        postureLightness: 4,
        coatLuster: 4,
        mentalVitality: 4,
        zenAura: 4,
      );
      final state = _compute(
        inputs: missingAvatarInputs(),
        previousStage: previousStage,
        previousVisual: previousVisual,
        evidenceRemoved: true,
      );
      expect(state.stage.confirmed, isNull);
      expect(state.stage.lastEvalLocalDate, isNull);
      expect(state.stage.lastChangeLocalDate, isNull);
      expect(state.visualLevels.isEmpty, isTrue);
      expect(state.muscleGroupCoverage, isEmpty);
    });

    test(
      'deleted evidence with enough remaining evidence applies stage rules',
      () {
        final previousStage = AvatarStageState(
          confirmed: 3,
          lastEvalLocalDate: LocalDate(2026, 12, 29),
          lastChangeLocalDate: LocalDate(2026, 12, 20),
        );
        final state = _compute(
          previousStage: previousStage,
          evidenceRemoved: true,
        );
        // Stability is still 75.0; the confirmed stage may promote one step.
        expect(state.stage.confirmed, 4);
        expect(state.stage.lastChangeLocalDate, testAvatarDate);
      },
    );
  });

  group('D-06 stage bands, hysteresis, and cadence', () {
    final today = LocalDate(2026, 12, 30);
    final yesterday = LocalDate(2026, 12, 29);

    AvatarStageState stateAt(int stage, {LocalDate? lastEval}) {
      return AvatarStageState(
        confirmed: stage,
        lastEvalLocalDate: lastEval ?? yesterday,
        lastChangeLocalDate: LocalDate(2026, 12, 1),
      );
    }

    test('initial band table uses 20/40/60/80 without hysteresis', () {
      expect(AvatarStageRules.initialStageFor(0), 1);
      expect(AvatarStageRules.initialStageFor(19.9), 1);
      expect(AvatarStageRules.initialStageFor(20.0), 2);
      expect(AvatarStageRules.initialStageFor(39.9), 2);
      expect(AvatarStageRules.initialStageFor(40.0), 3);
      expect(AvatarStageRules.initialStageFor(59.9), 3);
      expect(AvatarStageRules.initialStageFor(60.0), 4);
      expect(AvatarStageRules.initialStageFor(79.9), 4);
      expect(AvatarStageRules.initialStageFor(80.0), 5);
      expect(AvatarStageRules.initialStageFor(100), 5);

      final initial = AvatarStageRules.resolve(
        previous: const AvatarStageState(),
        stability: 59.9,
        today: today,
      );
      expect(initial.confirmed, 3);
      expect(initial.lastEvalLocalDate, today);
      expect(initial.lastChangeLocalDate, today);
    });

    test('entry thresholds 22/42/62/82 promote at most one stage', () {
      expect(AvatarStageRules.entryThresholdFor(2), 22.0);
      expect(AvatarStageRules.entryThresholdFor(3), 42.0);
      expect(AvatarStageRules.entryThresholdFor(4), 62.0);
      expect(AvatarStageRules.entryThresholdFor(5), 82.0);
      expect(AvatarStageRules.entryThresholdFor(1), isNull);

      expect(
        AvatarStageRules.resolve(
          previous: stateAt(1),
          stability: 21.9,
          today: today,
        ).confirmed,
        1,
      );
      expect(
        AvatarStageRules.resolve(
          previous: stateAt(1),
          stability: 22.0,
          today: today,
        ).confirmed,
        2,
      );
      final promoted = AvatarStageRules.resolve(
        previous: stateAt(3),
        stability: 62.0,
        today: today,
      );
      expect(promoted.confirmed, 4);
      expect(promoted.lastChangeLocalDate, today);
    });

    test(
      'exit thresholds 18/38/58/78 hold at exact value and demote below',
      () {
        expect(AvatarStageRules.exitThresholdFor(2), 18.0);
        expect(AvatarStageRules.exitThresholdFor(3), 38.0);
        expect(AvatarStageRules.exitThresholdFor(4), 58.0);
        expect(AvatarStageRules.exitThresholdFor(5), 78.0);
        expect(AvatarStageRules.exitThresholdFor(1), isNull);

        expect(
          AvatarStageRules.resolve(
            previous: stateAt(3),
            stability: 59.9,
            today: today,
          ).confirmed,
          3,
        );
        expect(
          AvatarStageRules.resolve(
            previous: stateAt(4),
            stability: 61.0,
            today: today,
          ).confirmed,
          4,
        );
        expect(
          AvatarStageRules.resolve(
            previous: stateAt(4),
            stability: 58.0,
            today: today,
          ).confirmed,
          4,
        );
        expect(
          AvatarStageRules.resolve(
            previous: stateAt(4),
            stability: 57.9,
            today: today,
          ).confirmed,
          3,
        );
        expect(
          AvatarStageRules.resolve(
            previous: stateAt(3),
            stability: 38.0,
            today: today,
          ).confirmed,
          3,
        );
        expect(
          AvatarStageRules.resolve(
            previous: stateAt(3),
            stability: 37.9,
            today: today,
          ).confirmed,
          2,
        );
        expect(
          AvatarStageRules.resolve(
            previous: stateAt(5),
            stability: 78.0,
            today: today,
          ).confirmed,
          5,
        );
        expect(
          AvatarStageRules.resolve(
            previous: stateAt(5),
            stability: 77.9,
            today: today,
          ).confirmed,
          4,
        );
      },
    );

    test('stage moves at most one step per local day', () {
      var state = stateAt(1);
      final dayOne = AvatarStageRules.resolve(
        previous: state,
        stability: 95.0,
        today: today,
      );
      expect(dayOne.confirmed, 2);
      expect(dayOne.lastEvalLocalDate, today);

      final sameDay = AvatarStageRules.resolve(
        previous: dayOne,
        stability: 95.0,
        today: today,
      );
      expect(sameDay.confirmed, 2);
      expect(sameDay.lastEvalLocalDate, today);

      final dayTwo = AvatarStageRules.resolve(
        previous: sameDay,
        stability: 95.0,
        today: LocalDate(2026, 12, 31),
      );
      expect(dayTwo.confirmed, 3);
      expect(dayTwo.lastChangeLocalDate, LocalDate(2026, 12, 31));
    });

    test('same-day evaluation holds the already-confirmed stage', () {
      final alreadyEvaluated = stateAt(3, lastEval: today);
      final held = AvatarStageRules.resolve(
        previous: alreadyEvaluated,
        stability: 95.0,
        today: today,
      );
      expect(held, alreadyEvaluated);
    });
  });

  test('dimension state JSON round-trips through the repository DTO', () {
    final state = completeAvatarState();
    final repositoryState = state.toRepositoryState(testAvatarNowUtc);
    expect(repositoryState.stage, 4);
    expect(repositoryState.muscleProfile.length, 24);
    expect(repositoryState.coatQuality, 75.0);
    expect(repositoryState.postureScore, 75.0);
    expect(repositoryState.auraLevel, 75.0);
    expect(repositoryState.zenStability, 75.0);

    final json = repositoryState.dimensionState;
    expect(json['schema_version'], 1);
    expect(json['as_of_local_date'], '2026-12-30');
    expect(json['window'], {
      'grain': 'rolling-7',
      'start': '2026-12-24',
      'end': '2026-12-30',
    });
    final dimensions = json['dimensions'] as Map<String, Object?>;
    expect(dimensions['muscle_definition'], {
      'status': 'known',
      'score': 75.0,
      'reason': null,
    });
    expect(json['stage'], {
      'confirmed': 4,
      'last_eval_local_date': '2026-12-30',
      'last_change_local_date': '2026-12-30',
    });

    final restored = AvatarDerivedState.fromRepositoryState(repositoryState);
    expect(restored, isNotNull);
    expect(restored!.muscleDefinition, state.muscleDefinition);
    expect(restored.postureLightness, state.postureLightness);
    expect(restored.coatLuster, state.coatLuster);
    expect(restored.mentalVitality, state.mentalVitality);
    expect(restored.hydration, state.hydration);
    expect(restored.exercise, state.exercise);
    expect(restored.zenAura, state.zenAura);
    expect(restored.zenStability, state.zenStability);
    expect(restored.stage, state.stage);
    expect(restored.visualLevels, state.visualLevels);
    expect(restored.targets.strengthSessionsTarget, 3);
    expect(restored.targets.sleepTargetMin, 420);
    expect(restored.targets.sleepTargetMax, 540);
    expect(restored.targets.waterTargetCups, 8);
    expect(restored.muscleGroupCoverage['chest'], 1.0);
  });

  test('unknown state also round-trips without inventing scores', () {
    final state = avatarStateFromInputs(inputs: missingAvatarInputs());
    final restored = AvatarDerivedState.fromRepositoryState(
      state.toRepositoryState(testAvatarNowUtc),
    );
    expect(restored, isNotNull);
    expect(restored!.muscleDefinition.isKnown, isFalse);
    expect(
      restored.muscleDefinition.reason,
      AvatarUnknownReason.insufficientCoverage,
    );
    expect(restored.stage.confirmed, isNull);
    expect(restored.visualLevels.isEmpty, isTrue);
    expect(restored.muscleGroupCoverage, isEmpty);
  });
}
