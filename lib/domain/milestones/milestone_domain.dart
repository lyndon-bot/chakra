/// Deterministic P2.6 milestone trigger evaluation.
///
/// This pure domain consumes source facts already filtered to manual in-app
/// events (imported/starter history is excluded by the source reader). It
/// never consumes or changes D-06/D-07 formulas, never awards Zen Coins, and
/// returns a single ordered list of eligible stable milestone keys.
library;

import '../../data/repositories/local_day.dart';
import 'milestone_definitions.dart';

/// One local day's manual source facts used by the trigger rules.
final class MilestoneDayFacts {
  /// Creates a day's facts.
  const MilestoneDayFacts({
    required this.localDate,
    required this.hasManualWorkout,
    required this.hasThreeColorMeal,
    required this.dayColorCount,
    required this.sleepTargetMet,
    required this.hydrationTargetMet,
  });

  /// Captured local date.
  final LocalDate localDate;

  /// At least one manual workout session was logged on this date.
  final bool hasManualWorkout;

  /// At least one manual meal on this date carried 3+ distinct colors.
  final bool hasThreeColorMeal;

  /// Distinct approved meal colors across all manual meals on this date.
  final int dayColorCount;

  /// A manual sleep log for this wake date met the current sleep target.
  final bool sleepTargetMet;

  /// Manual water logs for this date met the current water target.
  final bool hydrationTargetMet;

  /// Whether all four dimension targets were met on this local day.
  bool get fourDimensionTargetMet =>
      hasManualWorkout &&
      hasThreeColorMeal &&
      sleepTargetMet &&
      hydrationTargetMet;

  /// Whether this local day carried four or more distinct meal colors.
  bool get fourColorDay => dayColorCount >= 4;
}

/// Facts read from explicit manual local source rows.
final class MilestoneFacts {
  /// Creates milestone facts.
  MilestoneFacts({
    required this.manualWorkoutCount,
    required Set<String> coveredMuscleGroupIds,
    required List<MilestoneDayFacts> days,
  }) : coveredMuscleGroupIds = Set<String>.unmodifiable(coveredMuscleGroupIds),
       days = List<MilestoneDayFacts>.unmodifiable(days) {
    if (manualWorkoutCount < 0) {
      throw ArgumentError.value(
        manualWorkoutCount,
        'manualWorkoutCount',
        'must be non-negative',
      );
    }
  }

  /// Cumulative manual workout sessions (imported rows excluded).
  final int manualWorkoutCount;

  /// Canonical muscle groups covered by completed manual sets.
  final Set<String> coveredMuscleGroupIds;

  /// Per-local-date facts (one entry per date; duplicates are normalized by
  /// the evaluator).
  final List<MilestoneDayFacts> days;
}

/// Result of deterministic trigger evaluation.
final class MilestoneEvaluation {
  /// Creates an evaluation result.
  const MilestoneEvaluation(this.eligibleKeys);

  /// Eligible keys in deterministic catalogue order.
  final List<String> eligibleKeys;

  /// Whether [key] is eligible.
  bool isEligible(String key) => eligibleKeys.contains(key);
}

/// Evaluates every approved milestone condition deterministically.
///
/// Conditions:
/// - `seven_consecutive_four_dimension_targets`: a run of 7 consecutive local
///   dates with all four daily target facts true.
/// - `first_full_muscle_coverage`: all 24 canonical muscle groups covered.
/// - `hundred_cumulative_workouts`: at least 100 manual workouts.
/// - `fourteen_consecutive_sleep_targets`: a run of 14 consecutive local
///   dates with `sleepTargetMet`.
/// - `thirty_consecutive_days_with_four_or_more_colors`: a run of 30
///   consecutive local dates with `dayColorCount >= 4`.
MilestoneEvaluation evaluateMilestoneTriggers(MilestoneFacts facts) {
  final daysByDate = <LocalDate, MilestoneDayFacts>{};
  for (final day in facts.days) {
    daysByDate[day.localDate] = day;
  }
  final sortedDays = daysByDate.values.toList()
    ..sort((a, b) => a.localDate.compareTo(b.localDate));

  final eligible = <String>[];
  if (_hasConsecutiveRun(
    sortedDays
        .where((day) => day.fourDimensionTargetMet)
        .map((day) => day.localDate),
    7,
  )) {
    eligible.add(MilestoneKeys.sevenConsecutiveFourDimensionTargets);
  }
  if (MilestoneDefinitions.canonicalMuscleGroups.every(
    facts.coveredMuscleGroupIds.contains,
  )) {
    eligible.add(MilestoneKeys.firstFullMuscleCoverage);
  }
  if (facts.manualWorkoutCount >= 100) {
    eligible.add(MilestoneKeys.hundredCumulativeWorkouts);
  }
  if (_hasConsecutiveRun(
    sortedDays.where((day) => day.sleepTargetMet).map((day) => day.localDate),
    14,
  )) {
    eligible.add(MilestoneKeys.fourteenConsecutiveSleepTargets);
  }
  if (_hasConsecutiveRun(
    sortedDays.where((day) => day.fourColorDay).map((day) => day.localDate),
    30,
  )) {
    eligible.add(MilestoneKeys.thirtyConsecutiveDaysFourOrMoreColors);
  }
  return MilestoneEvaluation(List<String>.unmodifiable(eligible));
}

bool _hasConsecutiveRun(Iterable<LocalDate> dates, int requiredLength) {
  if (requiredLength <= 0) return false;
  final sorted = dates.toSet().toList()..sort();
  var runLength = 0;
  LocalDate? previous;
  for (final date in sorted) {
    if (previous != null && _nextLocalDate(previous) == date) {
      runLength++;
    } else {
      runLength = 1;
    }
    if (runLength >= requiredLength) return true;
    previous = date;
  }
  return false;
}

/// Civil local-date arithmetic on the UTC calendar (no DST length effects).
LocalDate _nextLocalDate(LocalDate date) {
  final shifted = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).add(const Duration(days: 1));
  return LocalDate(shifted.year, shifted.month, shifted.day);
}
