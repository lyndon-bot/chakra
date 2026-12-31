/// Neutral, non-medical copy and formatting helpers for the P2.8 goals UI.
///
/// All values shown here come from domain read models; these helpers only
/// format dates/numbers and map stable reason/validation codes to calm,
/// non-punitive copy. No calorie, body-weight, causal, medical, or guilt
/// language is produced.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/goal_repository.dart';
import '../../data/repositories/local_day.dart';
import '../../domain/goals/goal_metric.dart';
import '../../domain/goals/goal_periods.dart';
import '../../domain/goals/goal_progress.dart';

/// Copy/formatting helpers for goal screens.
abstract final class GoalFormat {
  const GoalFormat._();

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _monthsLong = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const Map<String, String> _avatarLabels = {
    GoalMetricCatalog.zenStability: 'Zen Stability',
    'zen_aura': 'Zen Aura',
    'muscle_definition': 'Muscle Definition',
    'posture_lightness': 'Posture Lightness',
    'coat_luster': 'Coat Luster',
    'mental_vitality': 'Mental Vitality',
  };

  /// Human-readable goal type.
  static String typeLabel(GoalType type) => switch (type) {
    GoalType.habit => 'Habit',
    GoalType.trend => 'Trend',
    GoalType.balance => 'Balance',
  };

  /// Short neutral description of the goal type.
  static String typeDescription(GoalType type) => switch (type) {
    GoalType.habit => 'Count something you log during the period.',
    GoalType.trend => 'Reach a level on a supported metric or avatar level.',
    GoalType.balance => 'Reach a Zen Stability level.',
  };

  /// Human-readable period label.
  static String periodLabel(GoalPeriodType period) => switch (period) {
    GoalPeriodType.day => 'Day',
    GoalPeriodType.week => 'Week',
    GoalPeriodType.month => 'Month',
  };

  /// Human-readable recurrence label.
  static String recurrenceLabel(GoalRecurrence recurrence) =>
      switch (recurrence) {
        GoalRecurrence.once => 'Once',
        GoalRecurrence.periodic => 'Each period',
      };

  /// Human-readable status label.
  static String statusLabel(GoalStatus status) => switch (status) {
    GoalStatus.active => 'Active',
    GoalStatus.completed => 'Completed',
    GoalStatus.archived => 'Archived',
  };

  /// Human-readable metric label for a goal metric key.
  static String metricLabel(String? metricKey) {
    if (metricKey == null || metricKey.isEmpty) return 'No metric';
    final avatar = _avatarLabels[metricKey];
    if (avatar != null) return avatar;
    final spec = AnalyticsMetricRegistry.byId[metricKey];
    return spec?.name ?? metricKey;
  }

  /// Short unit label for display.
  static String unitLabel(String? unit) {
    if (unit == null || unit.isEmpty) return '';
    return unit;
  }

  /// Formats a finite number without unnecessary trailing `.0`.
  static String formatValue(double? value) {
    if (value == null || !value.isFinite) return '—';
    if (value == value.roundToDouble()) return value.toInt().toString();
    final fixed = value.toStringAsFixed(1);
    return fixed.endsWith('.0') ? fixed.substring(0, fixed.length - 2) : fixed;
  }

  /// Formats a value with an optional unit label.
  static String formatWithUnit(double? value, String? unit) {
    final label = unitLabel(unit);
    final formatted = formatValue(value);
    if (label.isEmpty || formatted == '—') return formatted;
    return '$formatted $label';
  }

  /// Formats a 0–1 progress ratio as a percentage.
  static String formatPercent(double? ratio) {
    if (ratio == null || !ratio.isFinite) return '—';
    final percent = ratio * 100;
    if ((percent - percent.roundToDouble()).abs() < 0.05) {
      return '${percent.round()}%';
    }
    return '${percent.toStringAsFixed(1)}%';
  }

  /// Formats a local date as `Dec 30, 2026`.
  static String dateLabel(LocalDate date) =>
      '${_months[date.month - 1]} ${date.day}, ${date.year}';

  /// Formats a natural period range.
  static String periodRangeLabel(GoalPeriodBounds bounds) {
    switch (bounds.type) {
      case GoalPeriodType.day:
        return dateLabel(bounds.start);
      case GoalPeriodType.week:
        return '${dateLabel(bounds.start)} – ${dateLabel(bounds.end)}';
      case GoalPeriodType.month:
        return '${_monthsLong[bounds.start.month - 1]} ${bounds.start.year}';
    }
  }

  /// Formats a goal period from its stored fields/bounds.
  static String goalPeriodLabel(GoalProgressSnapshot snapshot) {
    final bounds = snapshot.periodBounds;
    if (bounds != null) return periodRangeLabel(bounds);
    return 'Period not set';
  }

  /// Neutral copy for an unknown/invalid progress reason token.
  static String reasonCopy(String? reason) {
    switch (reason) {
      case null:
        return '';
      case 'invalid_goal':
        return 'This goal needs a valid metric, target value, and period '
            'before progress can be shown.';
      case 'rollover_pending':
        return 'This goal is ready for the current period. Refresh or reopen '
            'Goals to move it forward.';
      case 'period_not_started':
        return 'This goal period has not started yet in the local calendar.';
      case 'progress_not_recorded':
        return 'No progress value was recorded for this goal.';
      case 'no_data':
      case 'empty':
        return 'No qualifying manual logs yet in this period.';
      case 'insufficient_data':
        return 'Not enough local data yet for this period.';
      case 'source_unreadable':
      case 'metric_unavailable':
        return 'Progress is not available from local data right now.';
      case 'no_target':
        return 'A current profile target is needed before this can be measured.';
      case 'no_goal':
        return 'No active goal.';
      case 'no_avatar_state':
        return 'Zen Stability is not available yet. Recent manual logs are '
            'needed to build it.';
      case 'incomplete_dimensions':
      case 'no_recovery_scores':
      case 'no_color_tags':
      case 'no_water_days':
      case 'no_ratings':
      case 'no_loaded_sets':
        return 'More complete manual logs are needed before this can be '
            'measured.';
      case 'historical_state_unavailable':
        return 'The level at the end of that period is not stored in this '
            'local history.';
      default:
        return 'Progress is not available yet.';
    }
  }

  /// Neutral copy for goal validation/domain error codes.
  static String validationMessage(String code) {
    switch (code) {
      case 'goal_title_required':
        return 'Add a short title for this goal.';
      case 'goal_target_positive':
        return 'Enter a target value greater than zero.';
      case 'goal_metric_required':
      case 'goal_metric_invalid':
        return 'Choose a metric that matches the goal type.';
      case 'active_goal_exists':
        return 'Only one goal can be active at a time. Edit or archive the '
            'active goal first.';
      case 'goal_not_active':
        return 'Completed or archived goals cannot be reopened. Create a new '
            'goal instead.';
      case 'goal_not_found':
        return 'This goal is no longer available locally.';
      case 'goal_period_order_invalid':
      case 'goal_period_invalid':
        return 'Choose a valid period for this goal.';
      default:
        return 'Could not save this goal. Check the fields and try again.';
    }
  }
}
