/// Goal metric binding catalog and P2.10-backed metric evaluator.
///
/// The goals domain never reimplements D-06/D-08 or P1.10 formulas. It maps a
/// goal's `metric_key` to an approved output:
///
/// - **habit** goals read a P1.10 count metric over the goal's natural period
///   (`grain = day/week/month`, anchored at the evaluation date);
/// - **trend** goals read a D-06 avatar level key or an approved P1.10 numeric
///   metric at its default analytics grain, anchored at the evaluation date
///   ("latest approved level");
/// - **balance** goals read the D-06 Zen Stability level.
///
/// D-06 level keys are consumed through the `AnalyticsDomainOutputs` avatar
/// adapter; P1.10 metric IDs are consumed through `AnalyticsEngine`. Unknown
/// or insufficient outputs stay unknown with a stable reason and are never
/// zero-filled.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/repositories.dart';
import 'goal_periods.dart';

/// Canonical goal metric keys and type bindings for v1.0.
///
/// v1.0 supports at-least targets only, so metrics whose approved improvement
/// sign is `down` (currently M-NUT-03) are not offered as goals. M-GOAL-01 is
/// self-referential and M-COV-01 is meta coverage; both are excluded. M-AV-01
/// is represented by the D-06 avatar level keys instead.
abstract final class GoalMetricCatalog {
  /// D-06 Zen Stability key (the v1.0 balance goal metric).
  static const String zenStability = 'zen_stability';

  /// D-06 dimension/Aura/Stability keys usable by trend goals (and balance).
  static const List<String> avatarKeys = [
    zenStability,
    'zen_aura',
    'muscle_definition',
    'posture_lightness',
    'coat_luster',
    'mental_vitality',
  ];

  /// P1.10 count metrics accepted for habit goals (D-08 examples plus the
  /// distinct canonical muscle-group count, which is also a count metric).
  static const List<String> habitMetricIds = [
    'M-WRK-01',
    'M-WRK-02',
    'M-WRK-03',
    'M-SLP-01',
    'M-NUT-02',
    'M-HYD-01',
  ];

  static const Set<String> _excludedTrendMetrics = {
    'M-GOAL-01',
    'M-COV-01',
    'M-AV-01',
    'M-NUT-03',
  };

  /// Approved P1.10 numeric metrics usable by trend goals.
  static final List<String> trendMetricIds = List.unmodifiable([
    for (final id in AnalyticsMetricRegistry.metricIds)
      if (!_excludedTrendMetrics.contains(id)) id,
  ]);

  /// All metric keys allowed for [type], in a stable display order.
  static List<String> allowedMetricKeys(GoalType type) {
    switch (type) {
      case GoalType.habit:
        return List.unmodifiable(habitMetricIds);
      case GoalType.trend:
        return List.unmodifiable([...avatarKeys, ...trendMetricIds]);
      case GoalType.balance:
        return const [zenStability];
    }
  }

  /// Whether [metricKey] is a valid binding for [type].
  static bool isValidFor(GoalType type, String? metricKey) {
    if (metricKey == null || metricKey.isEmpty) return false;
    switch (type) {
      case GoalType.habit:
        return habitMetricIds.contains(metricKey);
      case GoalType.trend:
        return avatarKeys.contains(metricKey) ||
            trendMetricIds.contains(metricKey);
      case GoalType.balance:
        return metricKey == zenStability;
    }
  }

  /// Whether [metricKey] is a D-06 avatar level key.
  static bool isAvatarKey(String? metricKey) =>
      metricKey != null && avatarKeys.contains(metricKey);

  /// Default user-visible unit for [metricKey], or `null` when unknown.
  ///
  /// Unit labels are display defaults only; the stored goal unit remains
  /// editable by the user.
  static String? defaultUnitFor(String? metricKey) {
    if (metricKey == null) return null;
    if (avatarKeys.contains(metricKey)) return 'points';
    final spec = AnalyticsMetricRegistry.byId[metricKey];
    if (spec == null) return null;
    return switch (spec.unit) {
      'domain_points' => 'points',
      'colors_per_meal' => 'colors',
      'ordinal_average' => 'rating',
      final unit => unit,
    };
  }
}

/// One goals-domain metric evaluation request.
final class GoalMetricRequest {
  /// Creates a request for one active/ended goal evaluation.
  const GoalMetricRequest({
    required this.type,
    required this.metricKey,
    required this.period,
    required this.evaluationDate,
  });

  /// Goal type.
  final GoalType type;

  /// P1.10 metric ID or D-06 avatar key.
  final String? metricKey;

  /// Natural goal period used as the habit metric grain.
  final GoalPeriodType? period;

  /// Local date at which to evaluate (today or the ended period's `period_end`).
  final LocalDate evaluationDate;
}

/// A domain-evaluated metric reading.
///
/// [value] is `null` when the underlying metric/domain is unknown; [reason]
/// then carries a stable token. Null is never treated as zero.
final class GoalMetricReading {
  /// Creates a known reading.
  const GoalMetricReading.known(double this.value, {this.unit}) : reason = null;

