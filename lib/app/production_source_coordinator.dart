/// Production integration coordinator for Wave B source-event hooks.
///
/// The feature modules intentionally store source rows only. This coordinator
/// connects explicit local source changes to the approved public seams:
///
/// - P2.5 [`ZenEconomyService`] / [`ZenEconomyObserver`] for D-07 rewards and
///   streaks (idempotent one-reward-per-source keys remain inside the service);
/// - P2.4 [`AvatarDomainService.recompute`] after qualifying source/target
///   changes, with explicit delete batches using `evidenceRemoved: true` so
///   D-06 clears a confirmed stage when supporting evidence is deleted;
/// - P2.6 [`MilestoneTriggerService.handleSourceEvent`] after explicit source
///   changes (durable milestone-key uniqueness remains the final guard);
/// - P2.3 [`SleepRecoveryService.reconcileScoresFromStoredProfile`] for the
///   rolling-7 window before avatar/analytics recomputation so M-SLP-02 reads
///   refreshed D-08 recovery caches;
/// - P2.8 [`GoalService.reconcile`] after qualifying source/target changes
///   (D-08 period rollover, completion/archive, and current-value refresh)
///   so M-GOAL-01 reads current domain progress.
///
/// It observes Drift table updates (including set-only workout edits) rather
/// than changing P2.1–P2.3 module behavior. All writes still go through the
/// approved repositories/domain services, and failures are best-effort so a
/// hook error can never block a source log or navigation. Imported/starter
/// rows remain excluded by the domain/service rules; no import bypass is added.
library;

import 'dart:async';

import 'package:drift/drift.dart' show TableUpdate, UpdateKind;

import '../data/app_database.dart';
import '../data/repositories/local_day.dart';
import '../domain/avatar/avatar_domain_service.dart';
import '../domain/economy/zen_economy_observer.dart';
import '../domain/economy/zen_economy_service.dart';
import '../domain/goals/goal_service.dart';
import '../domain/milestones/milestone_service.dart';
import '../domain/recovery/sleep_recovery_service.dart';

/// Coordinates P2.4/P2.5/P2.6/P2.3 domain updates after local source changes.
final class ProductionSourceCoordinator {
  /// Creates the coordinator with the approved services/repositories.
  ProductionSourceCoordinator({
    required AppDatabase database,
    required LocalDayService localDayService,
    required AvatarDomainService avatarService,
    required ZenEconomyService economyService,
    required ZenEconomyObserver economyObserver,
    required MilestoneTriggerService milestoneService,
    required SleepRecoveryService sleepRecoveryService,
    required GoalService goalService,
  }) : _database = database,
       _localDay = localDayService,
       _avatarService = avatarService,
       _economyService = economyService,
       _economyObserver = economyObserver,
       _milestoneService = milestoneService,
       _sleepRecoveryService = sleepRecoveryService,
       _goalService = goalService;

  final AppDatabase _database;
  final LocalDayService _localDay;
  final AvatarDomainService _avatarService;
  final ZenEconomyService _economyService;
  final ZenEconomyObserver _economyObserver;
  final MilestoneTriggerService _milestoneService;
  final SleepRecoveryService _sleepRecoveryService;
  final GoalService _goalService;

  static const Set<String> _sourceTables = {
    'user_profiles',
    'workout_plans',
    'workout_logs',
    'workout_set_logs',
    'meal_logs',
    'sleep_logs',
    'water_logs',
  };

  static const Set<String> _avatarSourceTables = {
    'user_profiles',
    'workout_plans',
    'workout_logs',
    'workout_set_logs',
    'meal_logs',
    'sleep_logs',
    'water_logs',
  };

  static const Set<String> _milestoneSourceTables = {
    'user_profiles',
    'workout_logs',
    'workout_set_logs',
    'meal_logs',
    'sleep_logs',
    'water_logs',
  };

  static const Set<String> _economySourceTables = {
    'user_profiles',
    'workout_logs',
    'workout_set_logs',
    'meal_logs',
    'sleep_logs',
    'water_logs',
  };

  static const Set<String> _evidenceTables = {
    'workout_logs',
    'workout_set_logs',
    'meal_logs',
    'sleep_logs',
    'water_logs',
  };

  StreamSubscription<Set<TableUpdate>>? _subscription;
  Future<void> _serial = Future<void>.value();
  bool _started = false;
  bool _disposed = false;
  bool _needsEconomy = false;
  bool _needsSleepRecovery = false;
  bool _needsAvatar = false;
  bool _needsMilestone = false;
  bool _needsGoals = false;
  bool _evidenceRemoved = false;
  int _sourceEventCounter = 0;

  /// Whether the coordinator has been started.
  bool get isStarted => _started;

