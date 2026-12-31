/// Positional exercise family lookup derived from approved catalog mappings.
///
/// The bundled file lists families by angle, grip, stance, or body position.
/// Target regions themselves are read from the approved exercise library at
/// runtime; the asset adds no independent anatomical claims.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// One exercise variant within a positional family.
final class ExercisePositionVariant {
  /// Creates a positional variant.
  const ExercisePositionVariant({
    required this.exerciseId,
    required this.position,
  });

  /// Approved exercise ID.
  final String exerciseId;

  /// Human position label (for example "Incline · dumbbells").
  final String position;
}

/// A family of exercises compared by position.
final class ExercisePositionFamily {
  /// Creates a positional family.
  const ExercisePositionFamily({
    required this.id,
    required this.title,
    required this.variants,
  });

  /// Stable family ID.
  final String id;

  /// Visible family title.
  final String title;

  /// Ordered variants.
  final List<ExercisePositionVariant> variants;
}

/// Loaded positional families and lookup by exercise ID.
final class ExercisePositionGuide {
  const ExercisePositionGuide._(this.families, this._byExerciseId);

  final List<ExercisePositionFamily> families;
  final Map<String, ExercisePositionFamily> _byExerciseId;

  /// Loads the bundled positional guide.
  static Future<ExercisePositionGuide> load({AssetBundle? bundle}) async {
    final text = await (bundle ?? rootBundle).loadString(
      'assets/data/exercise_positions.json',
    );
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic> || decoded['families'] is! List) {
      return const ExercisePositionGuide._([], {});
    }
    final families = <ExercisePositionFamily>[];
    final byExerciseId = <String, ExercisePositionFamily>{};
    for (final rawFamily in decoded['families'] as List) {
      if (rawFamily is! Map) continue;
      final id = rawFamily['id'];
      final title = rawFamily['title'];
      final rawVariants = rawFamily['variants'];
      if (id is! String || title is! String || rawVariants is! List) continue;
      final variants = <ExercisePositionVariant>[];
      for (final rawVariant in rawVariants) {
        if (rawVariant is! Map) continue;
        final exerciseId = rawVariant['exercise_id'];
        final position = rawVariant['position'];
        if (exerciseId is! String || position is! String) continue;
        variants.add(
          ExercisePositionVariant(exerciseId: exerciseId, position: position),
        );
      }
      if (variants.isEmpty) continue;
      final family = ExercisePositionFamily(
        id: id,
        title: title,
        variants: List.unmodifiable(variants),
      );
      families.add(family);
      for (final variant in variants) {
        byExerciseId.putIfAbsent(variant.exerciseId, () => family);
      }
    }
    return ExercisePositionGuide._(
      List.unmodifiable(families),
      Map.unmodifiable(byExerciseId),
    );
  }

  /// Family that includes [exerciseId], when one exists.
  ExercisePositionFamily? familyFor(String exerciseId) =>
      _byExerciseId[exerciseId];

  /// Position label for [exerciseId] within [family].
  String? positionFor(ExercisePositionFamily family, String exerciseId) {
    for (final variant in family.variants) {
      if (variant.exerciseId == exerciseId) return variant.position;
    }
    return null;
  }
}
