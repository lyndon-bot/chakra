/// Workout plan, block, and block-item contract.
///
/// Blocks are normalized (plan → blocks → items) and validate P1.11 §3.4:
/// straight blocks have exactly one item and no rounds; supersets/circuits have
/// two or more distinct exercises and positive rounds; target sets of each
/// non-straight position equal the block rounds. Exercise class remains a
/// property of the exercise, never of the block.
library;

import 'workout_types.dart';

/// Stable summary of a workout plan.
final class WorkoutPlanSummary {
  /// Creates a plan summary.
  const WorkoutPlanSummary({
    required this.id,
    required this.name,
    required this.dayOfWeek,
    required this.targetFrequencyPerWeek,
    required this.targetMuscleGroupIds,
    required this.notes,
    required this.active,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable local plan ID.
  final int id;

  /// Plan name.
  final String name;

  /// Optional day of week, 1–7.
  final int? dayOfWeek;

  /// Optional weekly target frequency.
  final int? targetFrequencyPerWeek;

  /// Canonical 24-group IDs targeted by the plan.
  final Set<String> targetMuscleGroupIds;

  /// Optional plan notes.
  final String? notes;

  /// Whether the plan is active.
  final bool active;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC last-update timestamp.
  final DateTime updatedAtUtc;
}

/// A full workout plan with ordered blocks.
final class WorkoutPlan {
  /// Creates a plan with blocks.
  const WorkoutPlan({required this.summary, required this.blocks});

  /// Plan-level fields.
  final WorkoutPlanSummary summary;

  /// Ordered blocks; each block contains ordered items.
  final List<WorkoutBlock> blocks;
}

/// A block inside a workout plan.
final class WorkoutBlock {
  /// Creates a workout block.
  const WorkoutBlock({
    required this.id,
    required this.type,
    required this.orderIndex,
    required this.rounds,
    required this.notes,
    required this.items,
  });

  /// Stable local block ID.
  final int id;

  /// Straight, superset, or circuit.
  final WorkoutBlockType type;

  /// Zero-based order within the plan.
  final int orderIndex;

  /// Required positive rounds for superset/circuit; `null` for straight.
  final int? rounds;

  /// Optional block notes.
  final String? notes;

  /// Ordered exercise positions in this block.
  final List<WorkoutBlockItem> items;
}

/// A target exercise position inside a block.
final class WorkoutBlockItem {
  /// Creates a block item.
  const WorkoutBlockItem({
    required this.id,
    required this.exerciseId,
    required this.equipmentSubtypeId,
    required this.orderIndex,
    required this.targetSets,
    required this.targetRepsMin,
    required this.targetRepsMax,
    required this.targetDurationSeconds,
    required this.targetLoad,
    required this.targetRpe,
    required this.restSeconds,
  });

  /// Stable local item ID.
  final int id;

  /// Canonical exercise ID (required).
  final String exerciseId;

  /// Optional canonical equipment-subtype variant for this position.
  final String? equipmentSubtypeId;

  /// Zero-based order within the block.
  final int orderIndex;

  /// Target sets, 1–20; equals rounds for superset/circuit positions.
  final int targetSets;

  /// Optional target reps minimum; present with [targetRepsMax].
  final int? targetRepsMin;

  /// Optional target reps maximum; at least [targetRepsMin].
  final int? targetRepsMax;

  /// Optional target duration in seconds; rep or duration is required.
  final int? targetDurationSeconds;

  /// Target load mode/value/unit.
  final WorkoutLoad targetLoad;

  /// Optional target RPE, 1–10 in 0.5 increments.
  final double? targetRpe;

  /// Optional rest seconds, non-negative.
  final int? restSeconds;
}

/// Input for a block position; list order defines persisted order.
final class WorkoutBlockItemDraft {
  /// Creates a block item draft.
  const WorkoutBlockItemDraft({
    required this.exerciseId,
    required this.equipmentSubtypeId,
    required this.targetSets,
    required this.targetRepsMin,
    required this.targetRepsMax,
    required this.targetDurationSeconds,
    required this.targetLoad,
    required this.targetRpe,
    required this.restSeconds,
  });

  /// Canonical exercise ID.
  final String exerciseId;

  /// Optional canonical equipment-subtype variant.
  final String? equipmentSubtypeId;

  /// Target sets, 1–20.
  final int targetSets;

  /// Optional target reps minimum.
  final int? targetRepsMin;

  /// Optional target reps maximum.
  final int? targetRepsMax;

  /// Optional target duration in seconds.
  final int? targetDurationSeconds;

  /// Target load.
  final WorkoutLoad targetLoad;

  /// Optional target RPE.
  final double? targetRpe;

  /// Optional rest seconds.
  final int? restSeconds;
}

/// Input for a plan block; list order defines persisted block order.
final class WorkoutBlockDraft {
  /// Creates a block draft.
  const WorkoutBlockDraft({
    required this.type,
    required this.rounds,
    required this.notes,
    required this.items,
  });

  /// Straight, superset, or circuit.
  final WorkoutBlockType type;

  /// Required positive rounds for superset/circuit; `null` for straight.
  final int? rounds;

  /// Optional block notes.
  final String? notes;

  /// Ordered positions; straight = 1, superset/circuit = 2+, no duplicates.
  final List<WorkoutBlockItemDraft> items;
}

/// Input for creating or replacing a whole workout plan atomically.
final class WorkoutPlanDraft {
  /// Creates a plan draft.
  const WorkoutPlanDraft({
    required this.name,
    required this.dayOfWeek,
    required this.targetFrequencyPerWeek,
    required this.targetMuscleGroupIds,
    required this.notes,
    required this.active,
    required this.blocks,
  });

  /// Plan name.
  final String name;

  /// Optional day of week, 1–7.
  final int? dayOfWeek;

  /// Optional weekly target frequency, non-negative.
  final int? targetFrequencyPerWeek;

  /// Canonical 24-group IDs targeted by the plan.
  final Set<String> targetMuscleGroupIds;

  /// Optional plan notes.
  final String? notes;

  /// Whether the plan is active.
  final bool active;

  /// Ordered blocks to persist.
  final List<WorkoutBlockDraft> blocks;
}

/// Workout plan repository (aggregate root: `workout_plans`).
///
/// A save replaces the plan's blocks/items atomically and validates P1.11 §3.4
/// block rules, canonical exercise/equipment references, target sets, load
/// combinations, and RPE. Deleting a plan keeps historical workout sessions
/// (their `planId` becomes null per the accepted FK). No block/item CRUD is
/// exposed separately because blocks/items belong to the plan aggregate.
abstract interface class WorkoutPlanRepository {
  /// Watches plan summaries, optionally only active plans.
  Stream<List<WorkoutPlanSummary>> watchPlans({bool? activeOnly});

  /// Watches one full plan with blocks/items.
  Stream<WorkoutPlan?> watchPlan(int planId);

  /// Reads one full plan with blocks/items.
  Future<WorkoutPlan?> readPlan(int planId);

  /// Creates a plan when [planId] is null, or replaces it when provided.
  ///
  /// Returns the plan ID. Rejects invalid block/shape/exercise combinations.
  Future<int> savePlan(WorkoutPlanDraft draft, {int? planId});

  /// Deletes a plan and its blocks/items; historical sessions are retained.
  Future<void> deletePlan(int planId);
}
