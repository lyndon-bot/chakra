/// Production wiring of approved P2.3/P2.4/P2.5 domain outputs into the P2.10
/// analytics engine's [AnalyticsDomainOutputs] boundary.
///
/// This adapter only forwards already-computed domain read models:
/// - D-07 balance/scoreboard from the append-only [EconomyRepository];
/// - D-06 avatar state from the persisted `monkey_state` read model via
///   [AvatarAnalyticsDomainOutputs];
/// - canonical exercise mappings from [ExerciseTaxonomyRepository];
/// - stored D-08 recovery scores (the default engine adapter, never
///   recomputed here);
/// - P2.8 goals-domain progress supplied by the injected
///   [`readGoalProgress`] delegate (the goals domain owns rollover, current,
///   and lifecycle; this adapter only forwards its read model).
///
/// When no goals delegate is injected, [readActiveGoal] keeps the default
/// `null` result and `M-GOAL-01` reports an honest
/// `source_unreadable`/`no_goal` state rather than inventing progress. No
/// metric, avatar, recovery, goal, or economy formula is duplicated here.
library;

import '../../analytics/analytics.dart';
import '../../domain/avatar/avatar_analytics_outputs.dart';
import 'avatar_state_repository.dart';
import 'economy_repository.dart';
import 'exercise_taxonomy_repository.dart';
import 'local_day.dart';

/// Production [AnalyticsDomainOutputs] composition for Zen Monkey.
final class ZenAnalyticsDomainOutputs extends AnalyticsDomainOutputs {
  /// Creates the production composition from approved domain repositories.
  ZenAnalyticsDomainOutputs({
    required EconomyRepository economyRepository,
    required AvatarStateRepository avatarStateRepository,
    ExerciseTaxonomyRepository? exerciseTaxonomy,
    Future<AnalyticsGoalProgress?> Function(LocalDate today)? readGoalProgress,
  }) : _economyRepository = economyRepository,
       _avatarOutputs = AvatarAnalyticsDomainOutputs(
         avatarStateRepository: avatarStateRepository,
         exerciseTaxonomy: exerciseTaxonomy,
       ),
       _readGoalProgress = readGoalProgress;

  final EconomyRepository _economyRepository;
  final AvatarAnalyticsDomainOutputs _avatarOutputs;
  final Future<AnalyticsGoalProgress?> Function(LocalDate today)?
  _readGoalProgress;

  @override
  Future<ZenLedgerBalance?> readBalance({required LocalDate through}) async {
    try {
      return await _economyRepository.readBalance(through: through);
    } catch (_) {
      // The engine converts a missing domain output into an honest
      // `source_unreadable` state; it never invents a zero balance.
      return null;
    }
  }

  @override
  Future<ZenScoreboard?> readScoreboard({required LocalDate today}) async {
    try {
      return await _economyRepository.readScoreboard(today: today);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<AnalyticsAvatarState?> readAvatarState({required LocalDate asOf}) {
    return _avatarOutputs.readAvatarState(asOf: asOf);
  }

  @override
  Future<AnalyticsExerciseMapping?> readExerciseMapping(String exerciseId) {
    return _avatarOutputs.readExerciseMapping(exerciseId);
  }

  @override
  Future<AnalyticsGoalProgress?> readActiveGoal({
    required LocalDate today,
  }) async {
    final reader = _readGoalProgress;
    if (reader == null) return null;
    try {
      return await reader(today);
    } catch (_) {
      // The engine turns a missing domain output into an honest
      // `source_unreadable` state; it never invents goal progress.
      return null;
    }
  }
}
