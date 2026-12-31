import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/domain/avatar/avatar.dart';

import 'avatar_test_support.dart';
import 'support/test_database.dart';

AvatarMetricInputs _highInputs(LocalDate asOf) {
  return avatarInputs(
    asOf: asOf,
    strengthSessions: 3,
    muscleGroups: 24,
    groupIds: AvatarMuscleGroups.canonicalIds,
    cardioMinutes: 90,
    colorMean: 3.0,
    colorTaggedMeals: 3,
    mealsThreePlus: 3,
    recoveryMean: 100,
    nightsInside: 4,
    nightsLogged: 4,
    nightsWithScore: 4,
    hydrationHits: 4,
    hydrationObserved: 4,
  );
}

void main() {
  late FixedLocalDayService localDay;
  late FakeAvatarMetricReader reader;
  late FakeAvatarProfileRepository profileRepository;
  late FakeWorkoutPlanRepository planRepository;
  late FakeAvatarStateRepository stateRepository;
  late AvatarDomainService service;

  setUp(() {
    localDay = FixedLocalDayService(
      instantUtc: testAvatarNowUtc,
      localDate: testAvatarDate,
    );
    reader = FakeAvatarMetricReader(avatarInputs());
    profileRepository = FakeAvatarProfileRepository(testAvatarProfile());
    planRepository = FakeWorkoutPlanRepository();
    stateRepository = FakeAvatarStateRepository();
    service = AvatarDomainService(
      metricReader: reader,
      profileRepository: profileRepository,
      workoutPlanRepository: planRepository,
      avatarStateRepository: stateRepository,
      localDayService: localDay,
    );
  });

  tearDown(() async {
    await stateRepository.dispose();
  });

  test(
    'recompute uses the shared local day, persists, and reads/watches',
    () async {
      final state = await service.recompute();
      expect(reader.calls, [testAvatarDate]);
      expect(state.asOfLocalDate, testAvatarDate);
      expect(state.zenStability.score, 75.0);
      expect(state.stage.confirmed, 4);
      expect(stateRepository.saveCount, 1);
      expect(stateRepository.state, isNotNull);
      expect(stateRepository.state!.stage, 4);
      expect(stateRepository.state!.postureScore, 75.0);
      expect(stateRepository.state!.lastComputedAtUtc, testAvatarNowUtc);

      final read = await service.readState();
      expect(read, isNotNull);
      expect(read!.stage.confirmed, 4);
      expect(read.zenAura.score, 75.0);

      final watched = await service.watchState().first;
      expect(watched!.stage.confirmed, 4);
      expect(watched.muscleGroupCoverage['chest'], 1.0);
    },
  );

  test(
    'resolves active plan target deterministically and falls back to 3',
    () async {
      final sameTime = DateTime.utc(2026, 12, 30, 12);
      planRepository.plans = [
        testWorkoutPlan(
          id: 2,
          targetFrequencyPerWeek: 7,
          updatedAtUtc: sameTime,
        ),
        testWorkoutPlan(
          id: 1,
          targetFrequencyPerWeek: 5,
          updatedAtUtc: sameTime,
        ),
        testWorkoutPlan(
          id: 3,
          targetFrequencyPerWeek: 9,
          active: false,
          updatedAtUtc: DateTime.utc(2026, 12, 31, 12),
        ),
      ];
      var state = await service.recompute();
      expect(state.targets.strengthSessionsTarget, 5);
      expect(state.targets.strengthSessionsSource, 'plan:1');
      expect(state.muscleDefinition.score, 55.0);

      planRepository.plans = [
        testWorkoutPlan(
          id: 1,
          targetFrequencyPerWeek: 5,
          updatedAtUtc: sameTime,
        ),
        testWorkoutPlan(
          id: 4,
          targetFrequencyPerWeek: 7,
          updatedAtUtc: DateTime.utc(2026, 12, 30, 13),
        ),
        testWorkoutPlan(
          id: 2,
          targetFrequencyPerWeek: 9,
          updatedAtUtc: sameTime,
        ),
      ];
      state = await service.recompute();
      expect(state.targets.strengthSessionsTarget, 7);
      expect(state.targets.strengthSessionsSource, 'plan:4');

      planRepository.plans = [
        testWorkoutPlan(
          id: 8,
          targetFrequencyPerWeek: null,
          updatedAtUtc: DateTime.utc(2026, 12, 30, 14),
        ),
      ];
      state = await service.recompute();
      expect(state.targets.strengthSessionsTarget, 3);
      expect(state.targets.strengthSessionsSource, 'default');
    },
  );

  test(
    'stage cadence holds same-day changes, then moves one step per day',
    () async {
      var state = await service.recompute();
      expect(state.zenStability.score, 75.0);
      expect(state.stage.confirmed, 4);

      // Same local day: dimensions may recompute, stage must hold.
      reader.inputs = _highInputs(testAvatarDate);
      state = await service.recompute();
      expect(state.zenStability.score, 100.0);
      expect(state.zenAura.score, 100.0);
      expect(state.stage.confirmed, 4);
      expect(state.stage.lastEvalLocalDate, testAvatarDate);

      // Next local day: one step up from Stage 4 to Stage 5.
      final nextDay = LocalDate(2026, 12, 31);
      localDay.localDate = nextDay;
      localDay.instantUtc = DateTime.utc(2026, 12, 31, 12);
      reader.inputs = _highInputs(nextDay);
      state = await service.recompute();
      expect(state.stage.confirmed, 5);
      expect(state.stage.lastEvalLocalDate, nextDay);
      expect(state.stage.lastChangeLocalDate, nextDay);

      // Another day at the same stability cannot move past Stage 5.
      final dayThree = LocalDate(2027, 1, 1);
      localDay.localDate = dayThree;
      reader.inputs = _highInputs(dayThree);
      state = await service.recompute();
      expect(state.stage.confirmed, 5);
      expect(state.stage.lastEvalLocalDate, dayThree);
      expect(state.stage.lastChangeLocalDate, nextDay);
    },
  );

  test(
    'ordinary gap retains stage/visual; explicit deletion clears them',
    () async {
      var state = await service.recompute();
      expect(state.stage.confirmed, 4);
      final initialVisual = state.visualLevels;

      final nextDay = LocalDate(2026, 12, 31);
      localDay.localDate = nextDay;
      localDay.instantUtc = DateTime.utc(2026, 12, 31, 12);
      reader.inputs = missingAvatarInputs(asOf: nextDay);
      state = await service.recompute();
      expect(state.zenStability.isKnown, isFalse);
      expect(state.stage.confirmed, 4);
      expect(state.stage.lastEvalLocalDate, testAvatarDate);
      expect(state.visualLevels, initialVisual);

      state = await service.recomputeAfterEvidenceRemoval(asOf: nextDay);
      expect(state.stage.confirmed, isNull);
      expect(state.visualLevels.isEmpty, isTrue);
      expect(stateRepository.state!.stage, isNull);
    },
  );

  test(
    'target removal makes the dimension unknown but keeps stage/visual',
    () async {
      var state = await service.recompute();
      final initialVisual = state.visualLevels;

      final nextDay = LocalDate(2026, 12, 31);
      localDay.localDate = nextDay;
      localDay.instantUtc = DateTime.utc(2026, 12, 31, 12);
      profileRepository.profile = testAvatarProfile(waterTargetCups: null);
      reader.inputs = avatarInputs(asOf: nextDay);
      state = await service.recompute();
      expect(state.hydration.isKnown, isFalse);
      expect(state.hydration.reason, AvatarUnknownReason.noTarget);
      expect(state.zenAura.score, 75.0);
      expect(state.zenStability.isKnown, isFalse);
      expect(state.stage.confirmed, 4);
      expect(state.stage.lastEvalLocalDate, testAvatarDate);
      expect(state.visualLevels, initialVisual);

      // Evidence deletion with Stability still unknown clears the retained stage.
      state = await service.recompute(asOf: nextDay, evidenceRemoved: true);
      expect(state.stage.confirmed, isNull);
      expect(state.visualLevels.isEmpty, isTrue);
    },
  );
}
