/// Exercise video link lookup.
///
/// Direct videos are a small owner-approved, link-verified set; all other
/// exercises get a YouTube search link. Only URLs are bundled here; no video
/// content or network SDK is included in the app.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// A direct exercise tutorial video link.
final class DirectExerciseVideo {
  /// Creates a direct video link.
  const DirectExerciseVideo({
    required this.exerciseId,
    required this.url,
    required this.title,
    required this.channel,
  });

  /// Approved exercise ID.
  final String exerciseId;

  /// Canonical watch URL.
  final String url;

  /// Video title verified against the link.
  final String title;

  /// Channel that published the video.
  final String channel;
}

/// Loads and resolves exercise video links.
final class ExerciseVideoLinks {
  const ExerciseVideoLinks._(this._directByExerciseId);

  final Map<String, DirectExerciseVideo> _directByExerciseId;

  /// Loads the bundled direct-link dataset.
  static Future<ExerciseVideoLinks> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(
      'assets/data/exercise_videos.json',
    );
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic> || decoded['videos'] is! List) {
      return const ExerciseVideoLinks._({});
    }
    final direct = <String, DirectExerciseVideo>{};
    for (final raw in decoded['videos'] as List) {
      if (raw is! Map) continue;
      final exerciseId = raw['exercise_id'];
      final url = raw['url'];
      final title = raw['title'];
      final channel = raw['channel'];
      if (exerciseId is! String ||
          url is! String ||
          title is! String ||
          channel is! String ||
          !url.startsWith('https://www.youtube.com/watch?v=')) {
        continue;
      }
      direct[exerciseId] = DirectExerciseVideo(
        exerciseId: exerciseId,
        url: url,
        title: title,
        channel: channel,
      );
    }
    return ExerciseVideoLinks._(Map.unmodifiable(direct));
  }

  /// Direct tutorial for [exerciseId], when one was verified.
  DirectExerciseVideo? directFor(String exerciseId) =>
      _directByExerciseId[exerciseId];

  /// Search URL used as fallback for [exerciseName].
  static Uri searchUriFor(String exerciseName) {
    final query = '${exerciseName.trim()} exercise tutorial';
    return Uri.https('www.youtube.com', '/results', {'search_query': query});
  }

  /// Destination URL for [exerciseId]/[exerciseName].
  Uri uriFor({required String exerciseId, required String exerciseName}) {
    final direct = directFor(exerciseId);
    if (direct != null) return Uri.parse(direct.url);
    return searchUriFor(exerciseName);
  }
}
