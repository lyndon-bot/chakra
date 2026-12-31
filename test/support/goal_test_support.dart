import 'package:zen_monkey/data/repositories/goal_repository.dart';
import 'package:zen_monkey/data/repositories/local_day.dart';
import 'package:zen_monkey/domain/goals/goal_metric.dart';
import 'package:zen_monkey/domain/goals/goal_periods.dart';
import 'package:zen_monkey/domain/goals/goal_service.dart';

/// Scripted goals metric evaluator for deterministic tests.
///
/// It records every request (type, metric key, period, evaluation date) and
/// returns a configured reading. It never computes a metric formula.
class ScriptedGoalMetricEvaluator implements GoalMetricEvaluator {
  ScriptedGoalMetricEvaluator({
    Map<String, GoalMetricReading>? readings,
    this.onEvaluate,
  }) : readings = readings ?? {};

  /// Reading keyed by metric key.
  final Map<String, GoalMetricReading> readings;

  /// Optional dynamic evaluation callback.
  GoalMetricReading Function(GoalMetricRequest request)? onEvaluate;

  /// All requests received, in order.
  final List<GoalMetricRequest> requests = [];

  @override
  Future<GoalMetricReading> evaluate(GoalMetricRequest request) async {
    requests.add(request);
    final callback = onEvaluate;
    if (callback != null) return callback(request);
    return readings[request.metricKey] ??
        const GoalMetricReading.unknown('no_data');
  }
}

/// Builds a validated goal definition with sensible test defaults.
GoalDefinition goalDefinition({
  GoalType type = GoalType.habit,
  String title = 'Test goal',
  String metricKey = 'M-HYD-01',
  double targetValue = 5,
  String? unit = 'days',
  GoalPeriodType period = GoalPeriodType.week,
  GoalRecurrence recurrence = GoalRecurrence.once,
}) {
  return GoalDefinition(
    type: type,
    title: title,
    metricKey: metricKey,
    targetValue: targetValue,
    unit: unit,
    period: period,
    recurrence: recurrence,
  );
}

/// Creates a fixed local-day service at noon UTC on [localDate].
LocalDayService fixedGoalDay(LocalDate localDate) {
  return _FixedGoalDay(
    DateTime.utc(localDate.year, localDate.month, localDate.day, 12),
    localDate,
  );
}

final class _FixedGoalDay implements LocalDayService {
  _FixedGoalDay(this.instantUtc, this.localDate);

  final DateTime instantUtc;
  final LocalDate localDate;

  @override
  DateTime nowUtc() => instantUtc;

  @override
  LocalDate localDateAt(DateTime utcInstant) => localDate;
}
