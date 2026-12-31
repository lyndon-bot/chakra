/// Best-effort observer that connects P2.1–P2.3 source changes to the D-07
/// economy service without changing those modules.
///
/// The observer subscribes to the source repositories' existing watch streams
/// for the current Monday–Sunday local week and reconciles the week whenever a
/// source changes. It writes no source rows and never bypasses
/// [ZenEconomyService]; all ledger writes remain idempotent through the
/// append-only repository. Integration code may start one observer at app
/// open/resume and call [refresh] after a week rollover or set-only workout
/// edit (session-row updates trigger the workout stream, but set inserts alone
/// do not).
library;

import 'dart:async';

import '../../data/repositories/hydration_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../data/repositories/meal_repository.dart';
import '../../data/repositories/profile_repository.dart';
import '../../data/repositories/sleep_repository.dart';
import '../../data/repositories/workout_session_repository.dart';
import 'zen_coin_rules.dart';
import 'zen_economy_service.dart';

/// Observes implemented source modules and reconciles the current local week.
class ZenEconomyObserver {
  /// Creates the observer with the service and source repositories.
  ZenEconomyObserver({
    required ZenEconomyService service,
    required LocalDayService localDayService,
    required WorkoutSessionRepository workoutSessionRepository,
    required MealRepository mealRepository,
    required SleepRepository sleepRepository,
    required HydrationRepository hydrationRepository,
    ProfileRepository? profileRepository,
  }) : _service = service,
       _localDay = localDayService,
       _workoutSessionRepository = workoutSessionRepository,
       _mealRepository = mealRepository,
       _sleepRepository = sleepRepository,
       _hydrationRepository = hydrationRepository,
       _profileRepository = profileRepository;

  final ZenEconomyService _service;
  final LocalDayService _localDay;
  final WorkoutSessionRepository _workoutSessionRepository;
  final MealRepository _mealRepository;
  final SleepRepository _sleepRepository;
  final HydrationRepository _hydrationRepository;
  final ProfileRepository? _profileRepository;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  bool _started = false;
  bool _disposed = false;
  bool _running = false;
  bool _pending = false;

  /// Whether the observer is currently subscribed.
  bool get isStarted => _started;

  /// Starts observing the current week and performs an initial reconcile.
  ///
  /// Calling [start] more than once is a no-op. The returned future completes
  /// after the source subscriptions are installed; reconciliation runs
  /// asynchronously and is best-effort.
  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    await _subscribe();
    _schedule();
  }

  /// Re-subscribes for the current local week and reconciles it.
  ///
  /// Call after app resume or a local-week rollover. Also useful after a
  /// set-only edit that does not update the parent workout session row.
  Future<void> refresh() async {
    if (!_started || _disposed) return;
    await _cancelSubscriptions();
    await _subscribe();
    _schedule();
  }

  /// Stops all subscriptions and prevents further reconciliation.
  Future<void> dispose() async {
    _disposed = true;
    _started = false;
    await _cancelSubscriptions();
  }

  Future<void> _subscribe() async {
    final today = _localDay.localDateAt(_localDay.nowUtc());
    final week = zenWeekRange(today);
    _subscriptions.add(
      _workoutSessionRepository
          .watchSessions(dateRange: week)
          .listen((_) => _schedule(), onError: _ignoreError),
    );
    _subscriptions.add(
      _mealRepository
          .watchMeals(range: week)
          .listen((_) => _schedule(), onError: _ignoreError),
    );
    _subscriptions.add(
      _sleepRepository
          .watchSleepLogs(nightRange: week)
          .listen((_) => _schedule(), onError: _ignoreError),
    );
    _subscriptions.add(
      _hydrationRepository
          .watchLogs(range: week)
          .listen((_) => _schedule(), onError: _ignoreError),
    );
    final profileRepository = _profileRepository;
    if (profileRepository != null) {
      _subscriptions.add(
        profileRepository.watchProfile().listen(
          (_) => _schedule(),
          onError: _ignoreError,
        ),
      );
    }
  }

  Future<void> _cancelSubscriptions() async {
    final subscriptions = List<StreamSubscription<Object?>>.from(
      _subscriptions,
    );
    _subscriptions.clear();
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
  }

  void _ignoreError(Object error, StackTrace stackTrace) {
    // Source and ledger state remain authoritative; a transient read error is
    // retried on the next source change, resume refresh, or scoreboard open.
  }

  void _schedule() {
    if (_disposed) return;
    _pending = true;
    if (_running) return;
    _running = true;
    unawaited(_drain());
  }

  Future<void> _drain() async {
    while (_pending && !_disposed) {
      _pending = false;
      try {
        await _service.reconcileCurrentWeek();
      } catch (_) {
        // Best-effort observer: a failed reconcile never blocks source writes.
      }
    }
    _running = false;
    if (_pending && !_disposed) _schedule();
  }
}
