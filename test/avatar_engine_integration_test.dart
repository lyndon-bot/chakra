import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/analytics/analytics.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/avatar/avatar.dart';

import 'analytics_test_support.dart';
import 'avatar_test_support.dart';

final LocalDate _d27 = LocalDate(2026, 12, 27);
final LocalDate _d28 = LocalDate(2026, 12, 28);
final LocalDate _d29 = LocalDate(2026, 12, 29);
final LocalDate _d30 = LocalDate(2026, 12, 30);

/// Synthetic complete manual history producing measurable D-06 inputs.
void _seedHistory(
  FakeAnalyticsSource source, {
  RecordOrigin origin = RecordOrigin.manual,
}) {
  final dates = [_d27, _d28, _d29, _d30];
  source.profile = profileSnapshot(
    sleepTargetMin: 420,
    sleepTargetMax: 540,
    waterTargetCups: 2,
  );
  source.workoutSessions = [
    workoutSession(id: 1, localDate: _d28, origin: origin),
    workoutSession(id: 2, localDate: _d29, origin: origin),
    workoutSession(id: 3, localDate: _d30, origin: origin),
    workoutSession(
      id: 4,
      localDate: _d28,
      kind: WorkoutKind.cardio,
      durationMin: 45,
      origin: origin,
    ),
    workoutSession(
      id: 5,
      localDate: _d29,
      kind: WorkoutKind.cardio,
      durationMin: 45,
      origin: origin,
    ),
  ];
  source.workoutSets = [
    workoutSet(
      id: 1,
      workoutLogId: 1,
      exerciseId: 'exercise-1',
      localDate: _d28,
      origin: origin,
    ),
    workoutSet(
      id: 2,
      workoutLogId: 2,
      exerciseId: 'exercise-1',
      localDate: _d29,
      origin: origin,
    ),
    workoutSet(
      id: 3,
      workoutLogId: 3,
      exerciseId: 'exercise-1',
      localDate: _d30,
      origin: origin,
    ),
  ];
  source.meals = [
    for (var i = 0; i < dates.length; i++)
      meal(
        id: i + 1,
        localDate: dates[i],
        colors: const {MealColor.red, MealColor.green, MealColor.bluePurple},
        origin: origin,
      ),
  ];
  source.sleepNights = [
    for (var i = 0; i < dates.length; i++)
      sleepNight(
        id: i + 1,
        localNightDate: dates[i],
        durationMin: 480,
        qualityScore: 4,
        recoveryFeeling: 3,
        recoveryScore: 75.0,
        origin: origin,
      ),
  ];
  source.waterLogs = [
    for (var i = 0; i < dates.length; i++)
      waterLog(id: i + 1, cups: 2, localDate: dates[i], origin: origin),
  ];
}

FakeDomainOutputs _mappingOutputs() {
  return FakeDomainOutputs()
    ..exerciseMappings['exercise-1'] = const AnalyticsExerciseMapping(
      exerciseId: 'exercise-1',
      targetGroupIds: {'chest', 'triceps'},
      supportingGroupIds: {'deltoids', 'abs'},
    );
}

