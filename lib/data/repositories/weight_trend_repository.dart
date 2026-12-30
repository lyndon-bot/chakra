/// Local body-weight trend contract.
///
/// Body weight is local, trend/range-band-only data. It is not training load,
/// not an analytics metric, and it must never be displayed as a decimal.
library;

import 'local_day.dart';
import 'repository_types.dart';

/// Direction of the derived body-weight trend.
///
/// The arrow/band rules and thresholds are D-08 domain decisions (P1.9); the
/// repository contract does not define them. [unknown] means not enough data
/// or a policy-defined unknown state, not zero.
enum WeightTrendDirection { up, down, stable, unknown }

/// Derived trend-only view of local body-weight records.
///
/// Deliberately contains no decimal body-weight value and no formatting API.
/// The underlying measurement is write-only input; this read model exposes only
/// domain-owned trend/direction/band outputs. [bandToken] is an opaque token
/// supplied by the approved P1.9/D-08 weight-display policy; its meaning and
/// label live in the domain/design layer.
final class WeightTrendSnapshot {
  /// Creates a trend snapshot.
  const WeightTrendSnapshot({
    required this.weightUnit,
    required this.direction,
    required this.bandToken,
    required this.readingCount,
    required this.latestReadingLocalDate,
    required this.origins,
  });

  /// Unit stored for the readings; display unit rules remain D-08.
  final WeightUnit weightUnit;

  /// Domain-owned trend direction; [WeightTrendDirection.unknown] when absent.
  final WeightTrendDirection direction;

  /// Opaque D-08 range-band token; `null` when unknown/unavailable.
  final String? bandToken;

  /// Number of readings represented in the trend.
  final int readingCount;

  /// Local date of the latest reading, or `null` when none exist.
  final LocalDate? latestReadingLocalDate;

  /// Origins present in the source readings so imported data can be labelled.
  final Set<RecordOrigin> origins;
}

/// Write-only body-weight measurement input.
///
/// [value] is stored only so the approved D-08 trend/band domain policy can
/// derive its outputs. No repository read/display API returns this decimal.
final class WeightReadingInput {
  /// Creates a body-weight reading input.
  const WeightReadingInput({
    required this.localDate,
    required this.value,
    required this.weightUnit,
    required this.occurredAtUtc,
    required this.origin,
  });

  /// Captured local date using the shared D-07 local-day service.
  final LocalDate localDate;

  /// Stored measurement value; write-only, never formatted for display.
  final double value;

  /// kg or lb; the original unit is preserved.
  final WeightUnit weightUnit;

  /// UTC event timestamp for the reading.
  final DateTime occurredAtUtc;

  /// Manual or imported origin; imported readings never earn rewards.
  final RecordOrigin origin;
}

/// Body-weight trend repository (aggregate root: `weight_logs`).
///
/// The repository stores/reads local trend records and serves the approved
/// weight-trend domain output. It must not expose a decimal body-weight display
/// API and must not implement D-08 thresholds/bands itself; the implementation
/// delegates trend and band derivation to the approved P1.9/D-08 policy.
abstract interface class WeightTrendRepository {
  /// Watches the trend through [through] (or today from the injected
  /// [LocalDayService] when omitted).
  Stream<WeightTrendSnapshot> watchTrend({LocalDate? through});

  /// Records a local body-weight reading.
  ///
  /// Origin, unit, and local date are validated; the source write invalidates
  /// derived weight caches through the analytics invalidation hook when used
  /// by a derived view.
  Future<int> recordReading(WeightReadingInput input);

  /// Replaces an existing reading's stored input.
  Future<void> updateReading(int readingId, WeightReadingInput input);

  /// Deletes an existing reading; derived trend views must be invalidated.
  Future<void> deleteReading(int readingId);
}