  /// Creates an explicitly unknown reading.
  const GoalMetricReading.unknown(this.reason, {this.unit}) : value = null;

  /// Known numeric value, or `null` when unknown.
  final double? value;

  /// Optional display unit suggested by the approved metric source.
  final String? unit;

  /// Stable reason token when [value] is `null`.
  final String? reason;

  /// Whether the reading is known.
  bool get isKnown => value != null && value!.isFinite;
}

/// Read-only metric evaluator boundary consumed by the goals domain.
abstract interface class GoalMetricEvaluator {
  /// Evaluates one goal metric binding at [GoalMetricRequest.evaluationDate].
  Future<GoalMetricReading> evaluate(GoalMetricRequest request);
}

/// Production adapter from goals to the P2.10 analytics engine and D-06
/// domain output.
final class AnalyticsGoalMetricEvaluator implements GoalMetricEvaluator {
  /// Creates the evaluator over the P2.10 engine.
  ///
  /// [avatarOutputs] defaults to the engine's injected domain outputs; the
  /// adapter only calls `readAvatarState`/`readAvatarState`-backed outputs and
  /// never recomputes a D-06 score.
  AnalyticsGoalMetricEvaluator({
    required AnalyticsEngine engine,
    AnalyticsDomainOutputs? avatarOutputs,
  }) : _engine = engine,
       _avatarOutputs = avatarOutputs ?? engine.domainOutputs;

  final AnalyticsEngine _engine;
  final AnalyticsDomainOutputs _avatarOutputs;

  @override
  Future<GoalMetricReading> evaluate(GoalMetricRequest request) async {
    final key = request.metricKey;
    if (key == null || key.isEmpty) {
      return const GoalMetricReading.unknown('invalid_goal');
    }
    if (!GoalMetricCatalog.isValidFor(request.type, key)) {
      return const GoalMetricReading.unknown('invalid_goal');
    }
    if (GoalMetricCatalog.isAvatarKey(key)) {
      return _avatarReading(key, request.evaluationDate);
    }
    AnalyticsGrain? grain;
    if (request.type == GoalType.habit) {
      final period = request.period;
      if (period == null) {
        return const GoalMetricReading.unknown('invalid_goal');
      }
      grain = switch (period) {
        GoalPeriodType.day => AnalyticsGrain.day,
        GoalPeriodType.week => AnalyticsGrain.week,
        GoalPeriodType.month => AnalyticsGrain.month,
      };
    }
    try {
      final insight = await _engine.queryMetric(
        metricId: key,
        grain: grain,
        today: request.evaluationDate,
      );
      final reportable =
          insight.displayState == AnalyticsDisplayState.ready ||
          insight.displayState == AnalyticsDisplayState.noBaseline;
      if (reportable && insight.value != null && insight.value!.isFinite) {
        return GoalMetricReading.known(
          insight.value!.toDouble(),
          unit: insight.unit,
        );
      }
      final reason =
          insight.reasonCode ??
          switch (insight.displayState) {
            AnalyticsDisplayState.empty => 'no_data',
            AnalyticsDisplayState.insufficientData => 'insufficient_data',
            AnalyticsDisplayState.noBaseline => 'insufficient_data',
            AnalyticsDisplayState.ready => 'invalid_goal',
          };
      return GoalMetricReading.unknown(reason, unit: insight.unit);
    } catch (_) {
      return const GoalMetricReading.unknown('metric_unavailable');
    }
  }

  Future<GoalMetricReading> _avatarReading(
    String key,
    LocalDate evaluationDate,
  ) async {
    try {
      final state = await _avatarOutputs.readAvatarState(asOf: evaluationDate);
      if (state == null) {
        return const GoalMetricReading.unknown(
          'no_avatar_state',
          unit: 'points',
        );
      }
      final asOf = state.asOfLocalDate;
      if (asOf != null && evaluationDate.isBefore(asOf)) {
        // The persisted domain output is newer than the historical evaluation
        // date; the level at that past date is not stored in v1.0.
        return const GoalMetricReading.unknown(
          'historical_state_unavailable',
          unit: 'points',
        );
      }
      final score = switch (key) {
        GoalMetricCatalog.zenStability => state.zenStability,
        'zen_aura' => state.zenAura,
        'muscle_definition' => state.muscleDefinition,
        'posture_lightness' => state.postureLightness,
        'coat_luster' => state.coatLuster,
        'mental_vitality' => state.mentalVitality,
        _ => null,
      };
      if (score == null) {
        return const GoalMetricReading.unknown('invalid_goal', unit: 'points');
      }
      if (score.isKnown && score.score != null && score.score!.isFinite) {
        return GoalMetricReading.known(score.score!, unit: 'points');
      }
      return GoalMetricReading.unknown(
        score.reason ?? 'incomplete_dimensions',
        unit: 'points',
      );
    } catch (_) {
      return const GoalMetricReading.unknown(
        'source_unreadable',
        unit: 'points',
      );
    }
  }
}
