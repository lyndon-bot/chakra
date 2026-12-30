/// Token and column mapping for workout enums and training loads.
library;

import 'enum_tokens.dart';
import 'repository_types.dart';
import 'workout_types.dart';

/// Schema token for a workout block type.
String workoutBlockTypeToken(WorkoutBlockType type) => enumValueToken(type);

/// Parses a stored workout block type token.
WorkoutBlockType parseWorkoutBlockType(String token) =>
    parseEnumValueToken(WorkoutBlockType.values, token) ??
    _invalid('block_type', token);

/// Schema token for a load mode.
String loadModeToken(LoadMode mode) => enumValueToken(mode);

/// Parses a stored load mode token.
LoadMode parseLoadMode(String token) =>
    parseEnumValueToken(LoadMode.values, token) ?? _invalid('load_mode', token);

/// Schema token for a weight/training unit.
String weightUnitToken(WeightUnit unit) => enumValueToken(unit);

/// Parses a stored weight unit token.
WeightUnit parseWeightUnit(String token) =>
    parseEnumValueToken(WeightUnit.values, token) ??
    _invalid('load_unit', token);

/// Schema token for a workout session kind.
String workoutKindToken(WorkoutKind kind) => enumValueToken(kind);

/// Parses a stored workout session kind token.
WorkoutKind parseWorkoutKind(String token) =>
    parseEnumValueToken(WorkoutKind.values, token) ?? _invalid('kind', token);

/// Schema token for an effort tier.
String effortTierToken(EffortTier tier) => enumValueToken(tier);

/// Parses a stored effort tier token.
EffortTier parseEffortTier(String token) =>
    parseEnumValueToken(EffortTier.values, token) ??
    _invalid('effort_tier', token);

/// Schema token for a record origin.
String recordOriginToken(RecordOrigin origin) => enumValueToken(origin);

/// Parses a stored record origin token.
RecordOrigin parseRecordOrigin(String token) =>
    parseEnumValueToken(RecordOrigin.values, token) ??
    _invalid('origin', token);

/// Column values for a training load.
final class LoadColumns {
  /// Creates mapped load columns.
  const LoadColumns({
    required this.mode,
    required this.value,
    required this.unit,
  });

  /// Schema load-mode token.
  final String mode;

  /// Numeric load value for numeric modes; otherwise null.
  final double? value;

  /// `kg`/`lb` for numeric modes; otherwise null.
  final String? unit;
}

/// Converts a validated [WorkoutLoad] to schema columns.
LoadColumns loadToColumns(WorkoutLoad load) {
  return LoadColumns(
    mode: loadModeToken(load.mode),
    value: load.value,
    unit: load.unit == null ? null : weightUnitToken(load.unit!),
  );
}

/// Converts stored load columns to a [WorkoutLoad].
WorkoutLoad loadFromColumns({
  required String mode,
  required double? value,
  required String? unit,
}) {
  final parsedMode = parseLoadMode(mode);
  final isNumeric =
      parsedMode == LoadMode.external ||
      parsedMode == LoadMode.addedBodyweight ||
      parsedMode == LoadMode.assisted;
  if (!isNumeric && (value != null || unit != null)) {
    _invalid('load_columns', '$mode/$value/$unit');
  }
  switch (parsedMode) {
    case LoadMode.external:
      if (value == null || unit == null) {
        _invalid('load_columns', '$mode/$value/$unit');
      }
      return WorkoutLoad.external(value: value, unit: parseWeightUnit(unit));
    case LoadMode.addedBodyweight:
      if (value == null || unit == null) {
        _invalid('load_columns', '$mode/$value/$unit');
      }
      return WorkoutLoad.addedBodyweight(
        value: value,
        unit: parseWeightUnit(unit),
      );
    case LoadMode.assisted:
      if (value == null || unit == null) {
        _invalid('load_columns', '$mode/$value/$unit');
      }
      return WorkoutLoad.assisted(value: value, unit: parseWeightUnit(unit));
    case LoadMode.bodyweight:
      return const WorkoutLoad.bodyweight();
    case LoadMode.band:
      return const WorkoutLoad.band();
    case LoadMode.none:
      return const WorkoutLoad.none();
  }
}

Never _invalid(String field, String token) {
  throw RepositoryInvariantException(
    'invalid_stored_value',
    'Invalid stored $field token "$token".',
  );
}
