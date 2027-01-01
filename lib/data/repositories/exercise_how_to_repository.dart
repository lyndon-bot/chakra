import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// Read-only local how-to guide for one approved exercise.
///
/// This is the production view of `assets/data/exercise_howto.json` (English
/// free-exercise-db steps plus the approved RepDB/3D technique illustration
/// metadata). It never touches the network and does not import review code.
final class ExerciseHowToGuide {
  /// Creates a how-to guide.
  const ExerciseHowToGuide({
    required this.steps,
    this.diagram,
    this.stepsOrigin = 'free-exercise-db',
  });

  /// Step-by-step technique reference text (English source text).
  final List<String> steps;

  /// Technique illustration metadata, when one is available.
  final ExerciseHowToDiagram? diagram;

  /// Source marker (`free-exercise-db` or `review-authored`).
  final String stepsOrigin;

  /// Whether any steps were authored for a source gap.
  bool get hasReviewAuthoredSteps => stepsOrigin == 'review-authored';
}

/// Technique illustration metadata for an approved how-to guide.
final class ExerciseHowToDiagram {
  /// Creates illustration metadata.
  const ExerciseHowToDiagram({
    required this.source,
    required this.exerciseId,
    required this.name,
    required this.match,
    required this.images,
  });

  /// Approved illustration source.
  final String source;

  /// Source exercise slug.
  final String exerciseId;

  /// Source movement name.
  final String name;

  /// Match confidence (`exact` or `base`).
  final String match;

  /// Ordered start/peak (or single) illustration frames.
  final List<ExerciseHowToImage> images;

  /// Whether this is a labelled base-movement illustration.
  bool get isBaseMovement => match != 'exact';
}

/// One technique illustration frame.
final class ExerciseHowToImage {
  /// Creates an illustration frame.
  const ExerciseHowToImage({required this.label, required this.asset});

  /// Source position label (`Start`, `Peak`, …).
  final String label;

  /// Bundled asset path from the approved how-to data.
  final String asset;
}

Map<String, ExerciseHowToGuide>? _guideCache;

/// Loads the how-to guide for [exerciseId], or returns null when the approved
/// data has no guide for it. Only a successfully parsed map is cached, so a
/// failed or unresolved load never becomes a permanent session failure.
Future<ExerciseHowToGuide?> loadExerciseHowToGuide(String exerciseId) async {
  final cached = _guideCache;
  if (cached != null) return cached[exerciseId];
  final guides = await _loadGuideMap();
  _guideCache = guides;
  return guides[exerciseId];
}

Future<Map<String, ExerciseHowToGuide>> _loadGuideMap() async {
  final text = await rootBundle.loadString(
    'assets/data/exercise_howto.json',
    cache: false,
  );
  final decoded = jsonDecode(text);
  final guides = <String, ExerciseHowToGuide>{};
  if (decoded is Map && decoded['exercises'] is Map) {
    for (final entry in (decoded['exercises'] as Map).entries) {
      final key = entry.key;
      final value = entry.value;
      if (key is! String || value is! Map) continue;
      final row = Map<String, dynamic>.from(value);
      final steps = <String>[];
      if (row['steps'] is List) {
        for (final step in row['steps'] as List) {
          if (step is String && step.trim().isNotEmpty) steps.add(step);
        }
      }
      ExerciseHowToDiagram? diagram;
      if (row['diagram'] is Map) {
        final raw = Map<String, dynamic>.from(row['diagram'] as Map);
        final images = <ExerciseHowToImage>[];
        if (raw['images'] is List) {
          for (final rawImage in raw['images'] as List) {
            if (rawImage is! Map) continue;
            final image = Map<String, dynamic>.from(rawImage);
            final asset = image['asset'];
            if (asset is! String) continue;
            images.add(
              ExerciseHowToImage(
                label: image['label'] is String
                    ? image['label'] as String
                    : 'Position',
                asset: asset,
              ),
            );
          }
        }
        if (images.isNotEmpty) {
          diagram = ExerciseHowToDiagram(
            source: raw['source'] is String
                ? raw['source'] as String
                : 'Reference illustration',
            exerciseId: raw['exercise_id'] is String
                ? raw['exercise_id'] as String
                : '',
            name: raw['name'] is String ? raw['name'] as String : '',
            match: raw['match'] is String ? raw['match'] as String : 'base',
            images: images,
          );
        }
      }
      guides[key] = ExerciseHowToGuide(
        steps: steps,
        diagram: diagram,
        stepsOrigin: row['steps_origin'] is String
            ? row['steps_origin'] as String
            : 'free-exercise-db',
      );
    }
  }
  return guides;
}