void main() {
  test(
    'AnalyticsEngineAvatarMetricReader drives D-06 state from P2.10 metrics',
    () async {
      final source = FakeAnalyticsSource();
      _seedHistory(source);
      final engine = buildAnalyticsEngine(
        source,
        domain: _mappingOutputs(),
        today: analyticsAnchor,
        nowUtc: analyticsNowUtc,
      );
      final reader = AnalyticsEngineAvatarMetricReader(engine: engine);
      final stateRepository = FakeAvatarStateRepository();
      final service = AvatarDomainService(
        metricReader: reader,
        profileRepository: FakeAvatarProfileRepository(
          testAvatarProfile(
            sleepTargetMin: 420,
            sleepTargetMax: 540,
            waterTargetCups: 2,
          ),
        ),
        workoutPlanRepository: FakeWorkoutPlanRepository(),
        avatarStateRepository: stateRepository,
        localDayService: FixedLocalDayService(
          instantUtc: analyticsNowUtc,
          localDate: analyticsAnchor,
        ),
      );
      addTearDown(stateRepository.dispose);

      final state = await service.recompute();

      expect(state.muscleDefinition.score, 58.3);
      expect(state.postureLightness.score, 100.0);
      expect(state.coatLuster.score, 100.0);
      expect(state.mentalVitality.score, 85.0);
      expect(state.hydration.score, 100.0);
      expect(state.exercise.score, 76.4);
      expect(state.zenAura.score, 83.9);
      expect(state.zenStability.score, 89.8);
      expect(state.stage.confirmed, 5);
      expect(state.targets.strengthSessionsTarget, 3);
      expect(state.targets.strengthSessionsSource, 'default');
      expect(state.targets.sleepTargetMin, 420);
      expect(state.targets.sleepTargetMax, 540);
      expect(state.targets.waterTargetCups, 2);
      expect(state.windowStart, LocalDate(2026, 12, 24));
      expect(state.windowEnd, analyticsAnchor);

      expect(state.muscleGroupCoverage.length, 24);
      expect(state.muscleGroupCoverage['chest'], 1.0);
      expect(state.muscleGroupCoverage['triceps'], 1.0);
      expect(state.muscleGroupCoverage['deltoids'], 1.0);
      expect(state.muscleGroupCoverage['abs'], 1.0);
      expect(state.muscleGroupCoverage['upper-back'], 0.0);

      expect(stateRepository.saveCount, 1);
      expect(stateRepository.state!.stage, 5);
      expect(stateRepository.state!.zenStability, 89.8);
      expect(stateRepository.state!.coatQuality, 100.0);
      expect(stateRepository.state!.postureScore, 100.0);
      expect(stateRepository.state!.auraLevel, 83.9);
      expect(stateRepository.state!.dimensionState['schema_version'], 1);

      // M-AV-01 consumes the domain output through the analytics bridge.
      final bridge = AvatarAnalyticsDomainOutputs(
        avatarStateRepository: stateRepository,
      );
      final bridgeEngine = AnalyticsEngine(
        source: source,
        localDayService: FixedLocalDayService(
          instantUtc: analyticsNowUtc,
          localDate: analyticsAnchor,
        ),
        domainOutputs: bridge,
      );
      final avatarInsight = await bridgeEngine.queryMetric(
        metricId: 'M-AV-01',
        today: analyticsAnchor,
      );
      expect(avatarInsight.displayState, AnalyticsDisplayState.ready);
      expect(avatarInsight.value, 89.8);
      expect(avatarInsight.valueComponents?['stage'], 5);
      final muscleComponent =
          avatarInsight.valueComponents?['muscle_definition'] as Map;
      expect(muscleComponent['status'], 'known');
      expect(muscleComponent['score'], 58.3);
    },
  );

  test(
    'taxonomy bridge supplies canonical exercise mappings to M-WRK-03',
    () async {
      final source = FakeAnalyticsSource();
      _seedHistory(source);
      final stateRepository = FakeAvatarStateRepository();
      addTearDown(stateRepository.dispose);
      final taxonomy = FakeAvatarTaxonomyRepository({
        'exercise-1': const ExerciseTaxonomyMapping(
          exerciseId: 'exercise-1',
          regionContributions: [
            ExerciseMuscleContribution(
              regionId: 'mid-chest',
              contribution: 1.0,
            ),
            ExerciseMuscleContribution(regionId: 'triceps', contribution: 1.0),
          ],
          targetGroupIds: {'chest', 'triceps'},
          supportingGroupIds: {'deltoids', 'abs'},
          bodyAreaIds: {'upper_body'},
        ),
      });
      final bridge = AvatarAnalyticsDomainOutputs(
        avatarStateRepository: stateRepository,
        exerciseTaxonomy: taxonomy,
      );
      final engine = AnalyticsEngine(
        source: source,
        localDayService: FixedLocalDayService(
          instantUtc: analyticsNowUtc,
          localDate: analyticsAnchor,
        ),
        domainOutputs: bridge,
      );

      final insight = await engine.queryMetric(
        metricId: 'M-WRK-03',
        grain: AnalyticsGrain.rolling7,
        today: analyticsAnchor,
      );
      expect(
        insight.displayState,
        isIn([AnalyticsDisplayState.ready, AnalyticsDisplayState.noBaseline]),
      );
      expect(insight.value, 4);
      expect(insight.valueComponents?['group_ids'], [
        'abs',
        'chest',
        'deltoids',
        'triceps',
      ]);

      final mapping = await bridge.readExerciseMapping('exercise-1');
      expect(mapping!.targetGroupIds, {'chest', 'triceps'});
      expect(mapping.supportingGroupIds, {'deltoids', 'abs'});
      expect(await bridge.readExerciseMapping('unknown'), isNull);
      expect(
        await AvatarAnalyticsDomainOutputs(
          avatarStateRepository: stateRepository,
        ).readExerciseMapping('exercise-1'),
        isNull,
      );
    },
  );

  test(
    'imported-only workout history contributes but cannot seed a stage',
    () async {
      final source = FakeAnalyticsSource();
      _seedHistory(source, origin: RecordOrigin.imported);
      final engine = buildAnalyticsEngine(
        source,
        domain: _mappingOutputs(),
        today: analyticsAnchor,
        nowUtc: analyticsNowUtc,
      );
      final wrk01 = await engine.queryMetric(
        metricId: 'M-WRK-01',
        grain: AnalyticsGrain.rolling7,
        today: analyticsAnchor,
      );
      expect(wrk01.value, 3);
      expect(wrk01.importedSourceRowCount, 0);

      final stateRepository = FakeAvatarStateRepository();
      final service = AvatarDomainService(
        metricReader: AnalyticsEngineAvatarMetricReader(engine: engine),
        profileRepository: FakeAvatarProfileRepository(
          testAvatarProfile(
            sleepTargetMin: 420,
            sleepTargetMax: 540,
            waterTargetCups: 2,
          ),
        ),
        workoutPlanRepository: FakeWorkoutPlanRepository(),
        avatarStateRepository: stateRepository,
        localDayService: FixedLocalDayService(
          instantUtc: analyticsNowUtc,
          localDate: analyticsAnchor,
        ),
      );
      addTearDown(stateRepository.dispose);

      final state = await service.recompute();
      expect(state.muscleDefinition.isKnown, isTrue);
      expect(state.postureLightness.isKnown, isTrue);
      expect(state.exercise.isKnown, isTrue);
      for (final score in [
        state.coatLuster,
        state.mentalVitality,
        state.hydration,
        state.zenAura,
        state.zenStability,
      ]) {
        expect(score.isKnown, isFalse);
        expect(score.score, isNull);
      }
      expect(state.stage.confirmed, isNull);
      expect(state.visualLevels.isEmpty, isFalse);
      expect(state.muscleGroupCoverage, isNotEmpty);
      expect(stateRepository.state!.stage, isNull);
      expect(stateRepository.state!.zenStability, isNull);
      expect(stateRepository.state!.dimensionState['schema_version'], 1);
    },
  );

  test(
    'target removal through engine keeps last stage then clears on deletion',
    () async {
      final source = FakeAnalyticsSource();
      _seedHistory(source);
      final engine = buildAnalyticsEngine(
        source,
        domain: _mappingOutputs(),
        today: analyticsAnchor,
        nowUtc: analyticsNowUtc,
      );
      final profileRepository = FakeAvatarProfileRepository(
        testAvatarProfile(
          sleepTargetMin: 420,
          sleepTargetMax: 540,
          waterTargetCups: 2,
        ),
      );
      final stateRepository = FakeAvatarStateRepository();
      final service = AvatarDomainService(
        metricReader: AnalyticsEngineAvatarMetricReader(engine: engine),
        profileRepository: profileRepository,
        workoutPlanRepository: FakeWorkoutPlanRepository(),
        avatarStateRepository: stateRepository,
        localDayService: FixedLocalDayService(
          instantUtc: analyticsNowUtc,
          localDate: analyticsAnchor,
        ),
      );
      addTearDown(stateRepository.dispose);

      final initial = await service.recompute();
      expect(initial.stage.confirmed, 5);
      final initialVisual = initial.visualLevels;

      source.profile = profileSnapshot(
        sleepTargetMin: null,
        sleepTargetMax: null,
        waterTargetCups: 2,
      );
      profileRepository.profile = testAvatarProfile(
        sleepTargetMin: null,
        sleepTargetMax: null,
        waterTargetCups: 2,
      );
      final gap = await service.recompute();
      expect(gap.mentalVitality.isKnown, isFalse);
      expect(gap.mentalVitality.reason, AvatarUnknownReason.noTarget);
      expect(gap.zenStability.isKnown, isFalse);
      expect(gap.stage.confirmed, 5);
      expect(gap.stage.lastEvalLocalDate, analyticsAnchor);
      expect(gap.visualLevels, initialVisual);

      final cleared = await service.recompute(evidenceRemoved: true);
      expect(cleared.stage.confirmed, isNull);
      expect(cleared.visualLevels.isEmpty, isTrue);
    },
  );
}
