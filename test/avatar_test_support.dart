import 'dart:async';

import 'package:zen_monkey/data/repositories/avatar_state_repository.dart';
import 'package:zen_monkey/data/repositories/exercise_taxonomy_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/workout_plan_repository.dart';
import 'package:zen_monkey/domain/avatar/avatar.dart';

/// Synthetic D-06 anchor date; never personal data.
final LocalDate testAvatarDate = LocalDate(2026, 12, 30);

/// Synthetic UTC clock instant for avatar tests.
final DateTime testAvatarNowUtc = DateTime.utc(2026, 12, 30, 12);

/// Civil date arithmetic used only by synthetic fixtures.
LocalDate testAvatarDateAddDays(LocalDate date, int days) {
  final utc = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(Duration(days: days));
  return LocalDate(utc.year, utc.month, utc.day);
}

/// Creates one metric reading for fixtures.
AvatarMetricReading avatarReading({
  required String metricId,
  required num? value,
  required bool reportable,
  Map<String, Object?> components = const {},
  int? observed,
  int? expected,
  double? ratio,
  String? coverageStatus,
  bool minimumMet = false,
  String? reasonCode,
  String? displayState,
  LocalDate? windowStart,
  LocalDate? windowEnd,
  LocalDate? asOf,
}) {
  final anchor = asOf ?? testAvatarDate;
  final start = windowStart ?? testAvatarDateAddDays(anchor, -6);
  final end = windowEnd ?? anchor;
  return AvatarMetricReading(
    metricId: metricId,
    value: value,
    reportable: reportable,
    coverageObserved: observed,
    coverageExpected: expected,
    coverageRatio: ratio,
    coverageStatus: coverageStatus,
    coverageMinimumMet: minimumMet,
    reasonCode: reasonCode,
    displayState: displayState,
    components: components,
    windowStart: start,
    windowEnd: end,
  );
}

