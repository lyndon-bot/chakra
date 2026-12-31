/// Final D-07 Zen Coin rules.
///
/// This library is the single production implementation of the approved
/// economy amounts, thresholds, local-week boundary, workout streak, weekly
/// attendance, blind-spot coverage, and retroactive-log policy. Widgets,
/// repositories, and the source-event service consume these rules; they do
/// not redefine the amounts or date math.
///
/// The rules are local-only and append-only. Imported/starter rows are
/// excluded by the predicate functions where origin is available, and the
/// repository has no import path. Unknown data never earns a reward.
library;

import '../../data/repositories/economy_repository.dart';
import '../../data/repositories/hydration_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/repository_types.dart';
import '../../data/repositories/sleep_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../recovery/recovery_score.dart';

/// D-07 workout reward: Light.
const int zenWorkoutLightReward = 10;

/// D-07 workout reward: Steady.
const int zenWorkoutSteadyReward = 20;

/// D-07 workout reward: Hard.
const int zenWorkoutHardReward = 30;

/// D-07 meal reward for a meal with at least three approved colors.
const int zenMealReward = 5;

/// Minimum distinct meal colors for the meal reward (D-07).
const int zenMealMinimumColors = 3;

/// D-07 sleep-target reward, once per local night.
const int zenSleepTargetReward = 10;

/// D-07 hydration-target reward, once per local day.
const int zenHydrationTargetReward = 5;

/// D-07 weekly full-attendance reward, once per local week.
const int zenWeeklyAttendanceReward = 50;

/// Minimum distinct local workout days in a Monday–Sunday week.
const int zenWeeklyAttendanceMinimumDays = 3;

/// D-07 muscle blind-spot-free week reward, once per local week.
const int zenBlindSpotWeekReward = 30;

/// Number of canonical muscle groups that must be covered for the weekly
/// blind-spot-free reward.
const int zenCanonicalMuscleGroupCount = 24;

/// D-07 retroactive-log cost in Zen Coins.
const int zenRetroactiveLogCost = 10;

/// Maximum retroactive logs per local week (D-07).
const int zenMaxRetroactiveLogsPerWeek = 2;

/// Lowest approved Philosophy Card price (D-07).
const int zenPhilosophyCardMinCost = 20;

/// Highest approved Philosophy Card price (D-07).
const int zenPhilosophyCardMaxCost = 50;

/// Maps a user-selected D-07 effort tier to its workout reward.
int zenWorkoutReward(EffortTier effort) {
  return switch (effort) {
    EffortTier.light => zenWorkoutLightReward,
    EffortTier.steady => zenWorkoutSteadyReward,
    EffortTier.hard => zenWorkoutHardReward,
  };
}

/// Whether a meal's distinct approved colors reach the D-07 3-color target.
///
/// Empty color tags mean unknown and never earn a reward.
bool zenMealEarnsReward(Set<MealColor> colors) {
  return colors.length >= zenMealMinimumColors;
}

/// Result of evaluating the D-07 sleep-target rule for one local night.
enum ZenSleepTargetResult {
  /// The night row is imported and excluded from D-07 rewards.
  imported,

  /// The current profile does not have a valid two-bound sleep target.
  targetMissing,

  /// Neither the stored nor derived duration can be evaluated.
  durationUnknown,

  /// A valid duration exists but is outside the personal target range.
  notMet,

  /// A valid duration is inside the personal target range.
  met,
}

/// Evaluates D-07's sleep target-hit rule for one local night.
///
/// The target is the current profile's two-bound range (no target history);
/// missing or invalid bounds are unknown, never a default. Duration uses the
/// stored `duration_min` when present and otherwise the shared D-08
/// [deriveSleepDurationMinutes] helper. This is the D-07 target-hit rule, not
/// the D-08 recovery score: quality and recovery feeling are not required.
ZenSleepTargetResult evaluateZenSleepTarget(
  SleepLog log,
  UserProfile? profile,
) {
  if (log.origin == RecordOrigin.imported) {
    return ZenSleepTargetResult.imported;
  }
  final range = SleepTargetRange.tryCreate(
    minMinutes: profile?.sleepTargetMin,
    maxMinutes: profile?.sleepTargetMax,
  );
  if (range == null) return ZenSleepTargetResult.targetMissing;
  final duration =
      log.durationMin ??
      deriveSleepDurationMinutes(log.sleepStartUtc, log.sleepEndUtc);
  if (duration == null || duration <= 0 || duration > maxSleepDurationMinutes) {
    return ZenSleepTargetResult.durationUnknown;
  }
  return range.contains(duration)
      ? ZenSleepTargetResult.met
      : ZenSleepTargetResult.notMet;
}

/// Whether the D-07 sleep target was met for [log].
bool zenSleepTargetMet(SleepLog log, UserProfile? profile) {
  return evaluateZenSleepTarget(log, profile) == ZenSleepTargetResult.met;
}

/// Result of evaluating the D-07 hydration-target rule for one local day.
enum ZenHydrationTargetResult {
  /// The current profile does not have a positive daily water target.
  targetMissing,

  /// Manual cups are below the daily target.
  notMet,

  /// Manual cups meet or exceed the daily target.
  met,
}

