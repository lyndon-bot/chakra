/// Pure validation for workout plans, sessions, and completed sets.
///
/// These rules implement the P1.5 workout contracts and P1.11 §3.4 block
/// validation without database or widget dependencies. Exercise IDs, muscle
/// group IDs, and equipment variants come from the approved reference index;
/// no IDs or formulas are invented here.
library;

import '../../data/repositories/repositories.dart';

/// Canonical references needed to validate plan drafts.
final class WorkoutReferenceIndex {
  /// Creates the reference index from approved catalog data.
  const WorkoutReferenceIndex({
    required this.muscleGroupIds,
    required this.exerciseEquipmentSubtypes,
  });

  /// Canonical 24 muscle-group IDs.
  final Set<String> muscleGroupIds;

  /// Approved exercise IDs mapped to their allowed equipment subtype IDs.
  final Map<String, Set<String>> exerciseEquipmentSubtypes;

  /// Whether [exerciseId] is a canonical approved exercise.
  bool hasExercise(String exerciseId) =>
      exerciseEquipmentSubtypes.containsKey(exerciseId);
}

/// Validates a full plan draft against the approved canonical reference index.
void validateWorkoutPlanDraft(
  WorkoutPlanDraft draft,
  WorkoutReferenceIndex reference,
) {
  if (draft.name.trim().isEmpty) {
    throw const RepositoryInvariantException(
      'plan_name_required',
      'A plan needs a non-empty name.',
    );
  }
  final day = draft.dayOfWeek;
  if (day != null && (day < 1 || day > 7)) {
    throw const RepositoryInvariantException(
      'plan_day_of_week_invalid',
      'Day of week must be 1–7 when present.',
    );
  }
  final frequency = draft.targetFrequencyPerWeek;
  if (frequency != null && frequency < 0) {
    throw const RepositoryInvariantException(
      'plan_frequency_invalid',
      'Target frequency must be non-negative when present.',
    );
  }
  for (final groupId in draft.targetMuscleGroupIds) {
    if (!reference.muscleGroupIds.contains(groupId)) {
      throw RepositoryInvariantException(
        'plan_target_group_unknown',
        'Unknown canonical muscle group $groupId.',
      );
    }
  }

  for (var blockIndex = 0; blockIndex < draft.blocks.length; blockIndex++) {
    final block = draft.blocks[blockIndex];
    final label = 'Block ${blockIndex + 1}';
    switch (block.type) {
      case WorkoutBlockType.straight:
        if (block.rounds != null) {
          throw RepositoryInvariantException(
            'block_straight_rounds_not_allowed',
            '$label is a straight block and must not carry rounds.',
          );
        }
        if (block.items.length != 1) {
          throw RepositoryInvariantException(
            'block_straight_item_count_invalid',
            '$label is a straight block and needs exactly one exercise.',
          );
        }
      case WorkoutBlockType.superset:
      case WorkoutBlockType.circuit:
        final rounds = block.rounds;
        if (rounds == null || rounds < 1) {
          throw RepositoryInvariantException(
            'block_rounds_required',
            '$label needs positive rounds.',
          );
        }
        if (block.items.length < 2) {
          throw RepositoryInvariantException(
            'block_multiple_items_required',
            '$label needs two or more exercises.',
          );
        }
        final exerciseIds = <String>{};
        for (final item in block.items) {
          if (!exerciseIds.add(item.exerciseId)) {
            throw RepositoryInvariantException(
              'block_duplicate_exercise',
              '$label repeats exercise ${item.exerciseId}.',
            );
          }
        }
    }

    for (var itemIndex = 0; itemIndex < block.items.length; itemIndex++) {
      final item = block.items[itemIndex];
      final itemLabel = '$label position ${itemIndex + 1}';
      if (!reference.hasExercise(item.exerciseId)) {
        throw RepositoryInvariantException(
          'plan_exercise_unknown',
          '$itemLabel references non-canonical exercise ${item.exerciseId}.',
        );
      }
      final subtypeId = item.equipmentSubtypeId;
      if (subtypeId != null) {
        final subtypes = reference.exerciseEquipmentSubtypes[item.exerciseId];
        if (subtypes == null || !subtypes.contains(subtypeId)) {
          throw RepositoryInvariantException(
            'plan_equipment_variant_invalid',
            '$itemLabel equipment $subtypeId is not a variant of '
                '${item.exerciseId}.',
          );
        }
      }
      if (item.targetSets < 1 || item.targetSets > 20) {
        throw RepositoryInvariantException(
          'plan_target_sets_invalid',
          '$itemLabel target sets must be 1–20.',
        );
      }
      if (block.type != WorkoutBlockType.straight &&
          item.targetSets != block.rounds) {
        throw RepositoryInvariantException(
          'plan_target_sets_rounds_mismatch',
          '$itemLabel target sets must equal the block rounds.',
        );
      }
      final repsMin = item.targetRepsMin;
      final repsMax = item.targetRepsMax;
      if ((repsMin == null) != (repsMax == null)) {
        throw RepositoryInvariantException(
          'plan_reps_range_incomplete',
          '$itemLabel needs both reps minimum and maximum or neither.',
        );
      }
      if (repsMin != null && repsMax != null) {
        if (repsMin < 0 || repsMax < repsMin) {
          throw RepositoryInvariantException(
            'plan_reps_range_invalid',
            '$itemLabel reps range must be non-negative with min <= max.',
          );
        }
      }
      final duration = item.targetDurationSeconds;
      if (duration != null && duration <= 0) {
        throw RepositoryInvariantException(
          'plan_duration_invalid',
          '$itemLabel target duration must be positive when present.',
        );
      }
      if (repsMin == null && duration == null) {
        throw RepositoryInvariantException(
          'plan_target_required',
          '$itemLabel needs target reps or target duration.',
        );
      }
      final rest = item.restSeconds;
      if (rest != null && rest < 0) {
        throw RepositoryInvariantException(
          'plan_rest_invalid',
          '$itemLabel rest must be non-negative.',
        );
      }
      _validateLoad(item.targetLoad, 'plan_load_invalid', itemLabel);
      validateWorkoutRpe(
        item.targetRpe,
        code: 'plan_rpe_invalid',
        label: '$itemLabel target RPE',
      );
    }
  }
}