/// Builds a complete seven-reading rolling-7 fixture.
///
/// Defaults produce four known base dimensions of 75.0 each, hydration 75.0,
/// Aura/Stability 75.0, and derive an initial Stage 4 (Clear Radiance).
AvatarMetricInputs avatarInputs({
  LocalDate? asOf,
  bool strengthReportable = true,
  num? strengthSessions = 3,
  bool groupsReportable = true,
  num? muscleGroups,
  List<String>? groupIds,
  bool cardioReportable = true,
  num? cardioMinutes = 67.5,
  bool diversityReportable = true,
  num? colorMean = 3.0,
  bool threePlusReportable = true,
  num? mealsThreePlus = 2,
  int? colorTaggedMeals = 4,
  bool sleepNightsReportable = true,
  num? nightsInside = 3,
  int? nightsLogged = 4,
  bool recoveryReportable = true,
  num? recoveryMean = 75.0,
  int? nightsWithScore = 4,
  bool hydrationReportable = true,
  num? hydrationHits = 3,
  int? hydrationObserved = 4,
}) {
  final anchor = asOf ?? testAvatarDate;
  final covered = groupIds ?? AvatarMuscleGroups.canonicalIds.take(12).toList();
  final groups = muscleGroups ?? covered.length;
  final start = testAvatarDateAddDays(anchor, -6);
  return AvatarMetricInputs(
    windowStart: start,
    windowEnd: anchor,
    metrics: {
      AvatarMetricIds.strengthSessions: avatarReading(
        metricId: AvatarMetricIds.strengthSessions,
        value: strengthReportable ? strengthSessions : null,
        reportable: strengthReportable,
        observed: strengthReportable ? 3 : 0,
        expected: 3,
        ratio: strengthReportable ? 1 : 0,
        coverageStatus: strengthReportable ? 'complete' : 'empty',
        minimumMet: strengthReportable,
        displayState: strengthReportable ? 'ready' : 'empty',
        asOf: anchor,
      ),
      AvatarMetricIds.muscleGroups: avatarReading(
        metricId: AvatarMetricIds.muscleGroups,
        value: groupsReportable ? groups : null,
        reportable: groupsReportable,
        components: groupsReportable ? {'group_ids': covered} : const {},
        observed: groupsReportable ? 6 : 0,
        expected: 6,
        ratio: groupsReportable ? 1 : 0,
        coverageStatus: groupsReportable ? 'complete' : 'empty',
        minimumMet: groupsReportable,
        displayState: groupsReportable ? 'ready' : 'empty',
        asOf: anchor,
      ),
      AvatarMetricIds.cardioMinutes: avatarReading(
        metricId: AvatarMetricIds.cardioMinutes,
        value: cardioReportable ? cardioMinutes : null,
        reportable: cardioReportable,
        components: cardioReportable ? {'session_count': 2} : const {},
        observed: cardioReportable ? 2 : 0,
        expected: 2,
        ratio: cardioReportable ? 1 : 0,
        coverageStatus: cardioReportable ? 'complete' : 'empty',
        minimumMet: cardioReportable,
        displayState: cardioReportable ? 'ready' : 'empty',
        asOf: anchor,
      ),
      AvatarMetricIds.mealColorDiversity: avatarReading(
        metricId: AvatarMetricIds.mealColorDiversity,
        value: diversityReportable ? colorMean : null,
        reportable: diversityReportable,
        components: diversityReportable
            ? {
                'meals_logged': colorTaggedMeals,
                'color_tagged_meals': colorTaggedMeals,
              }
            : const {},
        observed: 4,
        expected: 7,
        ratio: 4 / 7,
        coverageStatus: 'partial',
        minimumMet: diversityReportable,
        displayState: diversityReportable ? 'ready' : 'empty',
        asOf: anchor,
      ),
      AvatarMetricIds.mealsWithThreeColors: avatarReading(
        metricId: AvatarMetricIds.mealsWithThreeColors,
        value: threePlusReportable ? mealsThreePlus : null,
        reportable: threePlusReportable,
        components: threePlusReportable
            ? {
                'color_tagged_meals': colorTaggedMeals,
                'meals_with_three_plus_colors': mealsThreePlus,
              }
            : const {},
        observed: 4,
        expected: 7,
        ratio: 4 / 7,
        coverageStatus: 'partial',
        minimumMet: threePlusReportable,
        displayState: threePlusReportable ? 'ready' : 'empty',
        asOf: anchor,
      ),
      AvatarMetricIds.sleepTargetNights: avatarReading(
        metricId: AvatarMetricIds.sleepTargetNights,
        value: sleepNightsReportable ? nightsInside : null,
        reportable: sleepNightsReportable,
        components: sleepNightsReportable
            ? {
                'nights_logged': nightsLogged,
                'nights_inside_range': nightsInside,
              }
            : const {},
        observed: nightsLogged ?? 0,
        expected: 7,
        ratio: (nightsLogged ?? 0) / 7,
        coverageStatus: 'partial',
        minimumMet: sleepNightsReportable,
        displayState: sleepNightsReportable ? 'ready' : 'empty',
        asOf: anchor,
      ),
      AvatarMetricIds.recoveryMean: avatarReading(
        metricId: AvatarMetricIds.recoveryMean,
        value: recoveryReportable ? recoveryMean : null,
        reportable: recoveryReportable,
        components: recoveryReportable
            ? {
                'nights_with_score': nightsWithScore,
                'nights_logged': nightsLogged,
              }
            : const {},
        observed: nightsWithScore ?? 0,
        expected: 7,
        ratio: (nightsWithScore ?? 0) / 7,
        coverageStatus: 'partial',
        minimumMet: recoveryReportable,
        displayState: recoveryReportable ? 'ready' : 'empty',
        asOf: anchor,
      ),
      AvatarMetricIds.hydrationTargetDays: avatarReading(
        metricId: AvatarMetricIds.hydrationTargetDays,
        value: hydrationReportable ? hydrationHits : null,
        reportable: hydrationReportable,
        components: hydrationReportable
            ? {
                'days_logged': hydrationObserved,
                'days_target_hit': hydrationHits,
                'cups_total': (hydrationObserved ?? 0) * 2,
                'target_cups': 2,
              }
            : const {},
        observed: hydrationObserved,
        expected: 7,
        ratio: (hydrationObserved ?? 0) / 7,
        coverageStatus: 'partial',
        minimumMet: hydrationReportable,
        displayState: hydrationReportable ? 'ready' : 'empty',
        asOf: anchor,
      ),
    },
  );
}

