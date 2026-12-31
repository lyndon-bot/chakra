/// Shared structure, class, and canonical-muscle widgets for workout blocks.
///
/// Supersets and circuits get an explicit bracket/loop connector plus their
/// localized block-format label (DESIGN.md §5.3). Straight sets keep ordered
/// rows without a group bracket. The accent color is decorative; the visible
/// label and chip icon carry the meaning. Exercise class remains an exercise
/// badge and is never encoded as a block type.
library;

import 'package:flutter/material.dart';

import '../../../data/repositories/exercise_library_repository.dart';
import '../../../data/repositories/exercise_taxonomy_repository.dart';
import '../../../data/repositories/workout_types.dart';
import '../../../theme/zen_tokens.dart';
import '../workout_vocabulary.dart';
import 'workout_widgets.dart';

/// Draws the connector bracket for a superset or circuit group.
class WorkoutBlockFrame extends StatelessWidget {
  /// Wraps [child] with the connector cue for [blockType].
  const WorkoutBlockFrame({
    super.key,
    required this.blockType,
    required this.child,
  });

  /// Block structure; exercise class is never passed here.
  final WorkoutBlockType blockType;

  /// Positions belonging to the block.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (blockType == WorkoutBlockType.straight) return child;
    final color = blockType == WorkoutBlockType.superset
        ? ZenColors.brand
        : ZenColors.gold;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: 14,
              child: CustomPaint(
                painter: _BlockBracketPainter(
                  color: color,
                  rounded: blockType == WorkoutBlockType.circuit,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _BlockBracketPainter extends CustomPainter {
  const _BlockBracketPainter({required this.color, required this.rounded});

  final Color color;
  final bool rounded;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final left = 3.0;
    final right = size.width;
    final top = 2.0;
    final bottom = size.height - 2.0;
    final radius = rounded ? 9.0 : 4.0;
    final path = Path()
      ..moveTo(right, top)
      ..lineTo(left + radius, top)
      ..quadraticBezierTo(left, top, left, top + radius)
      ..lineTo(left, bottom - radius)
      ..quadraticBezierTo(left, bottom, left + radius, bottom)
      ..lineTo(right, bottom);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BlockBracketPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.rounded != rounded;
  }
}

/// Canonical P1.12 target/supporting muscle-group chips for an exercise.
class WorkoutMuscleGroupChips extends StatelessWidget {
  /// Creates muscle-group chips from an already loaded exercise summary.
  const WorkoutMuscleGroupChips({
    super.key,
    required this.summary,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
  });

  /// Exercise summary carrying canonical group IDs.
  final ExerciseSummary summary;

  /// Canonical taxonomy catalog for display labels/order.
  final TaxonomyCatalog catalog;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  @override
  Widget build(BuildContext context) {
    final targetGroups = [
      for (final group in catalog.muscleGroups)
        if (summary.targetMuscleGroupIds.contains(group.id)) group,
    ];
    final supportingGroups = [
      for (final group in catalog.muscleGroups)
        if (summary.supportingMuscleGroupIds.contains(group.id)) group,
    ];
    if (targetGroups.isEmpty && supportingGroups.isEmpty) {
      return const SizedBox.shrink();
    }
    final labelStyle = Theme.of(
      context,
    ).textTheme.labelSmall?.copyWith(color: ZenColors.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (targetGroups.isNotEmpty) ...[
          Text(
            vocabulary.text('workout.detail.target_groups', locale),
            style: labelStyle,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final group in targetGroups)
                WorkoutChip(
                  label: group.displayName.text,
                  icon: Icons.adjust_rounded,
                ),
            ],
          ),
        ],
        if (supportingGroups.isNotEmpty) ...[
          if (targetGroups.isNotEmpty) const SizedBox(height: 6),
          Text(
            vocabulary.text('workout.detail.supporting_groups', locale),
            style: labelStyle,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final group in supportingGroups)
                WorkoutChip(
                  label: group.displayName.text,
                  icon: Icons.add_circle_outline,
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Loads an exercise name/class/canonical muscle chips for planned positions.
class WorkoutExerciseMeta extends StatefulWidget {
  /// Creates a metadata label for [exerciseId].
  const WorkoutExerciseMeta({
    super.key,
    required this.library,
    required this.exerciseId,
    required this.catalog,
    required this.vocabulary,
    required this.locale,
    this.nameStyle,
  });

  /// Exercise library read repository.
  final ExerciseLibraryRepository library;

  /// Canonical exercise ID.
  final String exerciseId;

  /// Canonical taxonomy catalog.
  final TaxonomyCatalog catalog;

  /// Label vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  /// Optional name text style.
  final TextStyle? nameStyle;

  @override
  State<WorkoutExerciseMeta> createState() => _WorkoutExerciseMetaState();
}

class _WorkoutExerciseMetaState extends State<WorkoutExerciseMeta> {
  late Future<ExerciseSummary?> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant WorkoutExerciseMeta oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciseId != widget.exerciseId ||
        oldWidget.locale != widget.locale ||
        oldWidget.library != widget.library) {
      _future = _load();
    }
  }

  Future<ExerciseSummary?> _load() async {
    final detail = await widget.library.readExercise(
      widget.exerciseId,
      locale: widget.locale,
    );
    return detail?.summary;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ExerciseSummary?>(
      future: _future,
      builder: (context, snapshot) {
        final summary = snapshot.data;
        if (summary == null) {
          return Text(
            widget.exerciseId,
            style: widget.nameStyle,
            overflow: TextOverflow.ellipsis,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              summary.name.text,
              style: widget.nameStyle,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ExerciseClassBadge(
                  exerciseClass: summary.exerciseClass,
                  vocabulary: widget.vocabulary,
                  locale: widget.locale,
                ),
              ],
            ),
            const SizedBox(height: 6),
            WorkoutMuscleGroupChips(
              summary: summary,
              catalog: widget.catalog,
              vocabulary: widget.vocabulary,
              locale: widget.locale,
            ),
          ],
        );
      },
    );
  }
}
