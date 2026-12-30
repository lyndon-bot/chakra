import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// P1.13-style reference data for the exercise library. This is not the P1.12
/// wiki/evidence dataset: it carries the source muscle mapping and the review
/// body-map layer metadata.
class ExerciseMuscleGroup {
  const ExerciseMuscleGroup({
    required this.id,
    required this.percent,
    required this.role,
  });

  final String id;
  final int percent;
  final String role;

  bool get isTarget => role == 'target';
}

class ExerciseMuscleRegion {
  const ExerciseMuscleRegion({required this.id, required this.percent});

  final String id;
  final int percent;
}

class ExerciseMuscle {
  const ExerciseMuscle({
    required this.id,
    required this.name,
    required this.category,
    required this.equipmentRaw,
    required this.equipmentFamily,
    required this.equipmentLabel,
    required this.groups,
    required this.regions,
  });

  final String id;
  final String name;
  final String category;
  final String? equipmentRaw;
  final String equipmentFamily;
  final String equipmentLabel;
  final List<ExerciseMuscleGroup> groups;
  final List<ExerciseMuscleRegion> regions;

  List<ExerciseMuscleGroup> get targets =>
      groups.where((group) => group.isTarget).toList(growable: false);

  List<ExerciseMuscleGroup> get supporting =>
      groups.where((group) => !group.isTarget).toList(growable: false);

  Set<String> get targetGroupIds => targets.map((group) => group.id).toSet();

  int get highestPercent => groups.isEmpty
      ? 0
      : groups.map((group) => group.percent).reduce((a, b) => a > b ? a : b);
}

class ExerciseGroupMeta {
  const ExerciseGroupMeta({
    required this.id,
    required this.name,
    required this.view,
    required this.hasLayer,
  });

  final String id;
  final String name;
  final String? view;
  final bool hasLayer;
}

class ExerciseMuscleLibrary {
  ExerciseMuscleLibrary({
    required this.meta,
    required this.groupMeta,
    required this.exercises,
  });

  final Map<String, dynamic> meta;
  final Map<String, ExerciseGroupMeta> groupMeta;
  final List<ExerciseMuscle> exercises;

  static ExerciseMuscleLibrary? _cached;

  static Future<ExerciseMuscleLibrary> load({bool refresh = false}) async {
    if (_cached != null && !refresh) return _cached!;
    final text = await rootBundle.loadString(
      'assets/data/exercise_muscles.json',
    );
    final decoded = jsonDecode(text);
    if (decoded is! Map) {
      throw const FormatException('Exercise library is not a JSON object.');
    }
    final map = Map<String, dynamic>.from(decoded);
    final rawMeta = map['meta'] is Map
        ? Map<String, dynamic>.from(map['meta'] as Map)
        : const <String, dynamic>{};
    final groupMeta = <String, ExerciseGroupMeta>{};
    final rawGroups = map['groups'];
    if (rawGroups is Map) {
      for (final entry in rawGroups.entries) {
        if (entry.value is! Map) continue;
        final group = Map<String, dynamic>.from(entry.value as Map);
        final id = entry.key.toString();
        groupMeta[id] = ExerciseGroupMeta(
          id: id,
          name: group['name'] is String ? group['name'] as String : id,
          view: group['view'] is String ? group['view'] as String : null,
          hasLayer: group['hasLayer'] == true,
        );
      }
    }
    final rawExercises = map['exercises'];
    if (rawExercises is! List) {
      throw const FormatException('Exercise library has no exercises list.');
    }
    final exercises = <ExerciseMuscle>[];
    for (final raw in rawExercises.whereType<Map>()) {
      final row = Map<String, dynamic>.from(raw);
      final equipment = row['equipment'] is Map
          ? Map<String, dynamic>.from(row['equipment'] as Map)
          : const <String, dynamic>{};
      final groups = <ExerciseMuscleGroup>[];
      final rawExerciseGroups = row['groups'];
      if (rawExerciseGroups is List) {
        for (final rawGroup in rawExerciseGroups.whereType<Map>()) {
          final group = Map<String, dynamic>.from(rawGroup);
          groups.add(
            ExerciseMuscleGroup(
              id: group['id'] is String ? group['id'] as String : '',
              percent: _int(group['percent']),
              role: group['role'] is String
                  ? group['role'] as String
                  : 'supporting',
            ),
          );
        }
      }
      final regions = <ExerciseMuscleRegion>[];
      final rawRegions = row['regions'];
      if (rawRegions is List) {
        for (final rawRegion in rawRegions.whereType<Map>()) {
          final region = Map<String, dynamic>.from(rawRegion);
          regions.add(
            ExerciseMuscleRegion(
              id: region['id'] is String ? region['id'] as String : '',
              percent: _int(region['percent']),
            ),
          );
        }
      }
      exercises.add(
        ExerciseMuscle(
          id: row['id'] is String ? row['id'] as String : '',
          name: row['name'] is String ? row['name'] as String : '',
          category: row['category'] is String ? row['category'] as String : '',
          equipmentRaw: equipment['raw'] is String
              ? equipment['raw'] as String
              : null,
          equipmentFamily: equipment['family'] is String
              ? equipment['family'] as String
              : 'unknown',
          equipmentLabel: equipment['label'] is String
              ? equipment['label'] as String
              : 'Equipment not recorded',
          groups: groups,
          regions: regions,
        ),
      );
    }
    _cached = ExerciseMuscleLibrary(
      meta: rawMeta,
      groupMeta: groupMeta,
      exercises: exercises,
    );
    return _cached!;
  }

