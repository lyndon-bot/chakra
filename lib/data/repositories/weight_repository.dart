/// Local weight and body-composition logging contract.
///
/// The owner-directed body-composition feature stores the user's own weight,
/// optional body-fat percentage, and optional self-rated muscle definition /
/// density (1-5). Lean mass is derived on read from weight and body fat; it is
/// never presented as a medical measurement. Everything stays local.
library;

import 'local_day.dart';
import 'repository_types.dart';

/// One local weight/body-composition row.
final class WeightEntry {
  /// Creates a weight entry read model.
  const WeightEntry({
    required this.id,
    required this.localDate,
    required this.weightValue,
    required this.weightUnit,
    required this.bodyFatPct,
    required this.muscleDensityRating,
    required this.origin,
    required this.occurredAtUtc,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable local row ID.
  final int id;

  /// Captured local calendar date.
  final LocalDate localDate;

  /// Weight value in [weightUnit].
  final double weightValue;

  /// Unit the weight was entered in.
  final WeightUnit weightUnit;

  /// Optional body-fat percentage (0-80), as entered by the user.
  final double? bodyFatPct;

  /// Optional self-rated muscle definition / density (1-5).
  final int? muscleDensityRating;

  /// Manual or imported origin.
  final RecordOrigin origin;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC last-update timestamp.
  final DateTime updatedAtUtc;

  /// Weight normalized to kilograms.
  double get weightKg =>
      weightUnit == WeightUnit.kg ? weightValue : weightValue * 0.45359237;

  /// Weight normalized to [unit].
  double weightIn(WeightUnit unit) =>
      unit == WeightUnit.kg ? weightKg : weightKg / 0.45359237;

  /// Lean mass in kilograms derived from weight and body fat, if both exist.
  double? get leanMassKg {
    final fat = bodyFatPct;
    if (fat == null) return null;
    return weightKg * (1 - fat / 100).clamp(0.0, 1.0);
  }

  /// Lean mass in [unit], derived when body fat is present.
  double? leanMassIn(WeightUnit unit) {
    final lean = leanMassKg;
    if (lean == null) return null;
    return unit == WeightUnit.kg ? lean : lean / 0.45359237;
  }
}

/// Input for creating or replacing a weight/body-composition row.
final class WeightEntryDraft {
  /// Creates a weight entry draft.
  const WeightEntryDraft({
    required this.localDate,
    required this.weightValue,
    required this.weightUnit,
    required this.bodyFatPct,
    required this.muscleDensityRating,
    required this.occurredAtUtc,
    required this.origin,
  });

  /// Captured local calendar date.
  final LocalDate localDate;

  /// Weight value in [weightUnit].
  final double weightValue;

  /// Unit the weight was entered in.
  final WeightUnit weightUnit;

  /// Optional body-fat percentage (0-80).
  final double? bodyFatPct;

  /// Optional self-rated muscle definition/density (1-5).
  final int? muscleDensityRating;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Manual or imported origin.
  final RecordOrigin origin;
}

/// Repository for local weight/body-composition rows (aggregate root `weight_logs`).
///
/// Validation: positive finite weight, weight unit `kg`/`lb`, optional body fat
/// 0-80, optional muscle-density rating 1-5, captured local date matching the
/// shared local-day service, and a valid origin. It never computes rewards,
/// diagnoses, or predicts body composition.
abstract interface class WeightRepository {
  /// Watches all local weight rows, ordered by local date then event time.
  Stream<List<WeightEntry>> watchEntries();

  /// Reads all local weight rows, ordered by local date then event time.
  Future<List<WeightEntry>> readEntries();

  /// Creates a row and returns its ID.
  Future<int> logWeight(WeightEntryDraft draft);

  /// Replaces an existing row.
  Future<void> updateWeight(int weightLogId, WeightEntryDraft draft);

  /// Deletes a row; analytics/provenance references become invalid.
  Future<void> deleteWeight(int weightLogId);
}
