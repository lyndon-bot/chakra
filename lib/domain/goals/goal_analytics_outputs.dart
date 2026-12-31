/// Domain-output adapter from goals to the P2.10 analytics engine.
///
/// `M-GOAL-01` consumes the goals domain snapshot through this read-only
/// boundary. It never rolls periods, computes current values, or mutates goal
/// state; when an active goal's period has elapsed, the snapshot reports
/// `rollover_pending` until the goals domain reconciles on open/refresh or a
/// source change.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/local_day.dart';
import 'goal_progress.dart';
import 'goal_service.dart';

/// Read-only [AnalyticsDomainOutputs.readActiveGoal] delegate for goals.
final class GoalAnalyticsOutputs {
  /// Creates the adapter over the goals domain service.
  const GoalAnalyticsOutputs({required this.goalService});

  /// Goals domain service.
  final GoalService goalService;

  /// Returns the active goal's domain progress for M-GOAL-01, or `null` when
  /// no single active goal exists.
  Future<AnalyticsGoalProgress?> readActiveGoal({
    required LocalDate today,
  }) async {
    final snapshot = await goalService.readActiveGoalProgress(today: today);
    return analyticsGoalProgressFromSnapshot(snapshot);
  }
}