/// Empty rolling-7 inputs (no metric is reportable/known).
AvatarMetricInputs missingAvatarInputs({LocalDate? asOf}) {
  final anchor = asOf ?? testAvatarDate;
  return AvatarMetricInputs(
    windowStart: testAvatarDateAddDays(anchor, -6),
    windowEnd: anchor,
    metrics: const {},
  );
}

/// Current target snapshot fixture.
AvatarTargets avatarTargets({
  int strengthSessionsTarget = 3,
  String strengthSessionsSource = 'default',
  int? sleepTargetMin = 420,
  int? sleepTargetMax = 540,
  int? waterTargetCups = 8,
}) {
  return AvatarTargets(
    strengthSessionsTarget: strengthSessionsTarget,
    strengthSessionsSource: strengthSessionsSource,
    sleepTargetMin: sleepTargetMin,
    sleepTargetMax: sleepTargetMax,
    waterTargetCups: waterTargetCups,
  );
}

/// Computes a derived read model from fixture inputs with the pure calculator.
AvatarDerivedState avatarStateFromInputs({
  required AvatarMetricInputs inputs,
  AvatarTargets? targets,
  LocalDate? asOf,
  AvatarStageState previousStage = const AvatarStageState(),
  AvatarVisualLevels previousVisual = const AvatarVisualLevels(),
  bool evidenceRemoved = false,
}) {
  return const AvatarScoreCalculator().compute(
    asOfLocalDate: asOf ?? testAvatarDate,
    inputs: inputs,
    targets: targets ?? avatarTargets(),
    previousStage: previousStage,
    previousVisualLevels: previousVisual,
    evidenceRemoved: evidenceRemoved,
  );
}

/// Complete known-state fixture; defaults to Stage 4 / dimensions 75.0.
AvatarDerivedState completeAvatarState({
  LocalDate? asOf,
  AvatarTargets? targets,
  AvatarStageState previousStage = const AvatarStageState(),
}) {
  return avatarStateFromInputs(
    inputs: avatarInputs(asOf: asOf),
    targets: targets,
    asOf: asOf,
    previousStage: previousStage,
  );
}

/// Synthetic profile fixture.
UserProfile testAvatarProfile({
  int id = 1,
  int? sleepTargetMin = 420,
  int? sleepTargetMax = 540,
  int? waterTargetCups = 8,
}) {
  return UserProfile(
    id: id,
    name: 'River',
    weightUnit: WeightUnit.kg,
    heightCm: 170,
    sleepTargetMin: sleepTargetMin,
    sleepTargetMax: sleepTargetMax,
    waterTargetCups: waterTargetCups,
    cupMl: 240,
    timeZone: 'local',
    usageEventsOptIn: false,
    createdAtUtc: testAvatarNowUtc,
    updatedAtUtc: testAvatarNowUtc,
  );
}

/// In-memory metric reader returning a mutable fixture.
class FakeAvatarMetricReader implements AvatarMetricReader {
  FakeAvatarMetricReader(this.inputs);

  AvatarMetricInputs inputs;
  final List<LocalDate> calls = [];

  @override
  Future<AvatarMetricInputs> readRolling7Metrics({
    required LocalDate asOf,
  }) async {
    calls.add(asOf);
    return inputs;
  }
}