  /// Starts source observation, the economy observer, and one initial refresh.
  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    _subscription = _database.tableUpdates().listen(
      _onTableUpdates,
      onError: (Object error, StackTrace stackTrace) {
        // Source observation is best-effort; writes remain authoritative.
      },
    );
    await _economyObserver.start();
    await _enqueue(() async {
      await _reconcileEconomy();
      await _refreshDerived(tokenPrefix: 'app_open');
    });
  }

  /// Refreshes all derived state; intended for app resume or manual replay.
  Future<void> refresh() async {
    if (!_started || _disposed) return;
    await _economyObserver.refresh();
    await _enqueue(() async {
      await _reconcileEconomy();
      await _refreshDerived(tokenPrefix: 'resume');
    });
  }

  /// Stops subscriptions and the economy observer.
  ///
  /// Cancellation futures are not awaited: widget trees dispose synchronously
  /// and Drift stream-query cleanup can complete on a later turn. Initiation
  /// removes the listeners immediately without blocking navigation/teardown.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _started = false;
    final subscription = _subscription;
    _subscription = null;
    if (subscription != null) unawaited(subscription.cancel());
    unawaited(_economyObserver.dispose());
  }

  void _onTableUpdates(Set<TableUpdate> updates) {
    if (!_started || _disposed) return;
    var relevant = false;
    for (final update in updates) {
      final table = update.table;
      if (!_sourceTables.contains(table)) continue;
      relevant = true;
      if (_avatarSourceTables.contains(table)) _needsAvatar = true;
      if (_avatarSourceTables.contains(table)) _needsGoals = true;
      if (_milestoneSourceTables.contains(table)) _needsMilestone = true;
      if (_economySourceTables.contains(table)) _needsEconomy = true;
      // Only profile target changes need a full rolling-7 recovery
      // re-evaluation here; the P2.3 sleep editor already computes the D-08
      // cache on write, and reacting to our own recovery-cache writes would
      // re-enter the drain loop.
      if (table == 'user_profiles') {
        _needsSleepRecovery = true;
      }
      if (_evidenceTables.contains(table) && update.kind == UpdateKind.delete) {
        _evidenceRemoved = true;
      }
    }
    if (!relevant) return;
    unawaited(_enqueue(_drainOnce));
  }

  Future<void> _drainOnce() async {
    if (_disposed) return;
    final needsEconomy = _needsEconomy;
    final needsSleepRecovery = _needsSleepRecovery;
    final needsAvatar = _needsAvatar;
    final needsMilestone = _needsMilestone;
    final needsGoals = _needsGoals;
    final evidenceRemoved = _evidenceRemoved;
    _needsEconomy = false;
    _needsSleepRecovery = false;
    _needsAvatar = false;
    _needsMilestone = false;
    _needsGoals = false;
    _evidenceRemoved = false;
    if (!needsEconomy &&
        !needsSleepRecovery &&
        !needsAvatar &&
        !needsMilestone &&
        !needsGoals) {
      return;
    }

    if (needsEconomy) {
      await _reconcileEconomy();
    }
    if (needsSleepRecovery) {
      await _reconcileSleepRecovery();
    }
    if (needsAvatar) {
      try {
        await _avatarService.recompute(evidenceRemoved: evidenceRemoved);
      } catch (_) {
        // Best-effort derived state; the next change/refresh retries.
      }
    }
    if (needsGoals) {
      await _reconcileGoals();
    }
    if (needsMilestone) {
      await _handleMilestoneSourceEvent('source_change');
    }
  }

  Future<void> _refreshDerived({required String tokenPrefix}) async {
    await _reconcileSleepRecovery();
    try {
      await _avatarService.recompute();
    } catch (_) {
      // Best-effort derived state; UI keeps the last local state.
    }
    await _reconcileGoals();
    await _handleMilestoneSourceEvent(tokenPrefix);
  }

  Future<void> _reconcileEconomy() async {
    try {
      await _economyService.reconcileCurrentWeek();
    } catch (_) {
      // Rewards are idempotent; the next source change/open retries.
    }
  }

  Future<void> _reconcileSleepRecovery() async {
    try {
      await _sleepRecoveryService.reconcileScoresFromStoredProfile(
        nightRange: _rolling7Range(),
      );
    } catch (_) {
      // Stored recovery values remain available to analytics.
    }
  }

  Future<void> _reconcileGoals() async {
    try {
      await _goalService.reconcile();
    } catch (_) {
      // Goal state remains readable; the next source change/open retries.
    }
  }

  Future<void> _handleMilestoneSourceEvent(String prefix) async {
    try {
      await _milestoneService.handleSourceEvent(
        sourceEventId: _nextSourceEventId(prefix),
      );
    } catch (_) {
      // Milestone rows are historical; the next source event can still unlock.
    }
  }

  String _nextSourceEventId(String prefix) {
    _sourceEventCounter++;
    return '$prefix:${_localDay.nowUtc().microsecondsSinceEpoch}:'
        '$_sourceEventCounter';
  }

  LocalDateRange _rolling7Range() {
    final today = _localDay.localDateAt(_localDay.nowUtc());
    final startUtc = DateTime.utc(
      today.year,
      today.month,
      today.day,
    ).subtract(const Duration(days: 6));
    return LocalDateRange(
      start: LocalDate(startUtc.year, startUtc.month, startUtc.day),
      end: today,
    );
  }

  Future<T> _enqueue<T>(Future<T> Function() action) {
    final result = _serial.then((_) => action());
    _serial = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }
}
