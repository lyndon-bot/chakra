/// Formatting and accessible-summary helpers for P2.11 insights.
///
/// Formatting reads precision/unit metadata from the P2.10 registry and
/// localized chrome from [InsightCopy]. All metric values, windows, baselines,
/// coverage, and directions are copied from engine outputs; nothing is
/// recomputed here.
library;

import '../../analytics/analytics.dart';
import '../../data/repositories/local_day.dart';
import 'insight_copy.dart';
import 'insight_data.dart';

/// Formats a number with the metric's display precision and locale separator.
String formatInsightNumber(num value, int decimals, InsightCopy copy) {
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
String formatInsightMetricValue(
  num value,
  String metricId,
  InsightCopy copy, {
  bool includeUnit = true,
}) {
  final spec = AnalyticsMetricRegistry.byId[metricId];
  final decimals = spec?.displayDecimalPlaces ?? 1;
  final number = formatInsightNumber(value, decimals, copy);
  if (!includeUnit || spec == null) return number;
  final unit = copy.unitLabel(spec.unit);
  return unit.isEmpty ? number : '$number $unit';
}

/// Formats one local-date window range for display (EN/ES).
String formatInsightWindow(
  AnalyticsWindow window,
  InsightCopy copy, {
  bool includePartial = false,
}) {
  final range = _formatRange(window.start, window.end, copy);
  if (includePartial && window.partial) {
    return '$range · ${copy.text('insights.partial')}';
  }
  return range;
}

/// Formats engine coverage as observed/expected plus localized status.
String formatInsightCoverage(AnalyticsCoverage coverage, InsightCopy copy) {
  final observed = coverage.observed;
  final expected = coverage.expected;
  String? detail;
  if (coverage.mode == AnalyticsCoverageMode.calendar &&
      observed != null &&
      expected != null) {
    final unit = copy.text('insights.coverage.calendarUnit');
    detail = copy.usesCommaDecimal
        ? '$observed de $expected $unit'
        : '$observed of $expected $unit';
  } else if (coverage.mode == AnalyticsCoverageMode.records &&
      observed != null &&
      expected != null) {
    final unit = copy.text('insights.coverage.recordsUnit');
    detail = copy.usesCommaDecimal
        ? '$observed de $expected $unit'
        : '$observed of $expected $unit';
  }
  final status = copy.coverageStatusLabel(coverage.status);
  return detail == null ? status : '$detail · $status';
}

/// Formats a personal target, when one is attached to the insight.
String formatInsightTarget(AnalyticsTarget? target, InsightCopy copy) {
  if (target == null) return '';
  final decimals = _targetDecimals(target);
  final unit = copy.unitLabel(target.unit);
  String number(num value) => formatInsightNumber(value, decimals, copy);
  String withUnit(String value) => unit.isEmpty ? value : '$value $unit';
  if (target.kind == 'range' && target.min != null && target.max != null) {
    return withUnit('${number(target.min!)}–${number(target.max!)}');
  }
  if (target.value != null) {
    return withUnit(number(target.value!));
  }
  return '';
}

/// Neutral copy for a card's current display state.
String formatInsightStateMessage(InsightCardData data, InsightCopy copy) {
  return switch (data.displayState) {
    AnalyticsDisplayState.ready => '',
    AnalyticsDisplayState.noBaseline => copy.text(
      'insights.noBaseline.message',
    ),
    AnalyticsDisplayState.empty =>
      data.reasonCode == null
          ? copy.text('insights.empty.message')
          : copy.reasonMessage(data.reasonCode),
    AnalyticsDisplayState.insufficientData =>
      data.reasonCode == null
          ? copy.text('insights.insufficient.message')
          : copy.reasonMessage(data.reasonCode),
  };
}

/// Descriptor line shown under a card title: grain plus resolved copy-key kind.
String formatInsightDescriptor(InsightCardData data, InsightCopy copy) {
  return '${copy.grainLabel(data.window.grain)} · '
      '${copy.copyKeyKindText(data.copyKey)}';
}

/// Localized local-date label for contributor/context rows.
String formatInsightDate(LocalDate date, InsightCopy copy) =>
    copy.dateLabel(date);

/// Formats one context row using only screen ID/date/time data.
String formatInsightContextRecord(
  InsightContextRecord record,
  InsightCopy copy,
) {
  final screen = copy.screenLabel(record.screenId);
  final date = record.localDate;
  if (date == null) return screen;
  return '$screen · ${formatInsightDate(date, copy)}';
}

/// Formats one action record's local date, when resolved.
String formatInsightActionRecord(InsightActionRecord record, InsightCopy copy) {
  final date = record.localDate;
  return date == null ? '' : formatInsightDate(date, copy);
}

/// Builds an accessible summary for one insight card.
String insightSemantics(InsightCardData data, InsightCopy copy) {
  final parts = <String>[
    copy.metricLabel(data.metricId),
    '${copy.text('insights.window')}: '
        '${formatInsightWindow(data.window, copy)}',
  ];
  final value = data.value;
  if (value != null) {
    parts.add(
      '${copy.text('insights.current')}: '
      '${formatInsightMetricValue(value, data.metricId, copy)}',
    );
  }
  final baseline = data.baseline;
  if (baseline != null) {
    parts.add(
      '${copy.text('insights.baseline')}: '
      '${formatInsightMetricValue(baseline.value, data.metricId, copy)} · '
      '${formatInsightWindow(baseline.window, copy)}',
    );
  }
  if (data.direction != null) {
    parts.add(copy.directionLabel(data.direction!));
  }
  if (data.target != null) {
    final target = formatInsightTarget(data.target, copy);
    if (target.isNotEmpty) {
      parts.add('${copy.text('insights.target')}: $target');
    }
  }
  parts.add(
    '${copy.text('insights.coverage')}: '
    '${formatInsightCoverage(data.coverage, copy)}',
  );
  if (data.isPartial) parts.add(copy.text('insights.partial'));
  final stateMessage = formatInsightStateMessage(data, copy);
  if (stateMessage.isNotEmpty) parts.add(stateMessage);
  if (data.actionRefCount > 0) parts.add(copy.actionCount(data.actionRefCount));
  if (data.hasContextRefs) {
    parts.add(
      '${copy.text('insights.context.title')}: '
      '${copy.contextCount(data.contextRefs.length)}',
    );
  }
  return parts.join('. ');
}

/// Builds an accessible summary for the weekly recap header.
String weeklyRecapSemantics(WeeklyRecapData data, InsightCopy copy) {
  final parts = <String>[
    copy.text('insights.recap.title'),
    '${copy.text('insights.window')}: '
        '${formatInsightWindow(data.window, copy)}',
    copy.recapCount(data.cards.length),
  ];
  if (data.window.partial) parts.add(copy.text('insights.partial'));
  return parts.join('. ');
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

String _formatRange(LocalDate start, LocalDate end, InsightCopy copy) {
  final spanish = copy.usesCommaDecimal;
  if (start == end) {
    return _formatFullDate(start, copy);
  }
  final sameYear = start.year == end.year;
  final sameMonth = sameYear && start.month == end.month;
  if (sameMonth) {
    final month = _month(start.month, spanish);
    return spanish
        ? '${start.day}–${end.day} $month ${start.year}'
        : '$month ${start.day}–${end.day}, ${start.year}';
  }
  if (sameYear) {
    if (spanish) {
      return '${start.day} ${_month(start.month, true)} – '
          '${end.day} ${_month(end.month, true)} ${start.year}';
    }
    return '${_month(start.month, false)} ${start.day} – '
        '${_month(end.month, false)} ${end.day}, ${start.year}';
  }
  return '${_formatFullDate(start, copy)} – ${_formatFullDate(end, copy)}';
}

String _formatFullDate(LocalDate date, InsightCopy copy) {
  final spanish = copy.usesCommaDecimal;
  final month = _month(date.month, spanish);
  return spanish
      ? '${date.day} $month ${date.year}'
      : '$month ${date.day}, ${date.year}';
}

String _month(int month, bool spanish) {
  const monthsEn = [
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
  const monthsEs = [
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
  final index = month - 1;
  if (index < 0 || index >= 12) return '$month';
  return spanish ? monthsEs[index] : monthsEn[index];
}
