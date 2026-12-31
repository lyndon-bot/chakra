/// Presentation formatting for P2.7 chart values, windows, coverage, and
/// accessibility labels.
///
/// Formatting reads metric precision/unit metadata from the P2.10 registry and
/// localizes chrome through [ChartCopy]. It never derives metric values,
/// coverage ratios, baselines, or domain scores; those are copied from engine
/// insights.
library;

import 'dart:math' as math;

import '../../analytics/analytics.dart';
import '../../data/repositories/local_day.dart';
import 'chart_copy.dart';
import 'chart_data.dart';

const _monthsEn = [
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

const _monthsEs = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

/// Formats a number with the metric's display precision and locale separator.
String formatChartNumber(num value, int decimals, ChartCopy copy) {
  final safeDecimals = decimals < 0 ? 0 : decimals;
  var text = value.toDouble().toStringAsFixed(safeDecimals);
  if (text == '-0' || (text.startsWith('-0.') && double.parse(text) == 0)) {
    text = text.substring(1);
  }
  if (copy.usesCommaDecimal) {
    text = text.replaceAll('.', ',');
  }
  return text;
}

/// Formats a metric value using the P2.10 registry's display precision/unit.
String formatChartMetricValue(
  num value,
  String metricId,
  ChartCopy copy, {
  bool includeUnit = true,
}) {
  final spec = AnalyticsMetricRegistry.byId[metricId];
  final decimals = spec?.displayDecimalPlaces ?? 1;
  final number = formatChartNumber(value, decimals, copy);
  if (!includeUnit || spec == null) return number;
  final unit = copy.unitLabel(spec.unit);
  return unit.isEmpty ? number : '$number $unit';
}

/// Formats one local-date window range for display (EN/ES).
String formatChartWindow(
  AnalyticsWindow window,
  ChartCopy copy, {
  bool includePartial = false,
}) {
  final range = _formatRange(window.start, window.end, copy);
  if (includePartial && window.partial) {
    return '$range · ${copy.text('charts.partial')}';
  }
  return range;
}

/// Formats a short axis label for one window/point.
String formatChartPointAxisLabel(AnalyticsInsight insight, ChartCopy copy) {
  final end = insight.window.end;
  if (insight.window.grain == AnalyticsGrain.month) {
    return _formatMonthYear(end, copy);
  }
  if (insight.window.grain == AnalyticsGrain.day ||
      insight.window.grain == AnalyticsGrain.rolling7 ||
      insight.window.grain == AnalyticsGrain.week) {
    return _formatMonthDay(end, copy);
  }
  return _formatMonthDay(end, copy);
}

/// Formats engine coverage as observed/expected plus localized status.
String formatChartCoverage(AnalyticsCoverage coverage, ChartCopy copy) {
  final observed = coverage.observed;
  final expected = coverage.expected;
  String? detail;
  if (coverage.mode == AnalyticsCoverageMode.calendar &&
      observed != null &&
      expected != null) {
    final unit = copy.text('charts.coverage.calendarUnit');
    detail = copy.usesCommaDecimal
        ? '$observed de $expected $unit'
        : '$observed of $expected $unit';
  } else if (coverage.mode == AnalyticsCoverageMode.records &&
      observed != null &&
      expected != null) {
    final unit = copy.text('charts.coverage.recordsUnit');
    detail = copy.usesCommaDecimal
        ? '$observed de $expected $unit'
        : '$observed of $expected $unit';
  }
  final status = copy.coverageStatusLabel(coverage.status);
  return detail == null ? status : '$detail · $status';
}

/// Formats the engine's current display state/reason as neutral copy.
String formatChartStateMessage(AnalyticsInsight insight, ChartCopy copy) {
  return chartStateMessage(insight.displayState, insight.reasonCode, copy);
}

/// Formats a display state/reason pair as neutral chart copy.
String chartStateMessage(
  AnalyticsDisplayState state,
  String? reasonCode,
  ChartCopy copy,
) {
  return _stateMessageFor(state, reasonCode, copy);
}

/// Formats a personal target, when one is attached to the insight.
String formatChartTarget(AnalyticsTarget? target, ChartCopy copy) {
  if (target == null) return '';
  final decimals = _targetDecimals(target);
  final unit = copy.unitLabel(target.unit);
  String number(num value) => formatChartNumber(value, decimals, copy);
  String withUnit(String value) => unit.isEmpty ? value : '$value $unit';
  if (target.kind == 'range' && target.min != null && target.max != null) {
    return withUnit('${number(target.min!)}–${number(target.max!)}');
  }
  if (target.value != null) {
    return withUnit(number(target.value!));
  }
  return '';
}

/// Builds an accessible summary for one insight-based chart.
String chartInsightSemantics(
  AnalyticsInsight insight,
  ChartCopy copy, {
  required String title,
}) {
  final parts = <String>[
    title,
    '${copy.text('charts.metric')}: ${copy.metricLabel(insight.metricId)}',
    '${copy.text('charts.window')}: ${formatChartWindow(insight.window, copy)}',
  ];
  if (insight.value != null) {
    parts.add(
      '${copy.text('charts.current')}: '
      '${formatChartMetricValue(insight.value!, insight.metricId, copy)}',
    );
  }
  final baseline = insight.baseline;
  if (baseline != null) {
    parts.add(
      '${copy.text('charts.previous')}: '
      '${formatChartMetricValue(baseline.value, insight.metricId, copy)}',
    );
  }
  if (insight.direction != null) {
    parts.add(copy.directionLabel(insight.direction!));
  }
  if (insight.target != null) {
    final target = formatChartTarget(insight.target, copy);
    if (target.isNotEmpty) {
      parts.add('${copy.text('charts.target')}: $target');
    }
  }
  parts.add(
    '${copy.text('charts.coverage')}: '
    '${formatChartCoverage(insight.coverage, copy)}',
  );
  if (insight.window.partial) {
    parts.add(copy.text('charts.partial'));
  }
  final stateMessage = formatChartStateMessage(insight, copy);
  if (stateMessage.isNotEmpty) parts.add(stateMessage);
  return parts.join('. ');
}

/// Builds an accessible summary for the muscle heatmap.
String muscleHeatmapSemantics(MuscleHeatmapData data, ChartCopy copy) {
  final names = {for (final group in data.groups) group.id: group.displayName};
  String listing(List<String> ids) =>
      ids.map((id) => names[id] ?? id).join(', ');
  final parts = <String>[
    copy.text('charts.heatmap.title'),
    '${copy.text('charts.metric')}: ${copy.metricLabel(data.metricId)}',
    '${copy.text('charts.window')}: ${formatChartWindow(data.window, copy)}',
  ];
  if (data.value != null) {
    parts.add(
      '${copy.text('charts.value')}: '
      '${formatChartMetricValue(data.value!, data.metricId, copy)}',
    );
  }
  if (data.targetGroupIds.isNotEmpty) {
    parts.add(
      '${copy.heatmapStateLabel(MuscleHeatmapGroupState.target)}: '
      '${listing(data.targetGroupIds)}',
    );
  }
  if (data.supportingGroupIds.isNotEmpty) {
    parts.add(
      '${copy.heatmapStateLabel(MuscleHeatmapGroupState.supporting)}: '
      '${listing(data.supportingGroupIds)}',
    );
  }
  if (!data.hasResolvedGroups) {
    final message = _stateMessageFor(data.displayState, data.reasonCode, copy);
    if (message.isNotEmpty) parts.add(message);
  }
  if (data.unresolvedEntries != null && data.unresolvedEntries! > 0) {
    parts.add(copy.heatmapUnresolved(data.unresolvedEntries!));
  }
  if (data.displayState == AnalyticsDisplayState.insufficientData &&
      data.hasResolvedGroups) {
    parts.add(copy.text('charts.heatmap.insufficientMessage'));
  }
  parts.add(
    '${copy.text('charts.coverage')}: '
    '${formatChartCoverage(data.coverage, copy)}',
  );
  if (data.window.partial) parts.add(copy.text('charts.partial'));
  return parts.join('. ');
}

/// Builds an accessible summary for the four-dimension radar.
String radarSemantics(DimensionRadarData data, ChartCopy copy) {
  final parts = <String>[
    copy.text('charts.radar.title'),
    '${copy.text('charts.metric')}: ${copy.metricLabel(data.metricId)}',
    '${copy.text('charts.window')}: ${formatChartWindow(data.window, copy)}',
  ];
  if (data.value != null) {
    parts.add(
      '${copy.text('charts.radar.zenStability')}: '
      '${formatChartMetricValue(data.value!, data.metricId, copy)}',
    );
  }
  for (final dimension in data.dimensions) {
    final value = dimension.value;
    parts.add(
      '${copy.radarDimensionLabel(dimension.key)}: '
      '${value == null ? copy.text('charts.radar.unknownValue') : '${formatChartNumber(value, 1, copy)} / 100'}',
    );
  }
  final stateMessage = _stateMessageFor(
    data.displayState,
    data.reasonCode,
    copy,
  );
  if (stateMessage.isNotEmpty &&
      data.displayState != AnalyticsDisplayState.ready) {
    parts.add(stateMessage);
  }
  parts.add(
    '${copy.text('charts.coverage')}: '
    '${formatChartCoverage(data.coverage, copy)}',
  );
  if (data.window.partial) parts.add(copy.text('charts.partial'));
  return parts.join('. ');
}

/// Builds an accessible summary for the trend line chart.
String trendSemantics(TrendChartData data, ChartCopy copy) {
  final latest = data.latest.insight;
  final title =
      '${copy.metricLabel(data.metricId)} · '
      '${copy.grainLabel(data.grain)}';
  return chartInsightSemantics(latest, copy, title: title);
}

/// Builds an accessible summary for the comparison bar chart.
String comparisonSemantics(ComparisonBarData data, ChartCopy copy) {
  final title =
      '${copy.metricLabel(data.metricId)} · '
      '${copy.grainLabel(data.window.grain)}';
  final parts = <String>[
    title,
    '${copy.text('charts.metric')}: ${copy.metricLabel(data.metricId)}',
    '${copy.text('charts.window')}: ${formatChartWindow(data.window, copy)}',
  ];
  if (data.currentValue != null) {
    parts.add(
      '${copy.text('charts.current')}: '
      '${formatChartMetricValue(data.currentValue!, data.metricId, copy)}',
    );
  }
  if (data.baselineValue != null) {
    parts.add(
      '${copy.text('charts.previous')}: '
      '${formatChartMetricValue(data.baselineValue!, data.metricId, copy)}',
    );
  }
  if (data.direction != null) {
    parts.add(copy.directionLabel(data.direction!));
  }
  if (data.target != null) {
    final target = formatChartTarget(data.target, copy);
    if (target.isNotEmpty) parts.add('${copy.text('charts.target')}: $target');
  }
  parts.add(
    '${copy.text('charts.coverage')}: '
    '${formatChartCoverage(data.coverage, copy)}',
  );
  if (data.window.partial) parts.add(copy.text('charts.partial'));
  final stateMessage = _stateMessageFor(
    data.displayState,
    data.reasonCode,
    copy,
  );
  if (stateMessage.isNotEmpty &&
      (data.currentValue == null ||
          data.displayState != AnalyticsDisplayState.ready)) {
    parts.add(stateMessage);
  }
  return parts.join('. ');
}

/// Y-axis bounds/interval chosen only for readable chart ticks.
final class ChartAxisScale {
  /// Creates an axis scale.
  const ChartAxisScale({required this.maxY, required this.interval});

  /// Top of the y-axis.
  final double maxY;

  /// Distance between y-axis ticks.
  final double interval;
}

/// Computes an honest non-negative axis scale with readable tick spacing.
ChartAxisScale chartAxisScale({
  required double? maxValue,
  required int decimalPlaces,
}) {
  final value = maxValue ?? 0;
  final minimalStep = decimalPlaces <= 0
      ? 1.0
      : math.pow(10, -decimalPlaces).toDouble();
  if (!value.isFinite || value <= 0) {
    return ChartAxisScale(maxY: minimalStep * 4, interval: minimalStep);
  }
  final rawStep = value / 4;
  final magnitude = math
      .pow(10, (math.log(rawStep) / math.ln10).floor())
      .toDouble();
  final fraction = rawStep / magnitude;
  final niceFraction = switch (fraction) {
    <= 1 => 1.0,
    <= 2 => 2.0,
    <= 2.5 => 2.5,
    <= 5 => 5.0,
    _ => 10.0,
  };
  var step = niceFraction * magnitude;
  if (step < minimalStep) step = minimalStep;
  var maxY = step * (value / step).ceil();
  if (maxY <= 0) maxY = step * 4;
  return ChartAxisScale(maxY: maxY, interval: step);
}

String _stateMessageFor(
  AnalyticsDisplayState state,
  String? reasonCode,
  ChartCopy copy,
) {
  return switch (state) {
    AnalyticsDisplayState.ready => '',
    AnalyticsDisplayState.noBaseline => copy.text('charts.state.noBaseline'),
    AnalyticsDisplayState.empty => copy.text('charts.state.empty'),
    AnalyticsDisplayState.insufficientData =>
      reasonCode == null
          ? copy.text('charts.state.insufficient')
          : copy.reasonMessage(reasonCode),
  };
}

int _targetDecimals(AnalyticsTarget target) {
  final metricId = target.metricId;
  if (metricId != null) {
    final spec = AnalyticsMetricRegistry.byId[metricId];
    if (spec != null) return spec.displayDecimalPlaces;
  }
  return switch (target.unit) {
    'minutes' ||
    'cups' ||
    'kg' ||
    'sessions' ||
    'groups' ||
    'days' ||
    'meals' ||
    'nights' ||
    'coins' ||
    'ordinal_average' => 0,
    _ => 1,
  };
}

String _formatRange(LocalDate start, LocalDate end, ChartCopy copy) {
  final spanish = copy.usesCommaDecimal;
  if (start == end) {
    return _formatFullDate(start, copy);
  }
  final sameYear = start.year == end.year;
  final sameMonth = sameYear && start.month == end.month;
  if (sameMonth) {
    final month = _month(start.month, spanish);
    return spanish
        ? '${start.day}–${end.day} $month ${end.year}'
        : '$month ${start.day}–${end.day}, ${end.year}';
  }
  if (sameYear) {
    if (spanish) {
      return '${start.day} ${_month(start.month, true)} – '
          '${end.day} ${_month(end.month, true)} ${end.year}';
    }
    return '${_month(start.month, false)} ${start.day} – '
        '${_month(end.month, false)} ${end.day}, ${end.year}';
  }
  return '${_formatFullDate(start, copy)} – ${_formatFullDate(end, copy)}';
}

String _formatFullDate(LocalDate date, ChartCopy copy) {
  final spanish = copy.usesCommaDecimal;
  final month = _month(date.month, spanish);
  return spanish
      ? '${date.day} $month ${date.year}'
      : '$month ${date.day}, ${date.year}';
}

String _formatMonthDay(LocalDate date, ChartCopy copy) {
  final spanish = copy.usesCommaDecimal;
  final month = _month(date.month, spanish);
  return spanish ? '${date.day} $month' : '$month ${date.day}';
}

String _formatMonthYear(LocalDate date, ChartCopy copy) {
  final spanish = copy.usesCommaDecimal;
  final month = _month(date.month, spanish);
  return spanish ? '$month ${date.year}' : '$month ${date.year}';
}

String _month(int month, bool spanish) {
  final index = month - 1;
  if (index < 0 || index >= 12) return '$month';
  return spanish ? _monthsEs[index] : _monthsEn[index];
}