/// Validates a session draft (kind/duration/effort/RPE/local-date shape).
void validateWorkoutSessionDraft(WorkoutSessionDraft draft) {
  final duration = draft.durationMin;
  if (duration != null && duration < 0) {
    throw const RepositoryInvariantException(
      'session_duration_invalid',
      'Session duration must be non-negative when present.',
    );
  }
  validateWorkoutRpe(
    draft.rpe,
    code: 'session_rpe_invalid',
    label: 'Session RPE',
  );
}

/// Validates a set draft's own fields (reps/duration/load/RPE/indexes).
void validateWorkoutSetDraft(WorkoutSetDraft draft) {
  if (draft.exerciseId.trim().isEmpty) {
    throw const RepositoryInvariantException(
      'set_exercise_required',
      'Every set needs a canonical exercise ID.',
    );
  }
  if (draft.workoutLogId <= 0) {
    throw const RepositoryInvariantException(
      'set_session_required',
      'A set must belong to a persisted session.',
    );
  }
  if (draft.blockItemId != null && draft.blockItemId! <= 0) {
    throw const RepositoryInvariantException(
      'set_block_item_invalid',
      'Block item ID must be positive when present.',
    );
  }
  if (draft.setIndex < 0) {
    throw const RepositoryInvariantException(
      'set_index_invalid',
      'Set index must be non-negative.',
    );
  }
  final roundIndex = draft.roundIndex;
  if (roundIndex != null && roundIndex < 0) {
    throw const RepositoryInvariantException(
      'set_round_index_invalid',
      'Round index must be non-negative when present.',
    );
  }
  final reps = draft.reps;
  if (reps != null && reps < 0) {
    throw const RepositoryInvariantException(
      'set_reps_invalid',
      'Reps must be non-negative when present.',
    );
  }
  final duration = draft.durationSeconds;
  if (duration != null && duration < 0) {
    throw const RepositoryInvariantException(
      'set_duration_invalid',
      'Set duration must be non-negative when present.',
    );
  }
  if (reps == null && duration == null) {
    throw const RepositoryInvariantException(
      'set_metric_required',
      'A set needs reps or duration.',
    );
  }
  final timingActiveMs = draft.timingActiveMs;
  if (timingActiveMs != null && timingActiveMs < 0) {
    throw const RepositoryInvariantException(
      'set_timing_invalid',
      'Active set timing must be non-negative when present.',
    );
  }
  if (timingActiveMs != null && draft.completedAtUtc == null) {
    throw const RepositoryInvariantException(
      'set_timing_requires_completion',
      'Set timing is persisted only for completed sets.',
    );
  }
  for (final rep in draft.repTimings) {
    if (rep.repIndex < 0 || rep.activeMs < 0) {
      throw const RepositoryInvariantException(
        'set_rep_timing_invalid',
        'Rep timing index and active milliseconds must be non-negative.',
      );
    }
  }
  if (draft.repTimings.isNotEmpty && draft.completedAtUtc == null) {
    throw const RepositoryInvariantException(
      'set_rep_timing_requires_completion',
      'Rep timing rows are persisted only for completed sets.',
    );
  }
  if (draft.repTimings.isNotEmpty && timingActiveMs == null) {
    throw const RepositoryInvariantException(
      'set_rep_timing_requires_timing',
      'Rep timing rows require active set timing.',
    );
  }
  final repIndexes = <int>{};
  for (final rep in draft.repTimings) {
    if (!repIndexes.add(rep.repIndex)) {
      throw const RepositoryInvariantException(
        'set_rep_timing_duplicate',
        'Each rep timing needs a unique rep index.',
      );
    }
  }
  _validateLoad(draft.load, 'set_load_invalid', 'Set');
  validateWorkoutRpe(draft.rpe, code: 'set_rpe_invalid', label: 'Set RPE');
}

/// Validates an optional RPE value: 1–10 in 0.5 increments.
void validateWorkoutRpe(
  double? rpe, {
  required String code,
  required String label,
}) {
  if (rpe == null) return;
  if (!rpe.isFinite || rpe < 1 || rpe > 10) {
    throw RepositoryInvariantException(
      code,
      '$label must be between 1 and 10.',
    );
  }
  final doubled = rpe * 2;
  if ((doubled - doubled.roundToDouble()).abs() > 1e-9) {
    throw RepositoryInvariantException(code, '$label must use 0.5 increments.');
  }
}

/// Validates a training-load mode/value/unit combination.
void validateWorkoutLoad(WorkoutLoad load, {String code = 'load_invalid'}) {
  _validateLoad(load, code, 'Load');
}

void _validateLoad(WorkoutLoad load, String code, String label) {
  if (load.isNumeric) {
    final value = load.value;
    if (value == null || !value.isFinite || value < 0 || load.unit == null) {
      throw RepositoryInvariantException(
        code,
        '$label needs a finite non-negative value and kg/lb unit.',
      );
    }
    return;
  }
  if (load.value != null || load.unit != null) {
    throw RepositoryInvariantException(
      code,
      '$label mode ${load.mode.name} must not carry a numeric value or unit.',
    );
  }
}
