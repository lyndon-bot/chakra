/// Session-side "Quick list" card for F-026.
///
/// Shows fixed in-memory exercise targets, completed/target set progress
/// derived from the session's completed sets (matching `exerciseId`), a
/// target-met check/text, and one fixed-exercise "Add set" action per row.
/// Nothing here creates plan rows or persists target guidance.
library;

import 'package:flutter/material.dart';

import '../../data/repositories/exercise_library_repository.dart';
import '../../data/repositories/workout_session_repository.dart';
import '../../theme/zen_tokens.dart';
import 'quick_workout.dart';
import 'quick_workout_copy.dart';
import 'widgets/workout_widgets.dart';
import 'workout_vocabulary.dart';
import '../../theme/zen_buttons.dart';

/// Card listing the fixed quick-plan targets and live completed-set progress.
class QuickWorkoutListCard extends StatelessWidget {
  /// Creates the quick list card.
  const QuickWorkoutListCard({
    super.key,
    required this.targets,
    required this.sets,
    required this.library,
    required this.vocabulary,
    required this.locale,
    required this.onAddSet,
  });

  /// Fixed quick-plan targets.
  final List<QuickExerciseTarget> targets;

  /// Current session sets.
  final List<WorkoutSet> sets;

  /// Exercise library for localized names.
  final ExerciseLibraryRepository library;

  /// Shared workout labels.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Opens the set editor for this quick target's exercise.
  final ValueChanged<QuickExerciseTarget> onAddSet;

  @override
  Widget build(BuildContext context) {
    final statuses = quickExerciseStatuses(targets, sets);
    final textTheme = Theme.of(context).textTheme;
    return WorkoutCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WorkoutSectionTitle(quickWorkoutText('quick.list.title', locale)),
          const SizedBox(height: 4),
          Text(
            quickWorkoutText('quick.list.guidance', locale),
            style: textTheme.bodySmall?.copyWith(
              color: ZenColors.muted,
              height: 1.35,
            ),
          ),
          for (var index = 0; index < statuses.length; index++) ...[
            if (index == 0)
              const SizedBox(height: 10)
            else
              const Divider(height: 20, color: ZenColors.line),
            _QuickExerciseRow(
              status: statuses[index],
              library: library,
              vocabulary: vocabulary,
              locale: locale,
              onAddSet: () => onAddSet(statuses[index].target),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickExerciseRow extends StatefulWidget {
  const _QuickExerciseRow({
    required this.status,
    required this.library,
    required this.vocabulary,
    required this.locale,
    required this.onAddSet,
  });

  final QuickExerciseStatus status;
  final ExerciseLibraryRepository library;
  final WorkoutVocabulary vocabulary;
  final String locale;
  final VoidCallback onAddSet;

  @override
  State<_QuickExerciseRow> createState() => _QuickExerciseRowState();
}

class _QuickExerciseRowState extends State<_QuickExerciseRow> {
  late Future<ExerciseSummary?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant _QuickExerciseRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.library != widget.library ||
        oldWidget.locale != widget.locale ||
        oldWidget.status.target.exerciseId != widget.status.target.exerciseId) {
      _future = _load();
    }
  }

  Future<ExerciseSummary?> _load() async {
    final detail = await widget.library.readExercise(
      widget.status.target.exerciseId,
      locale: widget.locale,
    );
    return detail?.summary;
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.status;
    final target = status.target;
    final vocab = widget.vocabulary;
    final locale = widget.locale;
    final textTheme = Theme.of(context).textTheme;
    final setsShort = vocab.text('workout.session.sets_short', locale);
    final repsShort = vocab.text('workout.session.reps_short', locale);
    final targetValue = target.targetReps == null
        ? '${target.targetSets} $setsShort'
        : '${target.targetSets} $setsShort × ${target.targetReps} $repsShort';
    final targetLine = quickWorkoutText(
      'quick.list.target',
      locale,
    ).replaceAll('{target}', targetValue);
    final progressLine = quickWorkoutText('quick.list.progress', locale)
        .replaceAll('{completed}', '${status.completedSets}')
        .replaceAll('{target}', '${target.targetSets}');
    return FutureBuilder<ExerciseSummary?>(
      future: _future,
      builder: (context, snapshot) {
        final name = snapshot.data?.name.text ?? target.exerciseId;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    name,
                    key: ValueKey('workout.quick.name.${target.exerciseId}'),
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (status.targetMet) ...[
                  const SizedBox(width: 8),
                  Semantics(
                    child: WorkoutChip(
                      key: ValueKey('workout.quick.met.${target.exerciseId}'),
                      label: quickWorkoutText('quick.list.target_met', locale),
                      icon: Icons.check_circle_outline,
                      background: ZenColors.success.withValues(alpha: 0.12),
                      foreground: ZenColors.success,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            Text(
              targetLine,
              style: textTheme.bodySmall?.copyWith(color: ZenColors.muted),
            ),
            const SizedBox(height: 2),
            Text(
              progressLine,
              key: ValueKey('workout.quick.progress.${target.exerciseId}'),
              style: textTheme.bodyMedium?.copyWith(
                color: status.targetMet ? ZenColors.success : ZenColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ZenOutlinedButton.icon(
                key: ValueKey('workout.quick.add_set.${target.exerciseId}'),
                onPressed: widget.onAddSet,
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                icon: const Icon(Icons.add),
                label: Text(vocab.text('workout.session.add_set', locale)),
              ),
            ),
          ],
        );
      },
    );
  }
}