/// In-memory derived avatar cache repository.
class FakeAvatarStateRepository implements AvatarStateRepository {
  AvatarState? state;
  int saveCount = 0;
  final StreamController<AvatarState?> _controller =
      StreamController<AvatarState?>.broadcast();

  @override
  Stream<AvatarState?> watchAvatarState() async* {
    yield state;
    yield* _controller.stream;
  }

  @override
  Future<AvatarState?> readAvatarState() async => state;

  @override
  Future<void> saveAvatarState(AvatarState value) async {
    state = value;
    saveCount++;
    _controller.add(value);
  }

  Future<void> dispose() => _controller.close();
}

/// In-memory profile repository for service target resolution.
class FakeAvatarProfileRepository implements ProfileRepository {
  FakeAvatarProfileRepository(this.profile);

  UserProfile? profile;
  final List<ProfileSettings> saved = [];

  @override
  Stream<UserProfile?> watchProfile() async* {
    yield profile;
  }

  @override
  Future<UserProfile?> readProfile() async => profile;

  @override
  Future<void> saveProfile(ProfileSettings settings) async {
    saved.add(settings);
    final now = testAvatarNowUtc;
    profile = UserProfile(
      id: profile?.id ?? 1,
      name: settings.name,
      weightUnit: settings.weightUnit,
      heightCm: settings.heightCm,
      sleepTargetMin: settings.sleepTargetMin,
      sleepTargetMax: settings.sleepTargetMax,
      waterTargetCups: settings.waterTargetCups,
      cupMl: settings.cupMl,
      timeZone: settings.timeZone,
      usageEventsOptIn: profile?.usageEventsOptIn ?? false,
      createdAtUtc: profile?.createdAtUtc ?? now,
      updatedAtUtc: now,
    );
  }
}

/// In-memory workout-plan repository exposing only plan summaries.
class FakeWorkoutPlanRepository implements WorkoutPlanRepository {
  FakeWorkoutPlanRepository([List<WorkoutPlanSummary>? plans])
    : plans = plans ?? [];

  List<WorkoutPlanSummary> plans;

  @override
  Stream<List<WorkoutPlanSummary>> watchPlans({bool? activeOnly}) async* {
    yield activeOnly == true
        ? plans.where((plan) => plan.active).toList()
        : List.of(plans);
  }

  @override
  Stream<WorkoutPlan?> watchPlan(int planId) async* {
    yield null;
  }

  @override
  Future<WorkoutPlan?> readPlan(int planId) async => null;

  @override
  Future<int> savePlan(WorkoutPlanDraft draft, {int? planId}) async {
    throw UnimplementedError('Not used by avatar tests.');
  }

  @override
  Future<void> deletePlan(int planId) async {
    throw UnimplementedError('Not used by avatar tests.');
  }
}

/// Synthetic plan summary fixture.
WorkoutPlanSummary testWorkoutPlan({
  required int id,
  int? targetFrequencyPerWeek = 3,
  bool active = true,
  DateTime? updatedAtUtc,
}) {
  return WorkoutPlanSummary(
    id: id,
    name: 'Plan $id',
    dayOfWeek: null,
    targetFrequencyPerWeek: targetFrequencyPerWeek,
    targetMuscleGroupIds: const {},
    notes: null,
    active: active,
    createdAtUtc: testAvatarNowUtc,
    updatedAtUtc: updatedAtUtc ?? testAvatarNowUtc,
  );
}

/// In-memory taxonomy mapping reader for the analytics bridge.
class FakeAvatarTaxonomyRepository implements ExerciseTaxonomyRepository {
  FakeAvatarTaxonomyRepository(this.mappings);

  final Map<String, ExerciseTaxonomyMapping> mappings;

  @override
  Future<TaxonomyCatalog> readCatalog({required String locale}) async {
    throw UnimplementedError('Not used by avatar tests.');
  }

  @override
  Future<ExerciseTaxonomyMapping?> readExerciseMapping(
    String exerciseId,
  ) async => mappings[exerciseId];
}
