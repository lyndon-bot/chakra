/// Shared workout structure, load, and session value types.
library;

import 'repository_types.dart';

/// Workout block structure. Exercise class (compound/isolation) is a separate
/// exercise property and is never stored here (P1.11 §3.4).
enum WorkoutBlockType { straight, superset, circuit }

/// Supported training-load modes (P1.11 §3.4).
enum LoadMode { external, addedBodyweight, assisted, bodyweight, band, none }

/// Workout session kinds from the accepted schema.
enum WorkoutKind { strength, cardio, mobility, other }

/// User-selected effort tag used by D-07 workout rewards.
///
/// Effort is a user tag, not an automatic difficulty or RPE substitute.
enum EffortTier { light, steady, hard }

/// A validated training-load prescription or actual load.
///
/// Numeric modes (`external`, `added_bodyweight`, `assisted`) carry a
/// non-negative value and kg/lb unit; non-numeric modes (`bodyweight`, `band`,
/// `none`) carry no numeric load. Body weight itself is never entered as a set
/// load. The private constructor plus named factories make the combinations
/// explicit. Assisted load must not be counted as lifted training volume; that
/// is a P1.10 analytics rule, not a repository formula.
final class WorkoutLoad {
  const WorkoutLoad._({required this.mode, this.value, this.unit});

  /// External resistance (barbell, dumbbell, machine, cable, kettlebell, …).
  const WorkoutLoad.external({required double value, required WeightUnit unit})
    : this._(mode: LoadMode.external, value: value, unit: unit);

  /// Additional external load added to a bodyweight movement.
  const WorkoutLoad.addedBodyweight({
    required double value,
    required WeightUnit unit,
  }) : this._(mode: LoadMode.addedBodyweight, value: value, unit: unit);

  /// Assistance that reduces bodyweight loading.
  const WorkoutLoad.assisted({required double value, required WeightUnit unit})
    : this._(mode: LoadMode.assisted, value: value, unit: unit);

  /// No external load recorded; body weight is never entered as a set load.
  const WorkoutLoad.bodyweight() : this._(mode: LoadMode.bodyweight);

  /// Variable band tension with no numeric mass.
  const WorkoutLoad.band() : this._(mode: LoadMode.band);

  /// No load (for example mobility or balance work).
  const WorkoutLoad.none() : this._(mode: LoadMode.none);

  /// Load mode.
  final LoadMode mode;

  /// Numeric load value for numeric modes; `null` for non-numeric modes.
  final double? value;

  /// Unit for numeric modes; `null` for non-numeric modes.
  final WeightUnit? unit;

  /// Whether this load carries a numeric value and unit.
  bool get isNumeric =>
      mode == LoadMode.external ||
      mode == LoadMode.addedBodyweight ||
      mode == LoadMode.assisted;
}
