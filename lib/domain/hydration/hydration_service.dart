/// F-011 one-tap hydration command and progress domain.
///
/// One tap appends a single manual `water_logs` row for the current local day
/// (computed through the shared D-07 local-day service). The service never
/// evaluates target-hit rewards; P2.5 must observe source rows and ledger
/// idempotency outside this module.
library;

import '../../data/repositories/hydration_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/repository_types.dart';
import 'hydration_progress.dart';

/// Coordinates one-tap water logging with the hydration repository.
class HydrationService {
  /// Creates the service with the injected repository and local-day service.
  HydrationService({
    required HydrationRepository hydrationRepository,
    required LocalDayService localDayService,
  }) : _hydrationRepository = hydrationRepository,
       _localDay = localDayService;

  final HydrationRepository _hydrationRepository;
  final LocalDayService _localDay;

  /// Current local date from the shared D-07 service.
  LocalDate today() => _localDay.localDateAt(_localDay.nowUtc());

  /// Builds the current-day progress read model from source rows.
  HydrationProgress progressFor(HydrationDay day, UserProfile? profile) {
    return HydrationProgress.fromDay(day, profile);
  }

  /// Logs one manual cup on the current local day and returns its row ID.
  ///
  /// A new source row is appended per tap so stable IDs/timestamps are
  /// preserved. No reward, coin, streak, or milestone is emitted here.
  Future<int> logOneCup() {
    final now = _localDay.nowUtc().toUtc();
    return _hydrationRepository.logWater(
      WaterLogDraft(
        cups: 1,
        localDate: _localDay.localDateAt(now),
        occurredAtUtc: now,
        origin: RecordOrigin.manual,
      ),
    );
  }
}