  ExerciseMuscle? byId(String id) {
    for (final exercise in exercises) {
      if (exercise.id == id) return exercise;
    }
    return null;
  }

  String groupName(String id) => groupMeta[id]?.name ?? id;

  ExerciseGroupMeta? group(String id) => groupMeta[id];

  List<ExerciseMuscle> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return exercises;
    return exercises
        .where((exercise) {
          if (exercise.name.toLowerCase().contains(q) ||
              exercise.id.toLowerCase().contains(q) ||
              exercise.category.toLowerCase().contains(q) ||
              exercise.equipmentLabel.toLowerCase().contains(q)) {
            return true;
          }
          return exercise.groups.any((group) {
            final name = groupMeta[group.id]?.name.toLowerCase() ?? '';
            return group.id.toLowerCase().contains(q) || name.contains(q);
          });
        })
        .toList(growable: false);
  }

  bool hasSameTargetSwap(ExerciseMuscle current) {
    final targets = current.targetGroupIds;
    if (targets.isEmpty) return false;
    return exercises.any(
      (candidate) =>
          candidate.id != current.id &&
          candidate.targetGroupIds.containsAll(targets),
    );
  }

  /// Deterministic hot-swap alternatives. Candidates that keep all current
  /// target groups are preferred; if none exist, the closest target overlaps
  /// are returned. Exact target sets rank first and different equipment breaks
  /// ties.
  List<ExerciseMuscle> hotSwapCandidates(
    ExerciseMuscle current, {
    int limit = 8,
  }) {
    final targets = current.targetGroupIds;
    if (targets.isEmpty) return const [];
    final keepingTargets = <({ExerciseMuscle exercise, int score})>[];
    final partial = <({ExerciseMuscle exercise, int score})>[];
    for (final candidate in exercises) {
      if (candidate.id == current.id) continue;
      final candidateTargets = candidate.targetGroupIds;
      final shared = targets.intersection(candidateTargets).length;
      if (shared == 0) continue;
      final exact =
          candidateTargets.length == targets.length &&
              candidateTargets.containsAll(targets)
          ? 1
          : 0;
      final superset = candidateTargets.containsAll(targets) ? 1 : 0;
      final different = candidate.equipmentFamily != current.equipmentFamily
          ? 1
          : 0;
      final score = exact * 1000 + superset * 100 + shared * 10 + different;
      final entry = (exercise: candidate, score: score);
      if (superset == 1) {
        keepingTargets.add(entry);
      } else {
        partial.add(entry);
      }
    }
    int byScore(
      ({ExerciseMuscle exercise, int score}) a,
      ({ExerciseMuscle exercise, int score}) b,
    ) {
      final compared = b.score.compareTo(a.score);
      if (compared != 0) return compared;
      return a.exercise.name.compareTo(b.exercise.name);
    }

    final pool = keepingTargets.isNotEmpty ? keepingTargets : partial;
    pool.sort(byScore);
    return pool
        .take(limit)
        .map((item) => item.exercise)
        .toList(growable: false);
  }
}

int _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return 0;
}
