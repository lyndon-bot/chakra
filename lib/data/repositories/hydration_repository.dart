/// Hydration logging contract.
///
/// Cups are the product unit; no millilitre/fluid-ounce display target or
/// target-hit formula is defined here. The current target and cup volume live
/// on the profile, and target-hit evaluation belongs to the domain/analytics
/// layer.
library;

import 'local_day.dart';
import 'repository_types.dart';

/// One hydration log row.
final class WaterLog {
  /// Creates a water log read model.
  const WaterLog({
    required this.id,
    required this.cups,
    required this.localDate,
    required this.occurredAtUtc,
    required this.origin,
    required this.createdAtUtc,
    required this.updatedAtUtc,
  });

  /// Stable local row ID.
  final int id;

  /// Positive number of cups logged.
  final int cups;

  /// Captured local date.
  final LocalDate localDate;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Manual or imported origin; imported rows never earn rewards.
  final RecordOrigin origin;

  /// UTC creation timestamp.
  final DateTime createdAtUtc;

  /// UTC last-update timestamp.
  final DateTime updatedAtUtc;
}

/// Input for creating or replacing a hydration log.
final class WaterLogDraft {
  /// Creates a water log draft.
  const WaterLogDraft({
    required this.cups,
    required this.localDate,
    required this.occurredAtUtc,
    required this.origin,
  });

  /// Positive number of cups; one-tap hydration passes 1.
  final int cups;

  /// Captured local date using the shared D-07 local-day service.
  final LocalDate localDate;

  /// UTC event timestamp.
  final DateTime occurredAtUtc;

  /// Manual or imported origin.
  final RecordOrigin origin;
}

/// A day's water logs and their simple cup total.
///
/// The total is a query aggregate over source rows, not a target-hit score.
final class HydrationDay {
  /// Creates a hydration day snapshot.
  const HydrationDay({
    required this.localDate,
    required this.totalCups,
    required this.logs,
  });

  /// The local day.
  final LocalDate localDate;

  /// Sum of cups across [logs].
  final int totalCups;

  /// Logs contributing to [totalCups].
  final List<WaterLog> logs;
}

/// Hydration repository (aggregate root: `water_logs`).
///
/// Logs are append/edit/delete rows; the daily total is derived from them and
/// the current personal target is read from [ProfileRepository] by the domain.
/// Validation: cups positive, local date valid, origin valid. The repository
/// never computes target-hit rewards.
abstract interface class HydrationRepository {
  /// Watches logs whose local date is inside [range].
  Stream<List<WaterLog>> watchLogs({required LocalDateRange range});

  /// Watches one local day's logs and total cups.
  Stream<HydrationDay> watchDay(LocalDate localDate);

  /// Creates a water log.
  Future<int> logWater(WaterLogDraft draft);

  /// Replaces an existing water log.
  Future<void> updateWater(int waterLogId, WaterLogDraft draft);

  /// Deletes a water log; analytics provenance for this row becomes invalid.
  Future<void> deleteWater(int waterLogId);
}
