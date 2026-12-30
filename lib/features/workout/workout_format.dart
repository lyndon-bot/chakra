/// Display-only formatting for entered workout values.
///
/// Formats exact stored target/actual values with their units; it never
/// converts units, derives volume, calories, rewards, or analytics metrics.
library;

import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_plan_repository.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import 'workout_vocabulary.dart';

/// Formats a double without unnecessary trailing `.0`.
String formatWorkoutNumber(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toString();
}

/// Formats a training load exactly with its unit/mode label.
String formatWorkoutLoad(
  WorkoutLoad load,
  WorkoutVocabulary vocabulary,
  String locale,
) {
  final modeLabel = vocabulary.loadModeLabel(load.mode, locale);
  if (load.isNumeric) {
    final unit = load.unit == WeightUnit.lb ? 'lb' : 'kg';
    return '${formatWorkoutNumber(load.value!)} $unit · $modeLabel';
  }
  return modeLabel;
}

/// Formats a plan target item for display.
String formatWorkoutTarget(
  WorkoutBlockItem item,
  WorkoutVocabulary vocabulary,
  String locale,
) {
  final parts = <String>[
    '${item.targetSets} ${vocabulary.text('workout.session.sets_short', locale)}',
  ];
  if (item.targetRepsMin != null && item.targetRepsMax != null) {
    final reps = item.targetRepsMin == item.targetRepsMax
        ? '${item.targetRepsMin}'
        : '${item.targetRepsMin}–${item.targetRepsMax}';
    parts.add('$reps ${vocabulary.text('workout.session.reps_short', locale)}');
  }
  if (item.targetDurationSeconds != null) {
    parts.add(
      '${item.targetDurationSeconds} '
      '${vocabulary.text('workout.session.seconds_short', locale)}',
    );
  }
  if (item.targetLoad.mode != LoadMode.none) {
    parts.add(formatWorkoutLoad(item.targetLoad, vocabulary, locale));
  }
  if (item.targetRpe != null) {
    parts.add('RPE ${formatWorkoutNumber(item.targetRpe!)}');
  }
  if (item.restSeconds != null) {
    parts.add(
      '${vocabulary.text('workout.session.rest_short', locale)} '
      '${item.restSeconds} '
      '${vocabulary.text('workout.session.seconds_short', locale)}',
    );
  }
  return parts.join(' · ');
}

/// Formats a logged set for display.
String formatWorkoutSet(
  WorkoutSet set,
  WorkoutVocabulary vocabulary,
  String locale,
) {
  final parts = <String>[];
  if (set.reps != null) {
    parts.add(
      '${set.reps} ${vocabulary.text('workout.session.reps_short', locale)}',
    );
  }
  if (set.durationSeconds != null) {
    parts.add(
      '${set.durationSeconds} '
      '${vocabulary.text('workout.session.seconds_short', locale)}',
    );
  }
  parts.add(formatWorkoutLoad(set.load, vocabulary, locale));
  if (set.rpe != null) {
    parts.add('RPE ${formatWorkoutNumber(set.rpe!)}');
  }
  return parts.join(' · ');
}
