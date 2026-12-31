import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/domain/milestones/milestone_definitions.dart';
import 'package:zen_monkey/domain/milestones/milestone_domain.dart';

LocalDate _date(int day) => LocalDate(2026, 1, day);

MilestoneDayFacts _day(
  int day, {
  bool workout = false,
  bool threeColors = false,
  int colorCount = 0,
  bool sleep = false,
  bool water = false,
}) {
  return MilestoneDayFacts(
    localDate: _date(day),
    hasManualWorkout: workout,
    hasThreeColorMeal: threeColors,
    dayColorCount: colorCount,
    sleepTargetMet: sleep,
    hydrationTargetMet: water,
  );
}

MilestoneFacts _facts({
  int workouts = 0,
  Set<String> groups = const {},
  List<MilestoneDayFacts> days = const [],
}) {
  return MilestoneFacts(
    manualWorkoutCount: workouts,
    coveredMuscleGroupIds: groups,
    days: days,
  );
}

void main() {
  test('seven consecutive four-dimension target days are required', () {
    final seven = [
      for (var d = 1; d <= 7; d++)
        _day(d, workout: true, threeColors: true, sleep: true, water: true),
    ];
    final result = evaluateMilestoneTriggers(_facts(days: seven));
    expect(
      result.isEligible(MilestoneKeys.sevenConsecutiveFourDimensionTargets),
      isTrue,
    );

    final six = seven.take(6).toList();
    final sixResult = evaluateMilestoneTriggers(_facts(days: six));
    expect(
      sixResult.isEligible(MilestoneKeys.sevenConsecutiveFourDimensionTargets),
      isFalse,
    );

    final gap = [
      ...seven.take(3),
      _day(5, workout: true, threeColors: true, sleep: true, water: true),
      ...seven.skip(3).take(3),
    ];
    final gapResult = evaluateMilestoneTriggers(_facts(days: gap));
    expect(
      gapResult.isEligible(MilestoneKeys.sevenConsecutiveFourDimensionTargets),
      isFalse,
    );

    final missingHydration = [
      for (var d = 1; d <= 7; d++)
        _day(d, workout: true, threeColors: true, sleep: true, water: d != 4),
    ];
    expect(
      evaluateMilestoneTriggers(
        _facts(days: missingHydration),
      ).isEligible(MilestoneKeys.sevenConsecutiveFourDimensionTargets),
      isFalse,
    );

    final colorUnionDoesNotCountAsMealTarget = [
      for (var d = 1; d <= 7; d++)
        _day(
          d,
          workout: true,
          threeColors: false,
          colorCount: 4,
          sleep: true,
          water: true,
        ),
    ];
    expect(
      evaluateMilestoneTriggers(
        _facts(days: colorUnionDoesNotCountAsMealTarget),
      ).isEligible(MilestoneKeys.sevenConsecutiveFourDimensionTargets),
      isFalse,
    );
  });

  test('first full muscle coverage requires all 24 canonical groups', () {
    final all = MilestoneDefinitions.canonicalMuscleGroups.toSet();
    expect(all, hasLength(24));
    final complete = evaluateMilestoneTriggers(_facts(groups: all));
    expect(complete.isEligible(MilestoneKeys.firstFullMuscleCoverage), isTrue);
    final incomplete = evaluateMilestoneTriggers(
      _facts(groups: all.toList().take(23).toSet()),
    );
    expect(
      incomplete.isEligible(MilestoneKeys.firstFullMuscleCoverage),
      isFalse,
    );
    final unknownExtra = evaluateMilestoneTriggers(
      _facts(groups: {...all.toList().take(23), 'not-a-canonical-group'}),
    );
    expect(
      unknownExtra.isEligible(MilestoneKeys.firstFullMuscleCoverage),
      isFalse,
    );
  });

  test('hundred cumulative workouts are required', () {
    expect(
      evaluateMilestoneTriggers(
        _facts(workouts: 100),
      ).isEligible(MilestoneKeys.hundredCumulativeWorkouts),
      isTrue,
    );
    expect(
      evaluateMilestoneTriggers(
        _facts(workouts: 99),
      ).isEligible(MilestoneKeys.hundredCumulativeWorkouts),
      isFalse,
    );
  });

  test('fourteen consecutive sleep-target nights are required', () {
    final fourteen = [for (var d = 1; d <= 14; d++) _day(d, sleep: true)];
    expect(
      evaluateMilestoneTriggers(
        _facts(days: fourteen),
      ).isEligible(MilestoneKeys.fourteenConsecutiveSleepTargets),
      isTrue,
    );
    expect(
      evaluateMilestoneTriggers(
        _facts(days: fourteen.take(13).toList()),
      ).isEligible(MilestoneKeys.fourteenConsecutiveSleepTargets),
      isFalse,
    );
    final gapDays = [for (var d = 1; d <= 15; d++) _day(d, sleep: d != 7)];
    expect(
      evaluateMilestoneTriggers(
        _facts(days: gapDays),
      ).isEligible(MilestoneKeys.fourteenConsecutiveSleepTargets),
      isFalse,
    );
  });

  test('thirty consecutive four-color days are required', () {
    final thirty = [for (var d = 1; d <= 30; d++) _day(d, colorCount: 4)];
    expect(
      evaluateMilestoneTriggers(
        _facts(days: thirty),
      ).isEligible(MilestoneKeys.thirtyConsecutiveDaysFourOrMoreColors),
      isTrue,
    );
    expect(
      evaluateMilestoneTriggers(
        _facts(days: thirty.take(29).toList()),
      ).isEligible(MilestoneKeys.thirtyConsecutiveDaysFourOrMoreColors),
      isFalse,
    );
    final threeColors = [for (var d = 1; d <= 30; d++) _day(d, colorCount: 3)];
    expect(
      evaluateMilestoneTriggers(
        _facts(days: threeColors),
      ).isEligible(MilestoneKeys.thirtyConsecutiveDaysFourOrMoreColors),
      isFalse,
    );
    final gap = [
      for (var d = 1; d <= 31; d++) _day(d, colorCount: d == 15 ? 3 : 4),
    ];
    expect(
      evaluateMilestoneTriggers(
        _facts(days: gap),
      ).isEligible(MilestoneKeys.thirtyConsecutiveDaysFourOrMoreColors),
      isFalse,
    );
  });

  test('all eligible keys are returned in deterministic catalogue order', () {
    final allGroups = MilestoneDefinitions.canonicalMuscleGroups.toSet();
    final days = [
      for (var d = 1; d <= 30; d++)
        _day(
          d,
          workout: true,
          threeColors: true,
          colorCount: 4,
          sleep: true,
          water: true,
        ),
    ];
    final result = evaluateMilestoneTriggers(
      _facts(workouts: 120, groups: allGroups, days: days),
    );
    expect(result.eligibleKeys, MilestoneKeys.all);
  });

  test('facts normalize duplicate dates and reject negative workouts', () {
    final duplicate = evaluateMilestoneTriggers(
      _facts(days: [_day(1, sleep: true), _day(1, sleep: false)]),
    );
    expect(
      duplicate.isEligible(MilestoneKeys.fourteenConsecutiveSleepTargets),
      isFalse,
    );
    expect(() => _facts(workouts: -1), throwsA(isA<ArgumentError>()));
  });
}
