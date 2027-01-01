/// Previous-performance form assist for the set editor (F-025).
///
/// This is a read-only, local form aid. It never writes data, never invents a
/// previous value, and labels imported rows honestly. It is not an analytics
/// metric family and does not change any repository record.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/repository_types.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../data/repositories/workout_types.dart';
import '../../theme/zen_tokens.dart';
import 'widgets/workout_widgets.dart';
import 'workout_format.dart';
import 'workout_vocabulary.dart';
import '../../theme/zen_buttons.dart';

/// Formats a previous completed set for the compact "Last time" card.
///
/// The summary consists of the captured local date, reps and/or duration,
/// load mode/value/unit, optional RPE, and the recorded origin. Imported rows
/// are labelled via the existing `workout.origin.*` vocabulary keys.
String formatPreviousPerformance(
  WorkoutSet set,
  WorkoutVocabulary vocabulary,
  String locale,
) {
  final parts = <String>[set.localDate.iso8601];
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
  final load = set.load;
  if (load.isNumeric) {
    final unit = load.unit == WeightUnit.lb ? 'lb' : 'kg';
    final value = '${formatWorkoutNumber(load.value!)} $unit';
    parts.add(
      load.mode == LoadMode.external
          ? value
          : '${vocabulary.loadModeLabel(load.mode, locale)} $value',
    );
  } else {
    parts.add(vocabulary.loadModeLabel(load.mode, locale));
  }
  if (set.rpe != null) {
    parts.add('RPE ${formatWorkoutNumber(set.rpe!)}');
  }
  parts.add(vocabulary.originLabel(set.origin, locale));
  return parts.join(' · ');
}

/// Compact card showing the previous completed set and an explicit apply action.
class PreviousPerformanceCard extends StatelessWidget {
  /// Creates the previous-performance card.
  const PreviousPerformanceCard({
    super.key,
    required this.previousSet,
    required this.vocabulary,
    required this.locale,
    required this.onApply,
  });

  /// Previous completed set to describe.
  final WorkoutSet previousSet;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Called when the user explicitly asks to apply the last values.
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final summary = formatPreviousPerformance(previousSet, vocabulary, locale);
    return Semantics(
      container: true,
      child: WorkoutCard(
        key: const ValueKey('workout.set.previous_card'),
        padding: const EdgeInsets.all(12),
        color: ZenColors.surfaceSoft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                vocabulary.text('workout.set.previous_title', locale),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: ZenColors.brandDeep,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              summary,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: ZenColors.ink),
            ),
            const SizedBox(height: 4),
            ZenTextButton(
              key: const ValueKey('workout.set.apply_last'),
              onPressed: onApply,
              child: Text(
                vocabulary.text('workout.set.previous_apply', locale),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
