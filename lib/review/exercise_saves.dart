import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

enum ExerciseIntensity {
  light('light', 'Light'),
  steady('steady', 'Steady'),
  hard('hard', 'Hard');

  const ExerciseIntensity(this.id, this.label);

  final String id;
  final String label;

  static ExerciseIntensity? fromId(Object? value) {
    for (final intensity in values) {
      if (intensity.id == value) return intensity;
    }
    return null;
  }
}

class SavedExercise {
  const SavedExercise({
    required this.exerciseId,
    required this.intensity,
    required this.savedAt,
  });

  final String exerciseId;
  final ExerciseIntensity intensity;
  final String savedAt;

  SavedExercise copyWith({
    String? exerciseId,
    ExerciseIntensity? intensity,
    String? savedAt,
  }) {
    return SavedExercise(
      exerciseId: exerciseId ?? this.exerciseId,
      intensity: intensity ?? this.intensity,
      savedAt: savedAt ?? this.savedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'exercise_id': exerciseId,
    'intensity': intensity.id,
    'saved_at': savedAt,
  };

  static SavedExercise? fromJson(Map<String, dynamic> json) {
    final id = json['exercise_id'];
    final intensity = ExerciseIntensity.fromId(json['intensity']);
    final savedAt = json['saved_at'];
    if (id is! String || id.isEmpty || intensity == null) return null;
    return SavedExercise(
      exerciseId: id,
      intensity: intensity,
      savedAt: savedAt is String ? savedAt : '',
    );
  }
}

/// Device-local saved exercise tiers. No network, analytics, or account sync.
class ExerciseSaveStore {
  ExerciseSaveStore({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _directoryProvider;

  Future<File> _file() async {
    final directory = await _directoryProvider();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return File('${directory.path}/exercise_saves.json');
  }

  Future<List<SavedExercise>> load() async {
    try {
      final file = await _file();
      if (!await file.exists()) return const [];
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map(
            (item) => SavedExercise.fromJson(Map<String, dynamic>.from(item)),
          )
          .whereType<SavedExercise>()
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(String exerciseId, ExerciseIntensity intensity) async {
    if (exerciseId.isEmpty) return;
    final items = List<SavedExercise>.from(await load());
    final now = DateTime.now().toUtc().toIso8601String();
    final index = items.indexWhere((item) => item.exerciseId == exerciseId);
    final saved = SavedExercise(
      exerciseId: exerciseId,
      intensity: intensity,
      savedAt: now,
    );
    if (index >= 0) {
      items[index] = saved;
    } else {
      items.add(saved);
    }
    await _write(items);
  }

  Future<void> remove(String exerciseId) async {
    final items = List<SavedExercise>.from(await load())
      ..removeWhere((item) => item.exerciseId == exerciseId);
    await _write(items);
  }

  /// Replace a saved movement while preserving its intensity tier.
  Future<void> replace(String oldExerciseId, String newExerciseId) async {
    if (oldExerciseId == newExerciseId) return;
    final items = List<SavedExercise>.from(await load());
    final index = items.indexWhere((item) => item.exerciseId == oldExerciseId);
    if (index < 0) return;
    final existingNew = items.indexWhere(
      (item) => item.exerciseId == newExerciseId,
    );
    if (existingNew >= 0) {
      items.removeAt(index);
    } else {
      items[index] = items[index].copyWith(
        exerciseId: newExerciseId,
        savedAt: DateTime.now().toUtc().toIso8601String(),
      );
    }
    await _write(items);
  }

  Future<void> _write(List<SavedExercise> items) async {
    final target = await _file();
    final temporary = File('${target.path}.tmp');
    await temporary.writeAsString(
      jsonEncode(items.map((item) => item.toJson()).toList()),
      flush: true,
    );
    await temporary.rename(target.path);
  }
}
