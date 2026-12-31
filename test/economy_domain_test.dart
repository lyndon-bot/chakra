import 'package:flutter_test/flutter_test.dart';
import 'package:zen_monkey/data/repositories/economy_repository.dart';
import 'package:zen_monkey/data/repositories/hydration_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/data/repositories/meal_repository.dart';
import 'package:zen_monkey/data/repositories/profile_repository.dart';
import 'package:zen_monkey/data/repositories/repository_types.dart';
import 'package:zen_monkey/data/repositories/sleep_repository.dart';
import 'package:zen_monkey/data/repositories/workout_types.dart';
import 'package:zen_monkey/domain/economy/zen_coin_rules.dart';
import 'package:zen_monkey/domain/economy/zen_scoreboard_calculator.dart';

UserProfile _profile({
  int? sleepMin = 420,
  int? sleepMax = 540,
  int? waterTargetCups = 8,
}) {
  final timestamp = DateTime.utc(2026, 12, 30, 12);
  return UserProfile(
    id: 1,
    name: 'River',
    weightUnit: WeightUnit.kg,
    heightCm: null,
    sleepTargetMin: sleepMin,
    sleepTargetMax: sleepMax,
    waterTargetCups: waterTargetCups,
    cupMl: 240,
    timeZone: 'local',
    usageEventsOptIn: false,
    createdAtUtc: timestamp,
    updatedAtUtc: timestamp,
  );
}

SleepLog _sleepLog({
  required LocalDate night,
  int? durationMin,
  RecordOrigin origin = RecordOrigin.manual,
  DateTime? sleepStartUtc,
  DateTime? sleepEndUtc,
}) {
  final start =
      sleepStartUtc ?? DateTime.utc(night.year, night.month, night.day - 1, 23);
  final end =
      sleepEndUtc ?? DateTime.utc(night.year, night.month, night.day, 7);
  return SleepLog(
    id: 1,
    sleepStartUtc: start,
    sleepEndUtc: end,
    localNightDate: night,
    durationMin: durationMin,
    qualityScore: null,
    recoveryFeeling: null,
    recoveryScore: null,
    notes: null,
    origin: origin,
    occurredAtUtc: end,
    createdAtUtc: end,
    updatedAtUtc: end,
  );
}

WaterLog _waterLog({
  int id = 1,
  int cups = 1,
  required LocalDate date,
  RecordOrigin origin = RecordOrigin.manual,
  DateTime? occurredAtUtc,
}) {
  final occurred =
      occurredAtUtc ?? DateTime.utc(date.year, date.month, date.day, 12);
  return WaterLog(
    id: id,
    cups: cups,
    localDate: date,
    occurredAtUtc: occurred,
    origin: origin,
    createdAtUtc: occurred,
    updatedAtUtc: occurred,
  );
}

ZenLedgerEntry _entry({
  required int id,
  required ZenTransactionKind kind,
  required int amount,
  required LocalDate localDate,
  String? sourceEventId,
}) {
  return ZenLedgerEntry(
    id: id,
    kind: kind,
    amount: amount,
    sourceEventId: sourceEventId ?? '$kind:$id',
    exerciseId: null,
    exerciseName: null,
    effort: null,
    note: null,
    localDate: localDate,
    createdAtUtc: DateTime.utc(
      localDate.year,
      localDate.month,
      localDate.day,
      12,
    ),
    balanceAfter: 0,
  );
}

