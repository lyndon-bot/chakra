/// Exercise video card shown on the exercise detail page.
///
/// The card opens YouTube externally. The app itself remains offline and does
/// not add an INTERNET permission; only the URL/search query is handed to the
/// user's browser or YouTube app.
library;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/repositories/exercise_video_links.dart';
import '../../../theme/zen_tokens.dart';
import 'workout_widgets.dart';
import '../workout_vocabulary.dart';
import '../../../theme/zen_buttons.dart';

/// Card with a verified direct video or a YouTube search fallback.
class ExerciseVideoCard extends StatefulWidget {
  /// Creates the video card.
  const ExerciseVideoCard({
    super.key,
    required this.exerciseId,
    required this.exerciseName,
    required this.vocabulary,
    required this.locale,
  });

  /// Canonical exercise ID.
  final String exerciseId;

  /// Localized exercise display name.
  final String exerciseName;

  /// UI vocabulary.
  final WorkoutVocabulary vocabulary;

  /// Requested locale.
  final String locale;

  @override
  State<ExerciseVideoCard> createState() => _ExerciseVideoCardState();
}

class _ExerciseVideoCardState extends State<ExerciseVideoCard> {
  late final Future<ExerciseVideoLinks> _links;

  @override
  void initState() {
    super.initState();
    _links = ExerciseVideoLinks.load();
  }

  Future<void> _open(ExerciseVideoLinks links) async {
    final uri = links.uriFor(
      exerciseId: widget.exerciseId,
      exerciseName: widget.exerciseName,
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.vocabulary.text(
              'workout.detail.video_failed',
              widget.locale,
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return FutureBuilder<ExerciseVideoLinks>(
      future: _links,
      builder: (context, snapshot) {
        final links = snapshot.data;
        if (links == null) return const SizedBox.shrink();
        final direct = links.directFor(widget.exerciseId);
        final title = direct == null
            ? widget.vocabulary.text(
                'workout.detail.video_search_title',
                widget.locale,
              )
            : widget.vocabulary.text(
                'workout.detail.video_title',
                widget.locale,
              );
        final body = direct == null
            ? widget.vocabulary.text(
                'workout.detail.video_search_body',
                widget.locale,
              )
            : '${direct.title}\n${direct.channel}';
        final button = direct == null
            ? widget.vocabulary.text(
                'workout.detail.video_search',
                widget.locale,
              )
            : widget.vocabulary.text(
                'workout.detail.video_watch',
                widget.locale,
              );
        return WorkoutCard(
          key: const ValueKey('workout.detail.video'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.smart_display_outlined,
                    color: ZenColors.brand,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: WorkoutSectionTitle(title)),
                ],
              ),
              const SizedBox(height: 8),
              Text(body, style: textTheme.bodyMedium),
              const SizedBox(height: 6),
              Text(
                widget.vocabulary.text(
                  'workout.detail.video_note',
                  widget.locale,
                ),
                style: textTheme.bodySmall?.copyWith(
                  color: ZenColors.muted,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 8),
              ZenOutlinedButton.icon(
                key: const ValueKey('workout.detail.video.open'),
                onPressed: () => _open(links),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: Text(button),
              ),
            ],
          ),
        );
      },
    );
  }
}
