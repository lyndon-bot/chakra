import 'package:flutter/material.dart';

import '../../../data/repositories/exercise_how_to_repository.dart';
import '../../../theme/zen_tokens.dart';
import '../../visuals/visual_pass_assets.dart';
import '../workout_vocabulary.dart';
import 'workout_widgets.dart';

/// Production "How to complete" card with technique illustrations and steps.
///
/// Uses the approved local how-to data. The steps are English reference text;
/// illustration metadata and credit stay visible for both the baseline and the
/// F-036 3D-rendered pass set. No network, review-only imports, or new schema.
class ExerciseHowToCard extends StatefulWidget {
  /// Creates the card for one exercise.
  const ExerciseHowToCard({
    super.key,
    required this.exerciseId,
    required this.exerciseName,
    required this.vocabulary,
    required this.locale,
  });

  /// Canonical exercise ID.
  final String exerciseId;

  /// Localized display name used by base-movement notes.
  final String exerciseName;

  /// UI vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  @override
  State<ExerciseHowToCard> createState() => _ExerciseHowToCardState();
}

class _ExerciseHowToCardState extends State<ExerciseHowToCard> {
  late Future<ExerciseHowToGuide?> _guide;

  @override
  void initState() {
    super.initState();
    _guide = loadExerciseHowToGuide(widget.exerciseId);
  }

  @override
  void didUpdateWidget(covariant ExerciseHowToCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exerciseId != widget.exerciseId) {
      _guide = loadExerciseHowToGuide(widget.exerciseId);
    }
  }

  String _positionLabel(String raw) {
    switch (raw.trim().toLowerCase()) {
      case 'start':
        return widget.vocabulary.text(
          'workout.detail.position_start',
          widget.locale,
        );
      case 'peak':
        return widget.vocabulary.text(
          'workout.detail.position_peak',
          widget.locale,
        );
      case 'main':
      case 'position':
        return widget.vocabulary.text(
          'workout.detail.position_main',
          widget.locale,
        );
      case 'hold':
        return widget.vocabulary.text(
          'workout.detail.position_hold',
          widget.locale,
        );
      default:
        return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ExerciseHowToGuide?>(
      future: _guide,
      builder: (context, snapshot) {
        final guide = snapshot.data;
        if (snapshot.hasError || guide == null) {
          return const SizedBox.shrink();
        }
        final diagram = guide.diagram;
        if (guide.steps.isEmpty && diagram == null) {
          return const SizedBox.shrink();
        }
        final textTheme = Theme.of(context).textTheme;
        final vocab = widget.vocabulary;
        final locale = widget.locale;
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: WorkoutCard(
            key: const ValueKey('workout.detail.how_to'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.menu_book_outlined,
                      color: ZenColors.brand,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: WorkoutSectionTitle(
                        vocab.text('workout.detail.how_to', locale),
                      ),
                    ),
                    if (diagram != null)
                      WorkoutChip(
                        label: vocab.text(
                          diagram.isBaseMovement
                              ? 'workout.detail.base_movement'
                              : 'workout.detail.technique',
                          locale,
                        ),
                        icon: diagram.isBaseMovement
                            ? Icons.auto_awesome_outlined
                            : Icons.photo_library_outlined,
                      ),
                  ],
                ),
                if (diagram != null) ...[
                  const SizedBox(height: 10),
                  _DiagramImages(
                    images: diagram.images,
                    positionLabel: _positionLabel,
                    vocabulary: vocab,
                    locale: locale,
                  ),
                  if (diagram.isBaseMovement) ...[
                    const SizedBox(height: 8),
                    Text(
                      vocab
                          .text('workout.detail.base_movement_note', locale)
                          .replaceAll('{movement}', diagram.name)
                          .replaceAll('{exercise}', widget.exerciseName),
                      style: textTheme.bodySmall?.copyWith(
                        color: ZenColors.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                  const SizedBox(height: 2),
                  Text(
                    vocab.text(
                      kUse3dVisualPasses
                          ? 'workout.detail.illustration_credit_3d'
                          : 'workout.detail.illustration_credit_baseline',
                      locale,
                    ),
                    style: textTheme.labelSmall?.copyWith(
                      color: ZenColors.muted,
                    ),
                  ),
                ],
                if (guide.steps.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    vocab.text('workout.detail.step_flow', locale),
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < guide.steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: ZenColors.brandDeep,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${i + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                guide.steps[i],
                                style: textTheme.bodyMedium?.copyWith(
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Text(
                    vocab
                        .text('workout.detail.steps_source', locale)
                        .replaceAll(
                          '{source}',
                          guide.hasReviewAuthoredSteps
                              ? 'review-authored'
                              : 'free-exercise-db (Unlicense)',
                        ),
                    style: textTheme.bodySmall?.copyWith(
                      color: ZenColors.muted,
                      height: 1.35,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DiagramImages extends StatelessWidget {
  const _DiagramImages({
    required this.images,
    required this.positionLabel,
    required this.vocabulary,
    required this.locale,
  });

  final List<ExerciseHowToImage> images;
  final String Function(String) positionLabel;
  final WorkoutVocabulary vocabulary;
  final String locale;

  @override
  Widget build(BuildContext context) {
    if (images.length == 1) {
      return Center(
        child: SizedBox(
          width: 190,
          child: _DiagramFrame(
            image: images.single,
            positionLabel: positionLabel,
            vocabulary: vocabulary,
            locale: locale,
          ),
        ),
      );
    }
    return Row(
      children: [
        for (var i = 0; i < images.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _DiagramFrame(
              image: images[i],
              positionLabel: positionLabel,
              vocabulary: vocabulary,
              locale: locale,
            ),
          ),
        ],
      ],
    );
  }
}

class _DiagramFrame extends StatelessWidget {
  const _DiagramFrame({
    required this.image,
    required this.positionLabel,
    required this.vocabulary,
    required this.locale,
  });

  final ExerciseHowToImage image;
  final String Function(String) positionLabel;
  final WorkoutVocabulary vocabulary;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final label = positionLabel(image.label);
    return Semantics(
      image: true,
      label:
          '$label ${vocabulary.text('workout.detail.technique_illustration', locale)}',
      child: ExcludeSemantics(
        child: Column(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                color: ZenColors.surfaceWarm,
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Image.asset(
                    exerciseDiagramDisplayAsset(image.asset),
                    key: ValueKey('workout.detail.illustration.${image.label}'),
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label.toUpperCase(),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: ZenColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