/// Evaluates D-07's hydration target-hit rule.
///
/// Only manual-origin cups count; imported cups are reported separately and
/// never contribute to a target hit. A missing or zero target is unknown, not
/// a target hit. Target changes use the current profile target because v1.0
/// has no target-history table.
ZenHydrationTargetResult evaluateZenHydrationTarget(
  Iterable<WaterLog> logs,
  UserProfile? profile,
) {
  final target = profile?.waterTargetCups;
  if (target == null || target <= 0) {
    return ZenHydrationTargetResult.targetMissing;
  }
  var manualCups = 0;
  for (final log in logs) {
    if (log.origin == RecordOrigin.manual) {
      manualCups += log.cups;
    }
  }
  return manualCups >= target
      ? ZenHydrationTargetResult.met
      : ZenHydrationTargetResult.notMet;
}

/// Whether the D-07 hydration target was met for [logs].
bool zenHydrationTargetMet(Iterable<WaterLog> logs, UserProfile? profile) {
  return evaluateZenHydrationTarget(logs, profile) ==
      ZenHydrationTargetResult.met;
}

/// Returns the Monday that starts the local Monday–Sunday week containing
/// [date].
LocalDate zenStartOfWeek(LocalDate date) {
  final weekday = DateTime.utc(date.year, date.month, date.day).weekday;
  // DateTime.weekday: Monday = 1 ... Sunday = 7.
  return _addLocalDays(date, -(weekday - 1));
}

/// Returns the inclusive Monday–Sunday local-date range containing [date].
LocalDateRange zenWeekRange(LocalDate date) {
  final start = zenStartOfWeek(date);
  return LocalDateRange(start: start, end: _addLocalDays(start, 6));
}

/// Counts the consecutive local workout days ending today or yesterday.
///
/// [workoutDates] are captured local dates with at least one completed
/// workout event; duplicates collapse to one day. A missing day ends the
/// streak. If today has no workout yet, a streak ending yesterday is still
/// current for the rest of today. Future dates are ignored. This is a display
/// metric and never awards Zen Coins.
int zenWorkoutStreak({
  required Iterable<LocalDate> workoutDates,
  required LocalDate today,
}) {
  final dates = workoutDates.toSet();
  if (dates.isEmpty) return 0;
  final anchor = dates.contains(today) ? today : _addLocalDays(today, -1);
  if (!dates.contains(anchor)) return 0;
  var streak = 0;
  var cursor = anchor;
  while (dates.contains(cursor)) {
    streak++;
    cursor = _addLocalDays(cursor, -1);
  }
  return streak;
}

/// Whether the local week starting at [weekStart] has at least three distinct
/// local workout days.
///
/// The week is normalized to its Monday start; dates outside the Monday–Sunday
/// range are ignored. Imported exclusion is the caller's responsibility.
bool zenWeeklyAttendanceMet({
  required Iterable<LocalDate> workoutDates,
  required LocalDate weekStart,
}) {
  return zenWeeklyAttendanceThresholdDate(
        workoutDates: workoutDates,
        weekStart: weekStart,
      ) !=
      null;
}

/// Returns the local date on which the third distinct workout day of the week
/// was reached, or `null` when attendance is below three days.
LocalDate? zenWeeklyAttendanceThresholdDate({
  required Iterable<LocalDate> workoutDates,
  required LocalDate weekStart,
}) {
  final week = zenWeekRange(weekStart);
  final distinct = <LocalDate>{
    for (final date in workoutDates)
      if (week.contains(date)) date,
  }.toList()..sort((a, b) => a.compareTo(b));
  if (distinct.length < zenWeeklyAttendanceMinimumDays) return null;
  return distinct[zenWeeklyAttendanceMinimumDays - 1];
}

/// Whether all required canonical muscle groups are covered in a week.
///
/// Coverage uses the canonical target/supporting group union from the
/// approved exercise taxonomy. The required set must contain exactly the 24
/// canonical groups; a partial or empty set is unknown and cannot award.
bool zenBlindSpotWeekMet({
  required Set<String> coveredGroupIds,
  required Set<String> requiredGroupIds,
}) {
  if (requiredGroupIds.length != zenCanonicalMuscleGroupCount) return false;
  return requiredGroupIds.isNotEmpty &&
      coveredGroupIds.containsAll(requiredGroupIds);
}

/// Counts retroactive-log spend entries whose captured local date falls in
/// the local week containing [weekStart].
int zenRetroactiveLogsInWeek(
  Iterable<ZenLedgerEntry> entries,
  LocalDate weekStart,
) {
  final week = zenWeekRange(weekStart);
  var used = 0;
  for (final entry in entries) {
    if (entry.kind == ZenTransactionKind.retroactiveLog &&
        week.contains(entry.localDate)) {
      used++;
    }
  }
  return used;
}

/// Whether [kind] is a D-07 reward kind (signed amount must be positive).
bool zenIsRewardKind(ZenTransactionKind kind) {
  return switch (kind) {
    ZenTransactionKind.workout ||
    ZenTransactionKind.mealColors ||
    ZenTransactionKind.sleepTarget ||
    ZenTransactionKind.hydrationTarget ||
    ZenTransactionKind.weeklyAttendance ||
    ZenTransactionKind.blindSpotFreeWeek => true,
    ZenTransactionKind.retroactiveLog ||
    ZenTransactionKind.philosophyCard ||
    ZenTransactionKind.decoration ||
    ZenTransactionKind.spend => false,
  };
}

/// Whether [kind] is a D-07 spending kind (signed amount must be negative).
bool zenIsSpendKind(ZenTransactionKind kind) => !zenIsRewardKind(kind);

LocalDate _addLocalDays(LocalDate date, int days) {
  final shifted = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(Duration(days: days));
  return LocalDate(shifted.year, shifted.month, shifted.day);
}
