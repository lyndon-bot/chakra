/// Quick Workout Planner value types and pure progress helpers (F-026).
///
/// A quick plan is intentionally in-memory only: it is never written to
/// `workout_plans`, blocks, or block items, and target guidance is not stored
/// on a finished session. Only normal sessions/sets persist.
library;

import '../../data/repositories/workout_session_repository.dart';

/// In-memory target guidance for one exercise in a quick workout.
///
/// Targets are fixed once the session starts; they are not persisted and are
/// lost when the session is finished or discarded. Values outside the approved
/// ranges are rejected by the assertions and never produced by the planner UI.
final class QuickExerciseTarget {
  /// Creates a quick target.
  const QuickExerciseTarget({
    required this.exerciseId,
    this.targetSets = defaultTargetSets,
    this.targetReps,
  }) : assert(targetSets >= minTargetSets && targetSets <= maxTargetSets),
       assert(
         targetReps == null ||
             (targetReps >= minTargetReps && targetReps <= maxTargetReps),
       );

  /// Default target-set count used by the planner.
  static const int defaultTargetSets = 3;

  /// Minimum target-set count.
  static const int minTargetSets = 1;

  /// Maximum target-set count.
  static const int maxTargetSets = 10;

  /// Minimum optional target repetitions.
  static const int minTargetReps = 1;

  /// Maximum optional target repetitions.
  static const int maxTargetReps = 50;

  /// Canonical approved exercise ID.
  final String exerciseId;

  /// Planned number of sets, 1–10.
  final int targetSets;

  /// Optional target repetitions, 1–50; null when no rep target was chosen.
  final int? targetReps;

  /// Returns a copy with the selected target values replaced.
  QuickExerciseTarget copyWith({
    int? targetSets,
    int? targetReps,
    bool clearTargetReps = false,
  }) {
    return QuickExerciseTarget(
      exerciseId: exerciseId,
      targetSets: targetSets ?? this.targetSets,
      targetReps: clearTargetReps ? null : (targetReps ?? this.targetReps),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuickExerciseTarget &&
          other.exerciseId == exerciseId &&
          other.targetSets == targetSets &&
          other.targetReps == targetReps;

  @override
  int get hashCode => Object.hash(exerciseId, targetSets, targetReps);

  @override
  String toString() =>
      'QuickExerciseTarget($exerciseId, sets: $targetSets, reps: $targetReps)';
}

/// Number of exercises in a quick plan.
int quickPlanExerciseCount(Iterable<QuickExerciseTarget> targets) =>
    targets.length;

/// Total target sets across a quick plan.
int quickPlanTargetSetCount(Iterable<QuickExerciseTarget> targets) {
  var total = 0;
  for (final target in targets) {
    total += target.targetSets;
  }
  return total;
}

/// Completed-set count for every exercise in [sets].
///
/// Only completed sets (`completedAtUtc != null`) are counted; no synthetic
/// completion markers are added anywhere.
Map<String, int> quickCompletedSetsByExercise(Iterable<WorkoutSet> sets) {
  final counts = <String, int>{};
  for (final set in sets) {
    if (!set.isCompleted) continue;
    counts[set.exerciseId] = (counts[set.exerciseId] ?? 0) + 1;
  }
  return counts;
}

/// Completed-set count for one exercise.
int quickCompletedSetsFor(Iterable<WorkoutSet> sets, String exerciseId) =>
    quickCompletedSetsByExercise(sets)[exerciseId] ?? 0;

/// Next zero-based set index for an ad-hoc set of [exerciseId].
///
/// Uses the highest logged set index for that exercise within the session and
/// returns it plus one; an exercise with no logged sets starts at zero.
int quickNextSetIndex(Iterable<WorkoutSet> sets, String exerciseId) {
  var maximum = -1;
  for (final set in sets) {
    if (set.exerciseId != exerciseId) continue;
    if (set.setIndex > maximum) maximum = set.setIndex;
  }
  return maximum + 1;
}

/// Current progress for one quick-plan exercise.
final class QuickExerciseStatus {
  /// Creates a status snapshot.
  const QuickExerciseStatus({
    required this.target,
    required this.completedSets,
  });

  /// The fixed target guidance.
  final QuickExerciseTarget target;

  /// Completed sets logged for the exercise in this session.
  final int completedSets;

  /// Whether the completed-set count reached the target.
  bool get targetMet => completedSets >= target.targetSets;

  /// Completed sets still needed, never negative.
  int get remainingSets {
    final remaining = target.targetSets - completedSets;
    return remaining < 0 ? 0 : remaining;
  }
}

/// Progress snapshots in target order for [targets].
List<QuickExerciseStatus> quickExerciseStatuses(
  Iterable<QuickExerciseTarget> targets,
  Iterable<WorkoutSet> sets,
) {
  final counts = quickCompletedSetsByExercise(sets);
  return [
    for (final target in targets)
      QuickExerciseStatus(
        target: target,
        completedSets: counts[target.exerciseId] ?? 0,
      ),
  ];
}
