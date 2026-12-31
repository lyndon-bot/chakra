import 'dart:convert';

import 'package:drift/drift.dart';

import '../app_database.dart' as db;
import 'avatar_state_repository.dart';
import 'repository_types.dart';

/// Drift-backed production implementation of [AvatarStateRepository] over
/// `monkey_state`.
///
/// The repository stores and serves D-06 domain outputs only. It never derives
/// a formula, threshold, stage, or fallback score: unknown values stay `null`
/// (or absent), never zero. The derived cache is represented by one logical
/// row; saving replaces that row atomically so readers always see one current
/// state.
class DriftAvatarStateRepository implements AvatarStateRepository {
  /// Creates the repository over [database].
  DriftAvatarStateRepository(this._database);

  final db.AppDatabase _database;

  @override
  Stream<AvatarState?> watchAvatarState() {
    final query = _database.select(_database.monkeyState)
      ..orderBy([(table) => OrderingTerm.desc(table.id)])
      ..limit(1);
    return query.watchSingleOrNull().map(
      (row) => row == null ? null : _map(row),
    );
  }

  @override
  Future<AvatarState?> readAvatarState() async {
    final query = _database.select(_database.monkeyState)
      ..orderBy([(table) => OrderingTerm.desc(table.id)])
      ..limit(1);
    final row = await query.getSingleOrNull();
    return row == null ? null : _map(row);
  }

  @override
  Future<void> saveAvatarState(AvatarState state) async {
    _validate(state);
    final encodedMuscleProfile = jsonEncode(state.muscleProfile);
    final encodedDimensionState = _encodeDimensionState(state.dimensionState);
    final lastComputedAt = state.lastComputedAtUtc?.toUtc();

    await _database.transaction(() async {
      final rows = await (_database.select(
        _database.monkeyState,
      )..orderBy([(table) => OrderingTerm.asc(table.id)])).get();
      if (rows.isEmpty) {
        await _database
            .into(_database.monkeyState)
            .insert(
              db.MonkeyStateCompanion.insert(
                stage: Value(state.stage),
                muscleProfileJson: Value(encodedMuscleProfile),
                coatQuality: Value(state.coatQuality),
                postureScore: Value(state.postureScore),
                auraLevel: Value(state.auraLevel),
                zenStability: Value(state.zenStability),
                dimensionStateJson: Value(encodedDimensionState),
                lastComputedAt: Value(lastComputedAt),
              ),
            );
        return;
      }
      final keep = rows.last;
      await (_database.update(
        _database.monkeyState,
      )..where((table) => table.id.equals(keep.id))).write(
        db.MonkeyStateCompanion(
          stage: Value(state.stage),
          muscleProfileJson: Value(encodedMuscleProfile),
          coatQuality: Value(state.coatQuality),
          postureScore: Value(state.postureScore),
          auraLevel: Value(state.auraLevel),
          zenStability: Value(state.zenStability),
          dimensionStateJson: Value(encodedDimensionState),
          lastComputedAt: Value(lastComputedAt),
        ),
      );
      if (rows.length > 1) {
        final idsToDelete = rows
            .where((row) => row.id != keep.id)
            .map((row) => row.id)
            .toList();
        await (_database.delete(
          _database.monkeyState,
        )..where((table) => table.id.isIn(idsToDelete))).go();
      }
    });
  }

  void _validate(AvatarState state) {
    final stage = state.stage;
    if (stage != null && (stage < 1 || stage > 5)) {
      throw const RepositoryInvariantException(
        'avatar_stage_range',
        'Stage must be 1–5 or null.',
      );
    }
    _validateScore(state.coatQuality, 'coat_quality_range');
    _validateScore(state.postureScore, 'posture_score_range');
    _validateScore(state.auraLevel, 'aura_level_range');
    _validateScore(state.zenStability, 'zen_stability_range');
    for (final entry in state.muscleProfile.entries) {
      if (entry.key.isEmpty || !entry.value.isFinite) {
        throw const RepositoryInvariantException(
          'avatar_muscle_profile_invalid',
          'Muscle profile keys must be non-empty and values finite.',
        );
      }
    }
    // Ensures the JSON is serializable before opening a transaction.
    _encodeDimensionState(state.dimensionState);
  }

  void _validateScore(double? value, String code) {
    if (value == null) return;
    if (!value.isFinite || value < 0 || value > 100) {
      throw RepositoryInvariantException(
        code,
        'Avatar scores must be 0–100 or null.',
      );
    }
  }

  String _encodeDimensionState(Map<String, Object?> value) {
    try {
      return jsonEncode(value);
    } on JsonUnsupportedObjectError catch (error) {
      throw RepositoryInvariantException(
        'avatar_dimension_state_not_serializable',
        error.toString(),
      );
    }
  }

  AvatarState _map(db.MonkeyStateData row) {
    return AvatarState(
      stage: row.stage,
      muscleProfile: _decodeMuscleProfile(row.muscleProfileJson),
      coatQuality: row.coatQuality,
      postureScore: row.postureScore,
      auraLevel: row.auraLevel,
      zenStability: row.zenStability,
      dimensionState: _decodeDimensionState(row.dimensionStateJson),
      lastComputedAtUtc: row.lastComputedAt?.toUtc(),
    );
  }

  Map<String, double> _decodeMuscleProfile(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('Muscle profile must be a JSON object.');
      }
      final result = <String, double>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (entry.key is! String || value is! num || !value.isFinite) {
          throw const FormatException('Invalid muscle profile entry.');
        }
        result[entry.key as String] = value.toDouble();
      }
      return Map.unmodifiable(result);
    } on FormatException catch (error) {
      throw RepositoryInvariantException(
        'avatar_muscle_profile_corrupt',
        error.message,
      );
    }
  }

  Map<String, Object?> _decodeDimensionState(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        throw const FormatException('Dimension state must be a JSON object.');
      }
      return Map<String, Object?>.unmodifiable(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
    } on FormatException catch (error) {
      throw RepositoryInvariantException(
        'avatar_dimension_state_corrupt',
        error.message,
      );
    }
  }
}