void main() {
  final today = LocalDate(2026, 12, 30);

  test('D-07 reward amounts and effort mapping are final', () {
    expect(zenWorkoutReward(EffortTier.light), 10);
    expect(zenWorkoutReward(EffortTier.steady), 20);
    expect(zenWorkoutReward(EffortTier.hard), 30);
    expect(zenWorkoutLightReward, 10);
    expect(zenWorkoutSteadyReward, 20);
    expect(zenWorkoutHardReward, 30);
    expect(zenMealReward, 5);
    expect(zenSleepTargetReward, 10);
    expect(zenHydrationTargetReward, 5);
    expect(zenWeeklyAttendanceReward, 50);
    expect(zenBlindSpotWeekReward, 30);
    expect(zenRetroactiveLogCost, 10);
    expect(zenMaxRetroactiveLogsPerWeek, 2);
  });

  test('meal reward requires at least three distinct approved colors', () {
    expect(zenMealEarnsReward(const {}), isFalse);
    expect(zenMealEarnsReward(const {MealColor.red, MealColor.green}), isFalse);
    expect(
      zenMealEarnsReward(const {
        MealColor.red,
        MealColor.green,
        MealColor.bluePurple,
      }),
      isTrue,
    );
    expect(zenMealEarnsReward(MealColor.values.toSet()), isTrue);
  });

  test('sleep target uses the current two-bound range and shared duration', () {
    final profile = _profile();
    final night = LocalDate(2026, 12, 30);

    expect(
      zenSleepTargetMet(_sleepLog(night: night, durationMin: 480), profile),
      isTrue,
    );
    expect(
      zenSleepTargetMet(_sleepLog(night: night, durationMin: 420), profile),
      isTrue,
    );
    expect(
      zenSleepTargetMet(_sleepLog(night: night, durationMin: 540), profile),
      isTrue,
    );
    expect(
      zenSleepTargetMet(_sleepLog(night: night, durationMin: 419), profile),
      isFalse,
    );
    expect(
      zenSleepTargetMet(_sleepLog(night: night, durationMin: 541), profile),
      isFalse,
    );

    // Stored duration is optional; the shared D-08 derivation supplies 480.
    expect(zenSleepTargetMet(_sleepLog(night: night), profile), isTrue);

    // Missing or invalid target bounds are unknown, never a default target.
    expect(
      evaluateZenSleepTarget(
        _sleepLog(night: night, durationMin: 480),
        _profile(sleepMin: null),
      ),
      ZenSleepTargetResult.targetMissing,
    );
    expect(
      evaluateZenSleepTarget(
        _sleepLog(night: night, durationMin: 480),
        _profile(sleepMin: 600, sleepMax: 500),
      ),
      ZenSleepTargetResult.targetMissing,
    );

    // Imported nights never qualify; invalid/zero durations stay unknown.
    expect(
      evaluateZenSleepTarget(
        _sleepLog(
          night: night,
          durationMin: 480,
          origin: RecordOrigin.imported,
        ),
        profile,
      ),
      ZenSleepTargetResult.imported,
    );
    expect(
      evaluateZenSleepTarget(_sleepLog(night: night, durationMin: 0), profile),
      ZenSleepTargetResult.durationUnknown,
    );
  });

  test('hydration target counts manual cups only and requires a target', () {
    final date = LocalDate(2026, 12, 30);
    final profile = _profile(waterTargetCups: 8);
    final manual = [
      _waterLog(id: 1, cups: 5, date: date),
      _waterLog(id: 2, cups: 3, date: date),
    ];
    expect(zenHydrationTargetMet(manual, profile), isTrue);
    expect(
      zenHydrationTargetMet([
        _waterLog(id: 3, cups: 3, date: date),
        _waterLog(id: 4, cups: 10, date: date, origin: RecordOrigin.imported),
      ], profile),
      isFalse,
    );
    expect(
      evaluateZenHydrationTarget(manual, _profile(waterTargetCups: null)),
      ZenHydrationTargetResult.targetMissing,
    );
    expect(
      evaluateZenHydrationTarget(manual, _profile(waterTargetCups: 0)),
      ZenHydrationTargetResult.targetMissing,
    );
  });

  test('local week is Monday through Sunday including year boundaries', () {
    expect(zenStartOfWeek(LocalDate(2026, 12, 30)), LocalDate(2026, 12, 28));
    expect(zenStartOfWeek(LocalDate(2026, 12, 28)), LocalDate(2026, 12, 28));
    expect(zenStartOfWeek(LocalDate(2027, 1, 3)), LocalDate(2026, 12, 28));
    final range = zenWeekRange(LocalDate(2026, 12, 31));
    expect(range.start, LocalDate(2026, 12, 28));
    expect(range.end, LocalDate(2027, 1, 3));
    expect(range.contains(LocalDate(2026, 12, 28)), isTrue);
    expect(range.contains(LocalDate(2027, 1, 3)), isTrue);
    expect(range.contains(LocalDate(2027, 1, 4)), isFalse);
    expect(zenWeekRange(LocalDate(2027, 1, 4)).start, LocalDate(2027, 1, 4));
  });

  test('weekly attendance needs three distinct local workout days', () {
    final weekStart = LocalDate(2026, 12, 28);
    expect(
      zenWeeklyAttendanceMet(
        workoutDates: [
          LocalDate(2026, 12, 28),
          LocalDate(2026, 12, 29),
          LocalDate(2026, 12, 30),
        ],
        weekStart: weekStart,
      ),
      isTrue,
    );
    expect(
      zenWeeklyAttendanceThresholdDate(
        workoutDates: [
          LocalDate(2026, 12, 30),
          LocalDate(2026, 12, 28),
          LocalDate(2026, 12, 29),
        ],
        weekStart: weekStart,
      ),
      LocalDate(2026, 12, 30),
    );
    expect(
      zenWeeklyAttendanceMet(
        workoutDates: [
          LocalDate(2026, 12, 28),
          LocalDate(2026, 12, 28),
          LocalDate(2026, 12, 29),
        ],
        weekStart: weekStart,
      ),
      isFalse,
    );
    expect(
      zenWeeklyAttendanceMet(
        workoutDates: [
          LocalDate(2026, 12, 28),
          LocalDate(2026, 12, 30),
          LocalDate(2027, 1, 3),
        ],
        weekStart: weekStart,
      ),
      isTrue,
    );
    expect(
      zenWeeklyAttendanceMet(
        workoutDates: [
          LocalDate(2026, 12, 27),
          LocalDate(2027, 1, 4),
          LocalDate(2027, 1, 5),
        ],
        weekStart: weekStart,
      ),
      isFalse,
    );
  });

  test('blind-spot week requires all 24 canonical groups', () {
    final required = {
      for (var index = 1; index <= zenCanonicalMuscleGroupCount; index++)
        'group_$index',
    };
    expect(
      zenBlindSpotWeekMet(
        coveredGroupIds: Set<String>.from(required),
        requiredGroupIds: required,
      ),
      isTrue,
    );
    expect(
      zenBlindSpotWeekMet(
        coveredGroupIds: Set<String>.from(required)..remove('group_24'),
        requiredGroupIds: required,
      ),
      isFalse,
    );
    expect(
      zenBlindSpotWeekMet(
        coveredGroupIds: Set<String>.from(required)..add('extra_group'),
        requiredGroupIds: required,
      ),
      isTrue,
    );
    expect(
      zenBlindSpotWeekMet(
        coveredGroupIds: Set<String>.from(required),
        requiredGroupIds: Set<String>.from(required)..remove('group_24'),
      ),
      isFalse,
    );
  });

  test(
    'workout streak counts consecutive local days ending today or yesterday',
    () {
      expect(
        zenWorkoutStreak(
          workoutDates: [
            LocalDate(2026, 12, 28),
            LocalDate(2026, 12, 29),
            LocalDate(2026, 12, 30),
          ],
          today: today,
        ),
        3,
      );
      expect(
        zenWorkoutStreak(
          workoutDates: [LocalDate(2026, 12, 30), LocalDate(2026, 12, 28)],
          today: today,
        ),
        1,
      );
      expect(
        zenWorkoutStreak(
          workoutDates: [LocalDate(2026, 12, 29), LocalDate(2026, 12, 28)],
          today: today,
        ),
        2,
      );
      expect(
        zenWorkoutStreak(
          workoutDates: [LocalDate(2026, 12, 27), LocalDate(2026, 12, 28)],
          today: today,
        ),
        0,
      );
      expect(
        zenWorkoutStreak(
          workoutDates: [
            LocalDate(2026, 12, 30),
            LocalDate(2026, 12, 30),
            LocalDate(2026, 12, 29),
          ],
          today: today,
        ),
        2,
      );
      expect(zenWorkoutStreak(workoutDates: [], today: today), 0);
      expect(
        zenWorkoutStreak(
          workoutDates: [LocalDate(2026, 12, 30), LocalDate(2026, 12, 27)],
          today: today,
        ),
        1,
      );
    },
  );

  test(
    'retroactive count is per local week and only counts retroactive spends',
    () {
      final weekStart = LocalDate(2026, 12, 28);
      final entries = [
        _entry(
          id: 1,
          kind: ZenTransactionKind.retroactiveLog,
          amount: -10,
          localDate: LocalDate(2026, 12, 28),
        ),
        _entry(
          id: 2,
          kind: ZenTransactionKind.retroactiveLog,
          amount: -10,
          localDate: LocalDate(2027, 1, 3),
        ),
        _entry(
          id: 3,
          kind: ZenTransactionKind.spend,
          amount: -10,
          localDate: LocalDate(2026, 12, 29),
        ),
        _entry(
          id: 4,
          kind: ZenTransactionKind.retroactiveLog,
          amount: -10,
          localDate: LocalDate(2027, 1, 4),
        ),
      ];
      expect(zenRetroactiveLogsInWeek(entries, weekStart), 2);
      expect(zenRetroactiveLogsInWeek(entries, LocalDate(2027, 1, 4)), 1);
    },
  );

  test('scoreboard calculator uses sum-based balance and workout entries', () {
    final entries = [
      _entry(
        id: 1,
        kind: ZenTransactionKind.workout,
        amount: 20,
        localDate: LocalDate(2026, 12, 29),
      ),
      _entry(
        id: 2,
        kind: ZenTransactionKind.workout,
        amount: 30,
        localDate: LocalDate(2026, 12, 30),
      ),
      _entry(
        id: 3,
        kind: ZenTransactionKind.mealColors,
        amount: 5,
        localDate: LocalDate(2026, 12, 30),
      ),
      _entry(
        id: 4,
        kind: ZenTransactionKind.spend,
        amount: -10,
        localDate: LocalDate(2026, 12, 30),
      ),
      _entry(
        id: 5,
        kind: ZenTransactionKind.retroactiveLog,
        amount: -10,
        localDate: LocalDate(2026, 12, 29),
      ),
    ];
    final scoreboard = const ZenScoreboardCalculator().compute(
      entries: entries,
      today: today,
    );
    expect(scoreboard.balance, 35);
    expect(scoreboard.totalEarned, 55);
    expect(scoreboard.totalSpent, 20);
    expect(scoreboard.completedPracticeCount, 2);
    expect(scoreboard.currentWorkoutStreak, 2);
    expect(scoreboard.lastWorkoutLocalDate, LocalDate(2026, 12, 30));

    final empty = const ZenScoreboardCalculator().compute(
      entries: const [],
      today: today,
    );
    expect(empty.balance, 0);
    expect(empty.totalEarned, 0);
    expect(empty.totalSpent, 0);
    expect(empty.completedPracticeCount, 0);
    expect(empty.currentWorkoutStreak, 0);
    expect(empty.lastWorkoutLocalDate, isNull);
  });

  test('transaction kinds split into reward and spending signs', () {
    for (final kind in [
      ZenTransactionKind.workout,
      ZenTransactionKind.mealColors,
      ZenTransactionKind.sleepTarget,
      ZenTransactionKind.hydrationTarget,
      ZenTransactionKind.weeklyAttendance,
      ZenTransactionKind.blindSpotFreeWeek,
    ]) {
      expect(zenIsRewardKind(kind), isTrue);
      expect(zenIsSpendKind(kind), isFalse);
    }
    for (final kind in [
      ZenTransactionKind.retroactiveLog,
      ZenTransactionKind.philosophyCard,
      ZenTransactionKind.decoration,
      ZenTransactionKind.spend,
    ]) {
      expect(zenIsRewardKind(kind), isFalse);
      expect(zenIsSpendKind(kind), isTrue);
    }
  });
}
