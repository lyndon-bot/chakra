/// Trend line chart card (P2.7 / F-007).
///
/// Plots ordered P2.10 insights for one metric and grain with `fl_chart`.
/// Values, windows, baselines, coverage, and display states are copied from
/// engine results; missing windows stay as gaps and are never zero-filled.
library;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../analytics/analytics.dart';
import '../../theme/zen_animations.dart';
import '../../theme/zen_tokens.dart';
import '../../theme/zen_widgets.dart';
import 'chart_copy.dart';
import 'chart_data.dart';
import 'chart_formatters.dart';
import 'chart_support_widgets.dart';

/// Card showing a multi-window trend line for one engine metric.
class TrendLineChartCard extends StatelessWidget {
  /// Creates a trend line card.
  const TrendLineChartCard({super.key, required this.data, required this.copy});

  /// Trend mapping built from ordered engine insights.
  final TrendChartData data;

  /// Localized chart copy.
  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final latest = data.latest.insight;
    final title =
        '${copy.metricLabel(data.metricId)} · '
        '${copy.grainLabel(data.grain)}';
    final subtitle = formatChartWindow(latest.window, copy);
    final stateMessage = chartStateMessage(
      latest.displayState,
      latest.reasonCode,
      copy,
    );
    final showStateNotice =
        latest.displayState != AnalyticsDisplayState.ready &&
        stateMessage.isNotEmpty;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: trendSemantics(data, copy),
      child: ZenCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChartCardHeader(
              title: title,
              subtitle: subtitle,
              copy: copy,
              window: latest.window,
              coverage: latest.coverage,
              direction: latest.direction,
            ),
            const SizedBox(height: 10),
            Text(
              copy.text('charts.trend.description'),
              style: textTheme.bodySmall?.copyWith(
                color: ZenColors.muted,
                height: 1.4,
              ),
            ),
            if (showStateNotice)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ChartNotice(message: stateMessage),
              ),
            if (data.hasAnyValue)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _LatestSummary(insight: latest, copy: copy),
              ),
            if (data.canDrawLine) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 220,
                child: ZenChartReveal(
                  child: ExcludeSemantics(
                    child: LineChart(
                      _lineData(),
                      duration: const Duration(milliseconds: 650),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: 14),
              ChartStatePanel(
                icon: Icons.show_chart,
                title: copy.text('charts.trend.noLineTitle'),
                message: data.hasAnyValue
                    ? copy.text('charts.trend.singlePoint')
                    : copy.text('charts.trend.noLineMessage'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  LineChartData _lineData() {
    final spec = AnalyticsMetricRegistry.byId[data.metricId];
    final decimals = spec?.displayDecimalPlaces ?? 1;
    final scale = chartAxisScale(
      maxValue: (data.maxPlottableValue ?? 0) * 1.15,
      decimalPlaces: decimals,
    );
    final spots = <FlSpot>[
      for (var index = 0; index < data.points.length; index++)
        data.points[index].value == null
            ? FlSpot.nullSpot
            : FlSpot(index.toDouble(), data.points[index].value!),
    ];
    final lastIndex = data.points.length - 1;
    final labelInterval = data.points.length <= 6 ? 1 : 2;
    return LineChartData(
      minX: 0,
      maxX: lastIndex.toDouble(),
      minY: 0,
      maxY: scale.maxY,
      clipData: const FlClipData.all(),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        horizontalInterval: scale.interval,
        getDrawingHorizontalLine: (value) =>
            const FlLine(color: ZenColors.line, strokeWidth: 1),
      ),
      borderData: FlBorderData(
        show: true,
        border: const Border(
          left: BorderSide(color: ZenColors.line),
          bottom: BorderSide(color: ZenColors.line),
        ),
      ),
      titlesData: FlTitlesData(
        show: true,
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(
          sideTitles: SideTitles(showTitles: false),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 46,
            interval: scale.interval,
            getTitlesWidget: (value, meta) {
              if (value < 0 || value > scale.maxY + 1e-6) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                space: 6,
                child: Text(
                  formatChartNumber(value, decimals, copy),
                  style: const TextStyle(fontSize: 10, color: ZenColors.muted),
                ),
              );
            },
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 32,
            interval: 1,
            getTitlesWidget: (value, meta) {
              final index = value.round();
              if ((value - index).abs() > 0.001 ||
                  index < 0 ||
                  index >= data.points.length ||
                  (labelInterval > 1 && index % labelInterval != 0)) {
                return const SizedBox.shrink();
              }
              return SideTitleWidget(
                meta: meta,
                space: 6,
                child: Text(
                  formatChartPointAxisLabel(data.points[index].insight, copy),
                  style: const TextStyle(fontSize: 9, color: ZenColors.muted),
                ),
              );
            },
          ),
        ),
      ),
      lineTouchData: const LineTouchData(enabled: true),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: false,
          color: ZenColors.brand,
          barWidth: 3,
          isStrokeCapRound: true,
          dotData: FlDotData(
            show: true,
            checkToShowDot: (spot, barData) => !spot.isNull(),
            getDotPainter: (spot, percent, barData, index) =>
                FlDotCirclePainter(
                  radius: 3.5,
                  color: ZenColors.brand,
                  strokeWidth: 1.5,
                  strokeColor: ZenColors.surface,
                ),
          ),
          belowBarData: BarAreaData(
            show: true,
            color: ZenColors.brand.withValues(alpha: 0.08),
          ),
        ),
      ],
    );
  }
}

class _LatestSummary extends StatelessWidget {
  const _LatestSummary({required this.insight, required this.copy});

  final AnalyticsInsight insight;
  final ChartCopy copy;

  @override
  Widget build(BuildContext context) {
    final baseline = insight.baseline;
    final target = insight.target == null
        ? ''
        : formatChartTarget(insight.target, copy);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (insight.value != null)
          ChartChip(
            icon: Icons.circle,
            iconColor: ZenColors.brand,
            label:
                '${copy.text('charts.current')}: '
                '${formatChartMetricValue(insight.value!, insight.metricId, copy)}',
          ),
        if (baseline != null)
          ChartChip(
            icon: Icons.history,
            label:
                '${copy.text('charts.previous')}: '
                '${formatChartMetricValue(baseline.value, insight.metricId, copy)}',
          ),
        if (target.isNotEmpty)
          ChartChip(
            icon: Icons.flag_outlined,
            label: '${copy.text('charts.target')}: $target',
          ),
      ],
    );
  }
}
