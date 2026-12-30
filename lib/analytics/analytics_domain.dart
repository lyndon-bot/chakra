/// Adapter boundary for approved domain outputs consumed by analytics.
///
/// Recovery (D-08), avatar/Zen Stability (D-06), economy balance/scoreboard
/// (D-07), goal progress (D-08), and canonical exercise taxonomy mappings are
/// owned by their domain layers. Production implementations of P2.3/P2.4/
/// P2.5/P2.8 are not part of P2.10, so tests and future wiring inject approved
/// outputs through this boundary. The engine never recomputes those formulas.
library;

import '../data/repositories/repositories.dart';

/// Known/unknown status of one domain-produced dimension or score.
enum AnalyticsDimensionStatus { known, unknown }

/// Stable string tokens for [AnalyticsDimensionStatus].
extension AnalyticsDimensionStatusToken on AnalyticsDimensionStatus {
  /// Contract token.
  String get token =>
      this == AnalyticsDimensionStatus.known ? 'known' : 'unknown';
}

/// One domain-produced avatar dimension/score.
final class AnalyticsAvatarScore {
  /// Creates a known score.
  const AnalyticsAvatarScore.known(double this.score)
    : status = AnalyticsDimensionStatus.known,
      reason = null;

  /// Creates an unknown score with an optional stable reason code.
  const AnalyticsAvatarScore.unknown({this.reason})
    : status = AnalyticsDimensionStatus.unknown,
      score = null;

  /// Status.
  final AnalyticsDimensionStatus status;

  /// 0-100 score when known; `null` when unknown (never zero-filled).
  final double? score;

  /// Optional reason code when unknown.
  final String? reason;

  /// Whether the score is known.
  bool get isKnown => status == AnalyticsDimensionStatus.known && score != null;

  /// JSON form (structured values only, no prose).
  Map<String, Object?> toJson() => {
    'status': status.token,
    'score': score,
    'reason': reason,
  };
}

/// Approved D-06/D-08 avatar domain output consumed by M-AV-01.
final class AnalyticsAvatarState {
  /// Creates an avatar domain output snapshot.
  const AnalyticsAvatarState({
    required this.zenStability,
    required this.muscleDefinition,
    required this.postureLightness,
    required this.coatLuster,
    required this.mentalVitality,
    required this.zenAura,
    required this.stage,
    required this.fourDimensionBalance,
    required this.hydration,
    required this.asOfLocalDate,
  });

  /// Zen Stability (0-100, 1 decimal in the domain output); the M-AV-01 value.
  final AnalyticsAvatarScore zenStability;

  /// Fourth visual dimension / Muscle Definition.
  final AnalyticsAvatarScore muscleDefinition;

  /// Posture Lightness.
  final AnalyticsAvatarScore postureLightness;

  /// Coat Luster.
  final AnalyticsAvatarScore coatLuster;

  /// Mental Vitality.
  final AnalyticsAvatarScore mentalVitality;

  /// Zen Aura (four-dimension balance).
  final AnalyticsAvatarScore zenAura;

  /// Confirmed stage 1-5, or `null` when not enough data is known.
  final int? stage;

  /// Domain-defined four-dimension balance; defaults to [zenAura] semantics
  /// in M-AV-01 components when omitted by the domain.
  final AnalyticsAvatarScore? fourDimensionBalance;

  /// Optional hydration pillar used by the domain, if exposed.
  final AnalyticsAvatarScore? hydration;

  /// Local date as of which the domain state was evaluated.
  final LocalDate? asOfLocalDate;
}

/// Approved D-08 active-goal progress output consumed by M-GOAL-01.
///
/// `progress` is the domain-computed ratio (0-1); analytics never computes it
/// from current/target. Missing optional fields fall back to the current
/// active goal row for display metadata.
final class AnalyticsGoalProgress {
  /// Creates a goal progress domain output.
  const AnalyticsGoalProgress({
    required this.goalId,
    required this.progress,
    this.currentValue,
    this.targetValue,
    this.period,
    this.periodStart,
    this.periodEnd,
    this.metricKey,
    this.unit,
    this.status = GoalStatus.active,
    this.reasonCode,
  });

  /// Active goal row ID.
  final int goalId;

  /// Domain progress ratio 0-1, or `null` when the underlying metric/domain
  /// is not evaluable.
  final double? progress;

  /// Domain-maintained current value.
  final double? currentValue;

  /// Goal target value.
  final double? targetValue;

  /// Period token (`day`, `week`, `month`).
  final String? period;

  /// Local period start.
  final LocalDate? periodStart;

  /// Local period end.
  final LocalDate? periodEnd;

  /// P1.10 metric ID or D-06 domain key.
  final String? metricKey;

  /// Target unit label, when the goal carries one.
  final String? unit;

  /// Lifecycle state (active to be reportable).
  final GoalStatus status;

  /// Optional stable reason when progress is unknown.
  final String? reasonCode;
}

/// Canonical exercise-to-muscle-group mapping used by M-WRK-03.
///
/// The mapping comes from the Exercise Scientist's canonical taxonomy
/// (`ExerciseTaxonomyRepository`); analytics never derives groups from names.
final class AnalyticsExerciseMapping {
  /// Creates an exercise mapping.
  const AnalyticsExerciseMapping({
    required this.exerciseId,
    required this.targetGroupIds,
    required this.supportingGroupIds,
  });

  /// Canonical exercise ID.
  final String exerciseId;

  /// Canonical group IDs with a 1.0 target contribution.
  final Set<String> targetGroupIds;

  /// Canonical group IDs with a 0.6/0.3 supporting contribution.
  final Set<String> supportingGroupIds;
}

/// Read-only domain output port for analytics.
///
/// Defaults return `null`/the stored recovery score so the engine stays
/// read-only and tests can override only the outputs they need:
///
/// - P2.5 economy domain: override [readBalance] and [readScoreboard];
/// - P2.4 avatar domain: override [readAvatarState];
/// - P2.8 goals domain: override [readActiveGoal];
/// - P2.3 recovery domain: override [recoveryScoreFor] if it computes scores
///   outside the stored `sleep_logs.recovery_score` cache;
/// - P1.12 taxonomy adapter: override [readExerciseMapping].
class AnalyticsDomainOutputs {
  /// Creates the default adapter (no external domain outputs available).
  const AnalyticsDomainOutputs();

  /// D-07 ledger balance through [through] (inclusive), or `null` when the
  /// economy domain/ledger is unavailable.
  Future<ZenLedgerBalance?> readBalance({required LocalDate through}) async =>
      null;

  /// D-07 scoreboard/workout streak as of [today], or `null` when unavailable.
  Future<ZenScoreboard?> readScoreboard({required LocalDate today}) async =>
      null;

  /// D-06/D-08 avatar state as of [asOf], or `null` when no state exists.
  Future<AnalyticsAvatarState?> readAvatarState({
    required LocalDate asOf,
  }) async => null;

  /// D-08 active goal progress as of [today], or `null` when no active goal
  /// / domain output exists.
  Future<AnalyticsGoalProgress?> readActiveGoal({
    required LocalDate today,
  }) async => null;

  /// Stored D-08 recovery domain output for one sleep night. The default
  /// consumes `sleep_logs.recovery_score`; it never recomputes the formula.
  double? recoveryScoreFor(AnalyticsSleepRow night) => night.recoveryScore;

  /// Canonical taxonomy mapping for [exerciseId], or `null` when unresolved.
  Future<AnalyticsExerciseMapping?> readExerciseMapping(
    String exerciseId,
  ) async => null;
}
